# mygo CLI 参考

官方：`https://github.com/egoist/mygo/blob/main/docs/cli.md`

## 拿 CLI 的三种方式

```powershell
go run github.com/egoist/mygo/cmd/mygo@latest <cmd>   # 不安装，最省事
go install github.com/egoist/mygo/cmd/mygo@latest     # 进 PATH
go tool mygo <cmd>                                    # 项目内，锁定 go.mod 里 pin 的版本（native 模板首选）
```

native 模板的 `go.mod` 里有 `tool github.com/egoist/mygo/cmd/mygo`，所以项目内统一写 `go tool mygo`。
web 模板用 npm 包 `mygo-cli`（`bun run dev` 只是 `mygo dev` 的别名）。

## 命令

| 命令 | 作用 |
|---|---|
| `mygo init [-template native\|web] [-name N] [-module M] [-mygo path] <dir>` | 建项目，并装入 `.agents/skills/` 官方技能 |
| `mygo install-skills [dir]` | 更新/补装官方 agent 技能（会覆盖 `mygo-maintenance` 等内置文件） |
| `mygo dev [dir]` | 热重载；改 Go/配置/图标/资源/i18n 自动重建重启；编译失败保留旧进程 |
| `mygo dev -web [-port 5174] [-open]` | 编译到 WASM 在浏览器跑（WebGL2），适合 agent 截图验收 |
| `mygo dev -background` | 启动不抢焦点，编辑器保存时窗口不弹到最前 |
| `mygo dev -lang de` | 用指定语言/伪 locale 跑（`en-XA`、`ar-XB` 测布局） |
| `mygo vet [-json] [dir]` | `go vet` + native UI 生命周期检查；有发现退出码 1 |
| `mygo build [dir]` | 出包到 `build/<os>-<arch>/` |
| `mygo generate [-o file]` | 生成 TypeScript client + i18n 函数（仅 web 前端需要；dev/build 会自动跑） |
| `mygo i18n check [-generated]` | 校验语言目录；CI 用 `-generated` 比对生成文件 |
| `mygo keygen` | 生成自动更新签名密钥 |
| `mygo doctor` | 检查 Go/Bun/WebView/NSIS/signtool/gh/签名身份 |
| `mygo version` | 版本 |
| `mygo native new/add/build/check/call` | 实验性 native modules（Swift/Kotlin/Rust/Zig），一般用不到 |

## build 常用 flag

| flag | 说明 |
|---|---|
| `-platform darwin/universal,windows/amd64,linux/amd64` | 交叉编译；`web` / `js-wasm` 出静态站点 |
| `-debug` | 保留 Web Inspector / native inspector；Android APK 可调试 |
| `-o dir` | 输出目录（默认配置里的 `out`） |
| `-version "v1.2.3"` | 覆盖版本号，通常 `$(git describe --tags)` |
| `-upload` | 用 `gh` 把安装包/更新包传成 draft GitHub Release（需 `updates.github` 配置） |
| `-max-size 30` | 单二进制超过 N MB 直接失败，体积预算用 |
| `-sign` / `-skip-dmg` / `-skip-notarize` / `-skip-installer` | macOS 签名、跳过 dmg/公证、跳过 Windows 安装包 |

## 环境变量

| 变量 | 用途 |
|---|---|
| `CGO_ENABLED=1` | 依赖需要 cgo 时才开（默认 0） |
| `GOTOOLCHAIN=auto` | Go 版本低于 go.mod 要求时自动下载（**推荐常开**） |
| `MYGO_INSPECTOR=1` | 生产构建也保留 native inspector |
| `MYGO_LOCALE` | 强制运行语言 |
| `MYGO_LDFLAGS` | 追加 ldflags，如注入 `-X pkg.Version=` |
| `MYGO_UPDATER_PRIVATE_KEY` | 签名更新包 |
| `GOFLAGS=-tags=mygo_nowebview` | Windows 完全不要 WebView2 时打 tag |

## mygo.json（native 模板）

```json
{
  "name": "Cafe Manager",
  "identifier": "com.neko233.cafemanager",
  "version": "0.1.0",
  "out": "build",
  "ios": { "minimumSystemVersion": "17.0" },
  "android": { "minSdk": 26 }
}
```

- `identifier` 决定应用数据目录、单实例锁、权限归属，上线后不要改。
- 可加 `macos.signingIdentity`、`macos.notarize`、`updates.github`、`windows.certificate` 等发布字段（见 `docs/configuration.md`）。

## 产物

| 平台 | 输出 |
|---|---|
| Windows | `<Name>.exe` + `<name>-setup-<ver>-amd64.exe`（NSIS）+ `install.ps1` |
| macOS | `<Name>.app` + `<name>-<ver>-arm64.dmg` |
| Linux | 可执行文件 + desktop entry + icon、`install.sh`、`.deb`、`.rpm` |

## 发布路径

1. 打 tag：`git tag v0.1.0 && git push --tags`
2. 本机构建并上传：`go tool mygo build -version v0.1.0 -upload`
3. 或交给 CI：官方 workflow 见 `docs/github-actions.md`，push tag 时自动三平台构建、签名、公证并发 Release。

自动更新：`mygo keygen` 生成密钥 → 配置 `updates.github` / `updates.s3` → 打包时带 `MYGO_UPDATER_PRIVATE_KEY`；客户端用官方 `plugins/updater`（Sparkle 风格更新窗口，支持 delta）。
