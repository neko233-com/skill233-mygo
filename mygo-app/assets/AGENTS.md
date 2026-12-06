# AGENTS.md — MyGo app (native UI)

本项目的界面是 **MyGo native UI**：Go 代码用 `github.com/egoist/mygo/ui` 描述，运行时由 GPU 直接绘制。没有 HTML、没有 JavaScript、没有 webview、没有 Bun。

## 命令

```bash
go tool mygo dev                 # 热重载开发
go test ./...                    # 视图测试，无窗口，秒级
go tool mygo vet                 # go vet + UI 生命周期检查（提交前必须通过）
go tool mygo build               # 产物在 build/<os>-<arch>/
go tool mygo dev -web            # 浏览器里看同一套 UI（WASM，仅用于查看/截图）
go tool mygo doctor              # 环境自检

task check                       # 门禁：gofmt 校验 + mygo vet + go test
task package                     # 门禁 + 三平台打包
task release VERSION=v0.1.0      # tag + push + 上传 Release
```

**完成任务的判定**：`go test ./...` 与 `go tool mygo vet` 均通过，且 `go tool mygo build` 成功。

## 不可违反的规则

1. **只写 Go**。不要引入 React/Vue/Vite/npm；不要创建 `index.html`、`package.json`、`src/*.ts`。需要 web 页面能力时先与用户确认，因为那是另一种项目模板。
2. **`ui.Element` 只活一帧**。绝不存进 struct 字段、包级变量、闭包长期引用或 goroutine。跨帧身份用 `ui.Key` / `ui.Handle`，回调传参用值或 ID。
3. **集合必须有 key**：`ui.Row(c.Key(item.ID))`、`ui.Checkbox(c.Key(item.ID), ...)`，同级唯一。
4. **循环内增删用 `OnClick` / `OnChange`**，不要用内联 `Clicked()` 立刻修改正在遍历的切片。
5. **其它 goroutine 改状态必须 `win.Update(func(){...})`**；只重绘用 `win.Invalidate()`；高频轮询用 `mygo.RunOnMain` 比较后再重绘。
6. **状态归属**：模型数据、`ListState`、router 等持久对象在启动时创建，放在 app struct 里；视图里只读或调用方法，不创建持久对象。
7. **颜色/间距用主题 token**（`c.Theme()`），跟随系统深浅色与强调色。禁止硬编码色值。
8. **清理**：`ui.Local` + `io.Closer` 或 `element.OnUnmount(fn)` 取消请求/停 ticker/退订。
9. **不要改 `mygo.json` 的 `identifier`**（除非用户明确要求）；它绑定应用数据目录、单实例锁与权限。
10. **保留 `.agents/skills/mygo-maintenance/`**，动 UI 代码前先读它；升级 CLI 后用 `go tool mygo install-skills` 刷新。
11. **业务逻辑放 `internal/app`，视图只做呈现**；service 走接口，测试用 fake 或 `ui.NewTester`。视图测试优先 `require`（testify）+ `ui.NewTester`。

## 代码形状

```go
type app struct { /* 持久状态 */ }

func (a *app) view(c *ui.Context) {
    ui.Column(c).Fill().Padding(16).Gap(8).Children(func() {
        // 控件在此构建；事件当帧读取或走 OnClick
    })
}

func main() {
    a := &app{}
    mygo.App.WhenReady(func() {
        mygo.NewWindow(mygo.WindowOptions{
            Title: "App", Width: 900, Height: 640, StateKey: "main",
            Content: ui.View(a.view),
        })
    })
    if err := mygo.App.Run(); err != nil { log.Fatal(err) }
}
```

## 提交

- Conventional Commits：`feat:`、`fix:`、`refactor:`、`chore:`。
- 一次提交只做一件事；界面改动附 `dev -web` 截图说明（如会话里有）。
- 不提交 `build/`、`.mygo/`。
