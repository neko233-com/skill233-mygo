# 测试与质量

## 先纠正一个前提

`testify` 不是"完整的 Go 测试框架"，它只是**断言 + mock 库**（`require`/`assert`/`mock`/`suite`）。Go 的测试框架是 `go test` 本身，MyGo 的 GUI 测试能力来自官方 `ui.Tester`。三者分工：

| 层 | 工具 | 测什么 | 速度 |
|---|---|---|---|
| 逻辑单元 | `go test` + `testify/require` | 业务函数、状态机、解析、持久化 | 毫秒 |
| 视图交互 | `ui.NewTester`（必需，官方） | 点击/输入/文本/键位、状态变更 | 毫秒，无窗口 |
| 生命周期/静态 | `go tool mygo vet` | 元素跨帧、并发改状态 | 秒 |
| 视觉 | `go tool mygo dev -web` + 截图 | 布局、间距、深浅色 | 秒 |
| 端到端 | automation 插件 / `mygo-automation` | 真窗口、托盘、菜单、系统对话框 | 十秒 |

结论：**`ui.Tester` 是主角，testify 只是让断言更短**。只上 testify 不写 Tester，等于没测 UI。

## 视图测试模板

```go
func TestCounter(t *testing.T) {
    a := &app{}
    tt := ui.NewTester(a.view, 480, 360)

    require.NoError(t, tt.Click("+"))
    require.Equal(t, 1, a.count)
    require.True(t, tt.HasText("1"), "texts=%q", tt.Texts())

    require.NoError(t, tt.Click("Name"))
    tt.Type("Ada")
    require.True(t, tt.HasText("Hello, Ada!"), "texts=%q", tt.Texts())
}
```

- 每个测试 `new` 一份 state，别共享。
- 用控件**可见文本/标签**定位（`Click("+")`、`Click("Name")`），不要依赖坐标或内部字段。
- 断言失败时把 `tt.Texts()` 打出来，比截图快。
- 常用 API 查本地文档：`go doc github.com/egoist/mygo/ui.Tester`。

## 表驱动 + require

```go
func TestParseAmount(t *testing.T) {
    cases := []struct {
        name string
        in   string
        want int64
    }{
        {"整数", "128", 12800},
        {"两位小数", "1.28", 128},
        {"千分位", "1,280.5", 128050},
    }
    for _, c := range cases {
        t.Run(c.name, func(t *testing.T) {
            got, err := parseAmount(c.in)
            require.NoError(t, err)
            require.Equal(t, c.want, got)
        })
    }
}
```

`require` 失败即 `FailNow`，适合"后面断言没意义"的场景；需要一次看全部失败用 `assert`。

## 异步与并发

后台 goroutine 改状态后，测试里用 `require.Eventually` 等收敛，不要 `time.Sleep`：

```go
require.Eventually(t, func() bool {
    return a.loaded
}, 2*time.Second, 10*time.Millisecond)
```

测 `win.Update` 的路径时，把"状态变更函数"抽成普通方法（`func (a *app) apply(items []Item)`），直接单测方法；窗口重绘不是测试目标。

## mock 的边界

- 优先**接口 + 手写 fake**，MyGo app 里 mock 框架往往过重。
- 需要校验调用次数/参数时再上 `testify/mock`。
- 数据库：用 `plugins/sqlite` 跑真实临时库，比 mock 更可信。
- 网络：接口 + fake，不要 `httptest` 起真端口也能测。

## 不要做的事

1. 断言 `ui.Element` 内部状态——它只活一帧。
2. 断言像素/坐标——布局随字号、平台、DPI 变。
3. 在视图测试里起真实窗口——慢且不稳定，那是 automation 的活。
4. 用截图当唯一正确性标准——截图适合人看，不适合断言。
5. 只测 happy path——空列表、超长文本、非 ASCII、深色模式各来一个。

## 覆盖率建议

| 模块 | 目标 |
|---|---|
| 业务/服务层 | 70–85%，重点分支与错误路径 |
| 视图 | 每条主交互一个测试（点击 → 状态 → 文本） |
| E2E | 3–5 条冒烟路径，不追覆盖率 |

```bash
go test ./... -cover
go test ./... -coverprofile=cover.out && go tool cover -html=cover.out
```

## 门禁

```bash
task check     # gofmt 校验 + mygo vet + go test
```

CI 里额外跑 `go tool mygo vet -json`，把 `nativeUI` 段当失败条件。`-race` 需要 cgo 与 C 工具链，放单独 job，不进默认门禁。
