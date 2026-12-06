# Agent 工具链

目标：让 agent 在没有人类点鼠标的情况下，能改代码、跑测试、看到界面、确认没坏。

## 1. 三层验证，从便宜到贵

| 层 | 手段 | 何时用 |
|---|---|---|
| 单元 | `go test ./...` + `ui.NewTester` | 每次改视图都跑，秒级 |
| 静态 | `go tool mygo vet`、`go vet ./...`、`mygo vet -json` | 提交前必跑；`nativeUI` 段专抓元素生命周期错误 |
| 端到端 | `go tool mygo dev -web` 截图 / automation 插件 / inspector | 改了布局、动了多窗口、要出验收图 |

CI 里可以直接消费 JSON：

```powershell
go tool mygo vet -json | ConvertFrom-Json | Select-Object -ExpandProperty nativeUI
```

`schemaVersion=1`，`go` 数组是 `go vet -json` 原样报告，`nativeUI` 数组每项含 `package/file/line/column/message`。有发现退出码 1。

## 2. dev -web（最省事的可视验收）

```powershell
go tool mygo dev -web -port 5174 -open:$false
```

- 把 app 编译成 WebAssembly，用 WebGL2 在浏览器画同一套 native UI。
- 起在 `http://localhost:5174`（占用则顺延），Go 改动自动重建并刷新页面，编译失败时覆盖显示原因，旧页面继续跑。
- agent 只需打开该地址截图，就能确认布局、字号、颜色、空态。
- 限制：窗口级能力（托盘、菜单栏、原生对话框、文件关联）在浏览器里不生效，必须回到真实窗口验证。

## 3. Inspector

- `mygo dev` 的构建自带；生产构建默认剔除，`MYGO_INSPECTOR=1` 可保留。
- 能看元素树、盒模型、样式与每帧耗时，定位"为什么这里高 2px""为什么这帧 40ms"。

## 4. automation 插件（真窗口 E2E）

官方 `docs/plugins/automation.md`：从另一个进程驱动运行中的 app —— 窗口、元素、输入、菜单、截图；配套命令行 `mygo-automation`，就是给 agent 和 E2E runner 用的。

适用：托盘/菜单/系统对话框/多窗口这类浏览器里测不到的行为。引入方式按插件文档在 `mygo.json`/代码里开启，再让 agent 用 CLI 操作。

## 5. MCP

`github.com/auron-labs/mygo-mcp` 把视图作为 headless fixture 通过 MCP 暴露（`mygo_sessions`、`mygo_click_label`、`mygo_type`、`mygo_wait_text`、`mygo_screenshot`），可在无窗口情况下点击、输入、断言、截图。

现状：**仓库已归档**（最后活跃 2026 年中）。新项目优先 automation；只有在已有集成了 mygo-mcp 的 agent 环境里才继续用，并锁定版本。

## 6. 推荐工作循环

```
读 SKILL.md → 改视图/状态 → go test ./... → go tool mygo vet
   → go tool mygo dev -web 截图确认 → 需要时真窗口 dev 手动/automation 复核
   → go tool mygo build → （按需）gh release / mygo build -upload
```

失败处理顺序：先看 `mygo dev` 的 `app │` stderr（panic 在这）→ 再开 inspector → 再用 Tester 写最小复现。

## 7. 给其它 agent 的接入

| agent | 位置 |
|---|---|
| codex / opencode（agent 兼容） | `~/.agents/skills/mygo-app/SKILL.md` 或项目 `.agents/skills/` |
| opencode（原生） | `~/.config/opencode/skills/mygo-app/` 或 `.opencode/skills/` |
| claude code | `~/.claude/skills/mygo-app/` 或 `.claude/skills/` |
| 只读 AGENTS.md 的 | 把 `assets/AGENTS.md` 放到项目根 |

`scripts/install.ps1` 一次装齐；项目级只装 `.agents/skills/` 时用 `-Project <path>`。
