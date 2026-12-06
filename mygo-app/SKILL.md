---
name: mygo-app
description: 用 Go + MyGo（github.com/egoist/mygo）创建、开发、调试、打包桌面应用，默认 GPU 模式（native UI，GPU 自绘，无 webview / 无 Bun / 无 TypeScript）。当用户要新建 MyGo 桌面 app、写 MyGo 界面或窗口/托盘/菜单/对话框、把想法做成 exe/dmg/deb、给已有 Go 项目加原生 UI、或用 opencode/codex/claude 等 agent 驱动 MyGo 开发时使用；也适用于 MyGo 项目内的普通 Go 编码、测试与发布。
---

# MyGo 桌面应用（默认 native UI / GPU 自绘）

## 0. 硬规则

- 用户说的"GPU 模式"= native UI（GPUI 式 GPU 自绘）。**默认 native UI**：`init` 必须带 `-template native`。**不带该参数生成的是 Vite + TypeScript 的 web 模板**（需要 Bun 和系统 WebView2），与"默认 GPU 模式"相反。除非用户明确要 React/前端页面，否则一律 native。
- 只写 Go：`github.com/egoist/mygo` + `github.com/egoist/mygo/ui`，不引入前端构建链。
- Go ≥ 1.27.3。本机 Go 版本低时 `go run ...@latest` 会自动切 toolchain；持久化用 `go env -w GOTOOLCHAIN=auto`。
- 纯 Go、无 cgo，任意机器可交叉编译三平台。
- 产物是单个几 MB 二进制；启动即开窗，内存低。

## 1. 新建项目

推荐用脚本，一步到"公开同名仓库"：

```powershell
pwsh <skill>/scripts/new-mygo-app.ps1 -Name cafe-manager
```

脚本做四件事：产品名 → kebab 目录/repo → `init -template native -module github.com/<gh登录名>/<repo>` → 写 `AGENTS.md` → `git init -b main` + 首次提交 → `gh repo create <repo> --public --source . --remote origin --push`。

手动等价：

```powershell
go run github.com/egoist/mygo/cmd/mygo@latest init -template native `
  -name "Cafe Manager" -module github.com/neko233-com/cafe-manager cafe-manager
cd cafe-manager
git init -b main; git add -A; git commit -m "feat: init"
gh repo create cafe-manager --public --source . --remote origin --push
```

`mygo init` 参数：`-template native|web`、`-name` 显示名、`-module` 模块路径、`-mygo` 用本地 checkout。

生成物：`main.go`、`main_test.go`、`mygo.json`、`resources/icon.png`、`Taskfile.yml`、`view_test.go`（testify），以及 `.agents/skills/mygo-maintenance/`（官方内置维护技能，**保留并遵守**）和 `.agents/skills/mygo-app/`（本 skill，项目级副本，随仓库提交）。开关：`-Skill none|link`、`-NoTestify`（bash: `--no-skill`、`--no-testify`）。

命名：目录/仓库 kebab-case；`mygo.json` 的 `identifier` 改成 `com.<org>.<app>`，不要留 `com.example.*`。

## 2. 开发循环

| 目的 | 命令 | Taskfile 快捷 |
|---|---|---|
| 热重载开发 | `go tool mygo dev` | `task dev` |
| 无窗口测视图 | `go test ./...` | `task test` |
| lint + UI 生命周期检查 | `go tool mygo vet` | `task vet` |
| 提交前门禁 | gofmt + vet + test | `task check` |
| 出包 | `go tool mygo build` → `build/<os>-<arch>/` | `task build` |
| 三平台 | `go tool mygo build -platform darwin/universal,windows/amd64,linux/amd64` | `task package` |
| 浏览器里跑（WASM） | `go tool mygo dev -web` → `http://localhost:5174` | `task web` |
| 环境自检 | `go tool mygo doctor` | `task doctor` |
| 发版 | tag + 上传 GitHub Release | `task release VERSION=v0.1.0` |

**声称完成之前必须跑**：`go test ./...` 与 `go tool mygo vet` 全绿（或 `task check`）。`mygo vet` 的 `nativeUI` 段专抓"把构建期元素存进 struct/包变量/goroutine"，这是 MyGo 最容易犯的错。

### Taskfile：推荐，但只做编排

