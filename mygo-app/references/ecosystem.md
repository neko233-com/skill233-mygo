# 生态清单

来源：`https://awesomemygo.dev/templates`、`/ui`、`/ai`（2026-12 快照）。收录标准是该站给出的活跃度与许可证。引入第三方前先看 LICENSE，再跑 `go tool mygo vet`。

## 1. 模板

| 模板 | 类型 | 特点 | 用法 |
|---|---|---|---|
| `ydongy/template-mygo-app` | native UI | 纯 Go，i18n、测试、交叉编译、打包脚本齐全，MIT | `gh repo create my-app --template ydongy/template-mygo-app --clone` |
| `baoziv587/mygo-template` | native UI | 不需要 Node，自带 live reload、git hooks、lint、测试、.app/.dmg 打包 | `git clone https://github.com/baoziv587/mygo-template my-app` |
| `Chilfish/starter-mygo-react-router` | web | React Router v8 + coss-ui + Tailwind v4 + Bun，Go 服务带类型客户端，MIT | `gh repo create my-app --template Chilfish/starter-mygo-react-router --clone` |

默认用 `mygo init -template native`（最小可跑）；需要 i18n/CI/打包脚手架时选第一个模板。

## 2. UI 库（native UI，27 个中的主要条目）

| 库 | 模块 | 风格/能力 |
|---|---|---|
| Onevra | `github.com/oneo-me/onevra` | 340★，窗口壳 + 主题控件 + Lucide + chat/markdown/代码高亮/图表/命令面板，自带三平台打包器 |
| Lobe MyGo | `github.com/lobehub/lobe-mygo` | 70+ 组件，Lobe 设计 token，GPU 纯 Go 绘制 |
| Sunbeam | `github.com/AstraFoundry/design` | 一套 token 同时产 Go 组件与 React 组件，flat/raised 双层 |
| NuxtUI Go | `github.com/josexy/nuxt-ui-go` | Nuxt UI v4 观感，26 套色板，2015 个 Lucide 图标 |
| CrychicUI | `github.com/ELY-Open-Source/CrychicUI` | 1500 组件 / 38 类，全动画，交互带合成音效 |
| MyGo UI | `github.com/Cyenoch/mygoui` | 大而全，表单/表格/原生图表/shader/窗口布局，附 agent skills |
| frostui | `github.com/frostyard/frostui` | 命令中心式外壳：palette + console + 状态栏 + 任务队列 |
| uix | `github.com/smallnest/uix` | shadcn/ui 风格，一个组件一个 package，token 映射 shadcn |
| MujicaUI | `github.com/ELY-Open-Source/MujicaUI` | 宫廷哥特：象牙/炭黑/酒红，衬线标题，3 种密度 |
| shadcn-ui-mygo | `github.com/Pylogmon/shadcn-ui-mygo` | shadcn/ui 直译，仍在推进 |
| 8bitMyGoUI | `github.com/ELY-Open-Source/8bitMyGoUI` | 500 个 16-bit 像素组件，8 套四季配色 |
| Breeze UI | `github.com/yldm-tech/mygo-breeze-ui` | 按平台画成 macOS / Win11 / GNOME 原生控件，`ui.Button`→`breeze.Button` 即换皮 |
| mygo-native-ui | `github.com/xingkaixin/mygo-native-ui` | 文档页签、命令面板、看板、终端模拟器、Mermaid/DOT 图 |
| mygo-kit | `github.com/VaalaCat/mygo-kit` | Zed 观感（One Light/Dark），dock、设置页、流式 Markdown、diff、终端 |
| Mayu | `github.com/harukizmoe/mayu` | Material Design 3，动态取色，三级密度 |
| Ryugo | `github.com/imhalid/ryu-go` | 凸起控件 + 内凹输入框，表单到对话框/Toast/聊天 |
| mygoflow | `github.com/sao-coding/mygoflow` | 节点编辑器（类 React Flow）：可缩放画布、贝塞尔连线、撤销、缩略图 |
| markstream-go | `github.com/zerob13/markstream-go` | 流式 Markdown（LLM 逐字输出） |
| K-line | `github.com/shenjing023/KLineChart-go` | K 线：成交量、MA/MACD/BOLL/KDJ、画线工具、回放 |
| mygo-platinum | `github.com/firede/mygo-platinum` | 90 年代末 Platinum 复古桌面 |

