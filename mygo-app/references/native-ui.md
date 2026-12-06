# native UI 参考

官方文档：`https://github.com/egoist/mygo/blob/main/docs/ui/README.md`（每个控件一页）。
本地最准的 API 资料是 Go doc，不需要联网：

```powershell
go doc github.com/egoist/mygo
go doc -all github.com/egoist/mygo/ui | Select-String -Pattern "^func (Column|Row|Text|List|Table|Tabs|Sidebar|Dialog)"
```

## 1. 心智模型

- 视图 = `func(c *ui.Context)`，由窗口在**主线程**每帧调用；一帧可能有多次构建 pass，所以"先动作、后绘制"是正常的。
- 每帧重新构建整棵元素树；`ui.Element` 只在当前 pass 有效（内部有 owner/slot/generation 校验）。
- 帧与帧之间的连续状态属于**你的 struct**（`ListState`、`Router`、模型数据），构建期的东西不属于它。

```go
// 持久对象在启动时创建一次，别放进 view
app := &appState{router: ui.NewRouter(homePage)}
mygo.NewWindow(mygo.WindowOptions{Title: "App", Content: ui.View(app.view)})
```

## 2. 布局

```go
ui.Column(c).Fill().Padding(16).Gap(12).Children(func() {
    ui.Text(c, "Title").FontSize(22).Bold()          // 块级，占满宽度
    ui.Row(c).Gap(8).AlignItems(ui.Center).Children(func() {
        ui.Text(c, "label").Grow(1)                   // 吃掉剩余空间
        ui.PrimaryButton(c, "Save")
    })
    ui.Scroll(c).Children(func() { /* 长内容 */ })
})
```

常用：`Fill()` 撑满父级、`Grow(n)` 按权重分配主轴、`Width/Height/Min*/Max*`、`Padding/ PaddingX/Y`、`Gap`、`AlignItems/JustifyContent`、`Center()`。
网格用 `ui.Grid(c)`（CSS grid 语义）；左右分栏用 `ui.Split(c, ...)` 拖拽分隔。

## 3. 控件（命名即语义）

| 场景 | 控件 |
|---|---|
| 文本/富文本 | `ui.Text`、`ui.Textf`、`ui.Markdown`、`ui.RichTextEditor` |
| 输入 | `ui.TextInput`、`NumberInput`、`DecimalInput`、`SearchField`、`Combobox`、`Autocomplete`、`TokenField`、`DateInput`、`TimeInput`、`ColorPicker` |
| 选择 | `Checkbox`、`Switch`、`Radio`/`RadioGroup`、`Select`、`Slider`、`RangeSlider`、`Stepper`、`Rating`、`Segmented` |
| 动作 | `Button`、`PrimaryButton`、`Link`、`MenuButton`、`SplitButton`、`Toolbar`、`ContextMenu`、`command palette (ui/command)` |
| 容器 | `Scroll`、`Grid`、`Split`、`Collapsible`、`Accordion`、`Form`、`WebView` |
| 集合 | `List`（虚拟化，十万行）、`Table`（排序/列宽/移动）、`Tree`、`Outline`、`GridView` |
| 导航 | `Tabs`、`Sidebar`（Finder 源列表）、`Breadcrumbs`、history buttons（配 router） |
| 覆盖层 | `Dialog`、`AlertDialog`、`Popover`、`Tooltip`、`Toast` |
| 状态 | `Progress`、`Spinner`、`Meter`、`Badge` |
| 图表/媒体 | `Chart`（bar/line/area/stack/donut）、`Image`、`Video`、`Icon`、`Avatar` |
| 代码 | `CodeEditor`（Zed 风格）、`DiffViewer` |

## 4. 事件与状态

```go
// 轮询式：内联处理，可读最新值
if ui.PrimaryButton(c, "Save").Clicked() { app.save() }

// 回调式：视图建完、输入应用完才执行，适合改正在遍历的集合
ui.Button(c, "Delete").OnClick(func() { app.remove(item.ID) })

// 双向绑定：构造函数返回时值已写回
if ui.TextInput(c, &app.query).Changed() { app.results = search(app.query) }
```