推荐用 [go-task](https://taskfile.dev)（`go install github.com/go-task/task/v3/cmd/task@latest`）：

- 单一 Go 工具链就能装，Windows / macOS / Linux 同一份 `Taskfile.yml`，不用 `make`（Windows 上是坑）。
- 与 `mygo` CLI 不重复：dev/build/package 仍由 `go tool mygo` 负责，Taskfile 只做**多步编排 + 跨平台清理 + 发版顺序**。
- 门禁语义在仓库里显式化，本地和 CI 跑同一条 `task check`。

不推荐：`make`（Windows 兼容差）、`mage`（多一层 Go 依赖，收益低）、`just`（无依赖/增量语义）。**别在 Taskfile 里重写打包逻辑**——`mygo build` 已经负责 NSIS/dmg/deb/rpm。

安装模板：`assets/Taskfile.yml`，脚手架会自动放到项目根。核心任务：`dev / web / test / vet / check / build / package / release / clean`。

`task package` = `check` 通过后才三平台打包并列出产物；`task release` = 打 tag → push → `mygo build -version -upload`（需先配置 `updates.github` 并 `gh auth login`）。

## 2.5 测试栈

- `ui.NewTester` 是 MyGo 的 GUI 测试核心：无窗口点击/输入/断言，`go test` 直接跑。
- `testify` 只是断言/mock 库，不是测试框架。视图测试用 `require` 让代码更短，但**不能替代 Tester**。
- 门禁顺序：`go test` → `go tool mygo vet` → `task check`。
- 完整策略、模板、反模式、覆盖率建议：`references/testing.md`。


## 3. 写视图的正确姿势

状态放自己的 struct，视图是"状态 → 界面"的纯函数，主线程每帧调用：

```go
type app struct {
    items []Item
    draft string
}

func (a *app) view(c *ui.Context) {
    t := c.Theme()
    ui.Column(c).Fill().Padding(16).Gap(8).Children(func() {
        ui.Text(c, "Inbox").FontSize(20).Bold().TextColor(t.TextMuted)

        for i := range a.items {
            ui.Checkbox(c.Key(a.items[i].ID), &a.items[i].Done, a.items[i].Title)
        }

        if ui.TextInput(c, &a.draft).Placeholder("New item").Submitted() {
            a.items = append(a.items, Item{ID: newID(), Title: a.draft})
            a.draft = ""
        }
    })
}
```

```go
a := &app{}
mygo.App.WhenReady(func() {
    mygo.NewWindow(mygo.WindowOptions{
        Title: "Inbox", Width: 480, Height: 360, StateKey: "main",
        Content: ui.View(a.view), // native UI
    })
})
if err := mygo.App.Run(); err != nil { log.Fatal(err) }
```

铁律：

1. `ui.Element` 只活一个构建帧：**绝不**存进 struct、包变量或 goroutine。需要跨帧身份用 `ui.Handle`；需要回调跨帧用 `ui.Services`。
2. 集合项加 key：`ui.Checkbox(c.Key(item.ID), ...)`；同级 key 唯一。切换账户/文档时给父容器换 key（`ui.Column(c.Key(accountID))`）以隔离子键作用域。
3. 控件改值传指针：构造函数返回时已写回，下一句即可读新值；用 `Changed()` / `Submitted()` 判断。
4. 循环内增删集合用 `OnClick` / `OnChange`（视图建完后再执行）；需要 `break/continue` 或读最新值才用内联 `Clicked()`。
5. 其它 goroutine 改状态走 `win.Update(func(){ ... })`（自动重绘）；只重绘用 `win.Invalidate()`；高频轮询用 `mygo.RunOnMain` 比较后再 `Invalidate`，避免每帧重建。
6. 清理：`ui.Local[io.Closer]` 或 `element.OnUnmount(fn)`，用于取消请求、停 ticker、退订。
7. 会改变输入行为的选项（`Disabled`/`ReadOnly`/`Step`）按"用户操作那一帧"生效，要在上一帧设置。

布局与控件：`Column/Row/Grow/Fill/Padding/Gap/Width/Height/Align*/Justify*`；滚动 `ui.Scroll`、虚拟列表 `ui.List`、`ui.Table`、`ui.Sidebar`、`ui.Tabs`、`ui.Dialog`/`ui.AlertDialog`、`ui.Toast`、`ui.Popover`、`ui.Split`、`ui.Form`、`ui.Chart`、`ui.CodeEditor`、`ui.Markdown`。

样式只用主题 token（`c.Theme()`），跟随系统深浅色与强调色；不要硬编码颜色值。

更细的 API、测试与常见坑：`references/native-ui.md`。

### 产品级结构（GUI app 最优）

```
cmd/<app>/main.go        只做装配：建 state、开窗口、Run
internal/app/            状态、动作、状态机（可单测，不 import ui）
internal/ui/             视图，按页面拆文件（home.go、settings.go、sidebar.go）
internal/service/        IO / DB / HTTP，接口 + 真实实现 + fake
internal/theme/          自定义 token（可选，默认用 c.Theme()）
```

- `main.go` 超过 100 行就是结构错了。
- `internal/app` 不依赖 `ui`，这样业务能纯 `go test` 跑，视图才需要 `ui.NewTester`。
- 长任务：`go` + channel，回到主线程 `win.Update`；用 `ui.Progress` 报进度，别卡视图。
- 多窗口共享 service 与 state，窗口各自 `StateKey`。
- 错误呈现：表单内联提示 + `ui.Toast`；不要用 panic 弹窗当用户提示。
- 键盘优先：全局快捷键 + 命令面板（`ui/command`），桌面产品的分水岭。
- i18n 第一天就接（官方 catalogs），后补成本高。
- 持久化：官方 `plugins/sqlite`（免 cgo）或写进 well-known 目录的 JSON。
- service 用接口注入，测试直接换 fake——比 mock 框架省事。


## 4. 验证，不靠肉眼

- `ui.NewTester(view, w, h)`：无窗口点击/输入/断言，`go test` 直接跑（核心）。
- `testify/require`：断言糖，让视图测试短一半；不写 Tester 只写 testify 等于没测 UI。
- `go tool mygo vet`：静态门禁，专抓元素跨帧。
- `go tool mygo dev -web`：编译成 WASM 在浏览器打开，agent 可截图核对布局。
- Inspector：dev 构建自带，检查元素盒模型与耗时；`MYGO_INSPECTOR=1` 保留到生产。
- 端到端：官方 automation 插件 + `mygo-automation` CLI（窗口、元素、输入、菜单、截图）。

测试策略与模板：`references/testing.md`；工具细节：`references/agent-tooling.md`。

## 5. 生态（按需引入，不要默认加依赖）

模板、27 个 UI 库、图标库、AI skills / MCP 全表在 `references/ecosystem.md`。

选型原则：先用官方 `ui` 自带控件；只有用户点名某种设计语言（shadcn / Lobe / Zed / Material 3 / 像素风 / 毛玻璃）才引第三方，且一处只引一套、统一主题 token。毛玻璃 / mica / Liquid Glass 用官方 `plugins/glass`。

## 6. 发布

```powershell
task package                    # task check → 三平台打包 → 列出产物
task release VERSION=v0.1.0     # tag + push + mygo build -version -upload
```

手动等价：`go tool mygo build`（本机）/ `go tool mygo build -platform darwin/universal,windows/amd64,linux/amd64`（三平台）/ `-upload`（传 GitHub Release，需 gh）。

Windows 出 `.exe` + NSIS 安装包；macOS 出 `.app` + `.dmg`；Linux 出可执行文件 + `.deb`/`.rpm`/`install.sh`。签名、公证、自动更新、GitHub Actions 见 `references/cli.md`。

## 7. 排障

| 现象 | 处理 |
|---|---|
| `requires go >= 1.27.x` | `go env -w GOTOOLCHAIN=auto` |
| 界面不刷新 / 状态不更新 | 视图里存了 `ui.Element`，或 goroutine 没走 `win.Update` |
| `mygo vet` 报 lifetime 问题 | 把元素移出 struct，改 `ui.Handle` |
| 启动白屏、窗口空白 | `Content` 传的是 web URL 而非 `ui.View`；或视图 panic（看 `mygo dev` 的 `app │` 输出） |
| Linux 起不来 | native 只需 GTK 3；WebKitGTK 仅 web 模板需要 |
| 想给 agent 做 MCP | `mygo-mcp` 已归档，优先用 automation 插件 |

## 8. 安装：全局 vs 项目级

```powershell
pwsh <skill>/scripts/install.ps1                                # 全局 + 当前项目（默认）
pwsh <skill>/scripts/install.ps1 -Scope global                  # 只装全局
pwsh <skill>/scripts/install.ps1 -Scope project -Project D:\x   # 只装进某个仓库
pwsh <skill>/scripts/install.ps1 -Link                          # junction/软链，改仓库即时生效
```

| 范围 | 位置 | 谁读 |
|---|---|---|
| 全局 | `~/.agents/skills/mygo-app` | codex、opencode、通用 agent（跨项目生效） |
| 全局 | `~/.claude/skills/mygo-app` | claude code |
| 全局 | `~/.config/opencode/skills/mygo-app` | opencode 原生目录 |
| 全局 | `<doubao workspace>/.user_skills/mygo-app` | 豆包工作 |
| 项目 | `<repo>/.agents/skills/mygo-app` | 随仓库提交，团队成员 clone 即用 |
| 项目 | `<repo>/.claude/skills/mygo-app` | claude code 项目级 |
| 项目 | `<repo>/.opencode/skills/mygo-app` | opencode 项目级 |

项目级建议 `git add .agents/skills/mygo-app` 一起提交；agent 会从工作目录向上逐级查找，所以放在仓库根即可覆盖子目录。只读 `AGENTS.md` 的 agent（部分 IDE）用 `-WithAgents` 在项目根写一份规则。