图标：`github.com/Cyenoch/mygoicons`（Lucide + Twemoji，类型化 Go 函数，可生成其它 Iconify 集合）、`github.com/yldm-tech/mygo-kubai-icons`（2871 个带悬停动画）、`github.com/xiyaowong/flagicons`（271 面国旗）、`github.com/yldm-tech/ai-logo`（1000+ AI 品牌图标）。

## 3. AI 工具 / skills / MCP

| 工具 | 安装 | 说明 |
|---|---|---|
| MyGo Skills（transmit-bug） | `npx skills add transmit-bug/mygo-skills` | 5 个技能：app 结构与测试、components、desktop、web、motion、custom drawing。与本 skill 互补，装上更稳 |
| mygo-master（yldst-dev） | `npx skills add yldst-dev/mygo-master` | 最新 API 速查 + 干净架构模板 + motion 调参 + 检查脚本 |
| mygo-acrylic（cc-hearts） | `npx skills add cc-hearts/skills --skill mygo-acrylic` | 毛玻璃窗口背景 + 半透明卡片，可直接拷的 Go 包 |
| MyGo MCP（auron-labs） | `go get github.com/auron-labs/mygo-mcp@latest` | 把视图当 headless fixture 经 MCP 暴露：检查、点击、输入、截图。**仓库已归档**，新项目优先用官方 automation 插件 |

官方内置：`mygo init` 自动写入 `.agents/skills/mygo-maintenance/`（元素生命周期、稳定身份、线程、测试）。升级 CLI 后跑 `go tool mygo install-skills` 刷新。

## 4. 官方文档索引

`https://github.com/egoist/mygo/blob/main/docs/` 下：

- 起步：`getting-started.md`、`cli.md`、`configuration.md`
- 窗口与 app：`windows.md`、`app.md`、`menus.md`、`documents.md`、`i18n.md`、`native.md`
- native UI：`ui/README.md`（每控件一页）、`ui/views.md`、`ui/layout.md`、`ui/text.md`、`ui/styling.md`、`ui/input.md`、`ui/navigation.md`、`ui/overlays.md`、`ui/drawing.md`、`ui/shaders.md`、`ui/motion.md`、`ui/testing.md`、`ui/inspector.md`、`ui/performance.md`
- web 前端：`frontend.md`、`bindings.md`、`plugins.md`
- 发布：`distribution.md`、`updates.md`、`github-actions.md`
- 官方插件：`plugins/fetch.md`、`sqlite.md`、`watch.md`、`updater.md`、`terminal.md`、`glass.md`、`game.md`、`loading.md`、`sfsymbols.md`、`automation.md`、`permissionflow.md`、`render.md`
- 示例：`examples/counter-native`（视图测试）、`examples/gallery`（控件巡览）、`examples/timeline`、`examples/chat-glow`、`examples/blackhole`（shader）

## 5. 选型建议

- 内部工具 / 配置面板 / 启动器：官方 `ui` 足够，别引库。
- 要对齐公司设计系统：Onevra 或 Lobe MyGo，全项目统一 token。
- 桌面感（macOS/Win11 原生外观）：Breeze UI。
- 开发者工具：mygo-kit（Zed 风）或 MyGo UI。
- 数据看板：mygo-native-ui + 官方 `ui.Chart`。
- 想要 AI 辅助写 UI：先装 `transmit-bug/mygo-skills`，再让 agent 读本 skill。