- `Disabled` / `ReadOnly` / `Step` 这类影响输入的选项，按用户操作那一帧的构建值决定；要禁用就必须在上一帧已经是 disabled。
- 局部副本也行：`v := app.viewed[id]; ui.Checkbox(c, &v, "Viewed").OnChange(func(){ app.viewed[id]=v })`。

## 5. Key 与身份

```go
ui.Checkbox(c.Key(todo.ID), &todo.Done, todo.Title)  // 列表项状态跟随项
ui.Column(c.Key(accountID)).Children(func() {        // 换账户时整棵子树重置
    ui.TextInput(c.Key("secret"), &app.secret).Password()
})
```

- key 只在同级内唯一；比较语义同 Go map key（指针按指针比）。
- 有状态控件、自定义控件在**构建前**用 `Context.Key`；`Element.Key` 只能用于容器等未读状态前。

## 6. 跨 goroutine 改状态

```go
win := mygo.NewWindow(mygo.WindowOptions{Content: ui.View(app.view)})
go func() {
    items, err := fetch()
    win.Update(func() { app.items, app.err = items, err })  // 主线程 + 重绘
}()

// 高频轮询：只在真变了才重绘
for n := range counts {
    mygo.RunOnMain(func() {
        if n != app.connections { app.connections = n; win.Invalidate() }
    })
}
```

视图内请求下一帧：`c.Invalidate()`；延时一帧：`c.After(d)`（时钟类）。

## 7. 资源清理

```go
e := ui.Column(c)
cancel := ui.Local(e, "stream", func() context.CancelFunc {
    ctx, cancel := context.WithCancel(context.Background())
    go read(ctx, url, func(line string) { win.Update(func(){ app.lines = append(app.lines, line) }) })
    return cancel
})
e.OnUnmount(*cancel)              // 元素不再构建时调用一次（主线程）
e.Children(func(){ /* 渲染 app.lines */ })
```

`ui.Local` 的值若是 `io.Closer` 会自动 Close；`OnUnmount` 每次调用覆盖上一次，传 nil 取消。

## 8. 测试（无窗口）

```go
func TestView(t *testing.T) {
    a := &app{}
    tt := ui.NewTester(a.view, 480, 360)
    if err := tt.Click("+"); err != nil { t.Fatal(err) }
    if a.count != 1 || !tt.HasText("1") { t.Fatalf("count=%d texts=%q", a.count, tt.Texts()) }
    if err := tt.Click("Name"); err != nil { t.Fatal(err) }
    tt.Type("Ada")
}
```

`Tester` 里违规用法会 panic（生产构建只打日志），所以它是生命周期问题的第一道网。测试可直接给控件传 `*app.field`，不必起窗口。

## 9. 主题与视觉

```go
t := c.Theme()
ui.Text(c, "secondary").TextColor(t.TextMuted)
ui.Column(c).Background(t.Surface)         // 跟随系统深浅色与强调色
```

内置：flexbox/grid、输入法、虚拟化、SVG 图标、动画、无障碍（VoiceOver/Narrator 可读）、过渡与 shader。
毛玻璃 / mica / Liquid Glass 用官方 `plugin/glass`（`docs/plugins/glass.md`），不要自己糊半透明。

## 10. 高频坑

1. 把 `ui.Element` 存在 struct 字段里 → 下一帧拿到失效元素；`mygo vet` 会报。
2. 在 `for` 里用内联 `Clicked()` 改切片 → 迭代中改集合，用 `OnClick`。
3. 忘记 `StateKey` → 窗口每次开发重启位置/大小跳回默认。
4. 在视图里创建持久对象（router、timer、channel）→ 每帧重建；应在启动时建。
5. 用 `Window.Invalidate` 代替 `Window.Update` 改并发状态 → 数据竞争；改状态一律 `Update`。
6. 硬编码颜色/间距 → 深浅色模式、强调色、RTL 全崩；用 token。
