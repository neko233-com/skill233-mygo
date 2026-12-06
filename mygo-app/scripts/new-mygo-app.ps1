#Requires -Version 7.0
<#
.SYNOPSIS
  创建 MyGo 桌面应用（native UI / GPU 自绘），并建同名公开 GitHub 仓库。

.EXAMPLE
  pwsh new-mygo-app.ps1 -Name cafe-manager
  pwsh new-mygo-app.ps1 -Name "Cafe Manager" -Dir cafe-manager -Identifier com.neko233.cafemanager
  pwsh new-mygo-app.ps1 -Name toy -Root D:\Code -NoRepo
  pwsh new-mygo-app.ps1 -Name toy -Skill none     # 不往新项目放本 skill
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)]
    [string]$Name,

    [string]$Module,
    [string]$Identifier,
    [string]$Dir,
    [string]$Root = ".",
    [ValidateSet("copy", "link", "none")]
    [string]$Skill = "copy",
    [switch]$Private,
    [switch]$NoRepo
)

$ErrorActionPreference = "Stop"

function Convert-ToKebab([string]$s) {
    $x = $s.Trim()
    $x = [regex]::Replace($x, '([a-z0-9])([A-Z])', '$1-$2')
    $x = [regex]::Replace($x, '[\s_]+', '-')
    $x = [regex]::Replace($x, '[^A-Za-z0-9\-]', '-')
    $x = [regex]::Replace($x, '-{2,}', '-')
    return $x.ToLowerInvariant().Trim('-')
}

$repo = if ($Dir) { $Dir.Trim() } else { Convert-ToKebab $Name }
if (-not $repo) {
    throw "无法从 '$Name' 推导出合法目录名，请用 -Dir 指定英文 kebab-case 目录。"
}
if ($repo -match '[^a-z0-9\-]' -or $repo -notmatch '^[a-z0-9][a-z0-9\-]*$') {
    Write-Warning "目录名 '$repo' 不是标准 kebab-case，GitHub 仓库名可能被拒。建议 -Dir 传英文小写连字符。"
}

if (-not (Test-Path -LiteralPath $Root)) {
    New-Item -ItemType Directory -Path $Root -Force | Out-Null
}
$Root = (Resolve-Path -LiteralPath $Root).Path
$target = Join-Path $Root $repo

if ((Test-Path -LiteralPath $target) -and (Get-ChildItem -Force -LiteralPath $target | Select-Object -First 1)) {
    throw "目录已存在且非空：$target"
}

$login = $null
$ghAvailable = $null -ne (Get-Command gh -ErrorAction SilentlyContinue)
if ($ghAvailable) {
    $login = (& gh api user --jq '.login' 2>$null)
    if ($LASTEXITCODE -ne 0 -or -not $login) { $login = $null }
}
if (-not $login) {
    if ($ghAvailable) { Write-Warning "gh 未登录，跳过仓库创建（可先 gh auth login）。" }
    else { Write-Warning "未安装 gh，跳过仓库创建。" }
    $NoRepo = $true
}
if (-not $Module) {
    $Module = if ($login) { "github.com/$login/$repo" } else { $repo }
}

# 1) 脚手架：必须是 native 模板
Write-Host "==> mygo init -template native $repo  (module: $Module)"
Push-Location -LiteralPath $Root
try {
    & go run github.com/egoist/mygo/cmd/mygo@latest init -template native -name $Name -module $Module $repo
    if ($LASTEXITCODE -ne 0) { throw "mygo init 失败（exit $LASTEXITCODE）" }
}
finally {
    Pop-Location
}
if (-not (Test-Path -LiteralPath (Join-Path $target "main.go"))) {
    throw "未找到生成的项目：$target"
}

Push-Location -LiteralPath $target
try {
    # 2) 配置：显示名 + 合法 bundle identifier
    $cfgPath = "mygo.json"
    if (Test-Path -LiteralPath $cfgPath) {
        $cfg = Get-Content -Raw -LiteralPath $cfgPath | ConvertFrom-Json
        $cfg.name = $Name
        if (-not $Identifier) {
            $parts = $Module -split '/'
            $owner = if ($parts.Count -ge 2) { $parts[1] } else { "example" }
            $ownerId = ($owner.ToLowerInvariant() -replace '[^a-z0-9]', '')
            $appId = ($repo -replace '[^a-z0-9]', '')
            $Identifier = "com.$ownerId.$appId"
        }
        $cfg.identifier = $Identifier
        ($cfg | ConvertTo-Json -Depth 10) | Set-Content -LiteralPath $cfgPath -Encoding utf8
        Write-Host "==> mygo.json identifier = $Identifier"
    }

    # 3) 放一份项目级 agent 规则（codex/opencode/claude 都读）
    $agentsSrc = Join-Path $PSScriptRoot "..\assets\AGENTS.md"
    if (Test-Path -LiteralPath $agentsSrc) {
        Copy-Item -LiteralPath $agentsSrc -Destination "AGENTS.md" -Force
        Write-Host "==> 写入 AGENTS.md"
    }

    # 3.1) 项目级 skill：随仓库提交，任何 agent 打开即用
    if ($Skill -ne "none") {
        $skillSrc = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..")).Path
        $skillDst = ".agents\skills\mygo-app"
        New-Item -ItemType Directory -Path (Split-Path $skillDst) -Force | Out-Null
        if (Test-Path -LiteralPath $skillDst) { Remove-Item -LiteralPath $skillDst -Recurse -Force }
        if ($Skill -eq "link") {
            New-Item -ItemType Junction -Path $skillDst -Target $skillSrc | Out-Null
            # junction 不进 git，避免把外部目录当普通文件提交
            Add-Content -LiteralPath ".gitignore" -Value ".agents/skills/mygo-app/"
        }
        else {
            Copy-Item -LiteralPath $skillSrc -Destination $skillDst -Recurse -Force
        }
        Write-Host "==> 项目级 skill: .agents/skills/mygo-app ($Skill)"
    }

    # 4) git + 首次提交（本机没配身份时用 GitHub 账号兜底，只写本仓库的 --local）
    git init -b main | Out-Null
    $gName = git config --get user.name
    $gEmail = git config --get user.email
    if (-not $gName -or -not $gEmail) {
        $fbName = if ($login) { $login } else { "mygo-dev" }
        $fbEmail = if ($login) { "$login@users.noreply.github.com" } else { "dev@localhost" }
        git config --local user.name $fbName
        git config --local user.email $fbEmail
        Write-Warning "本机 git 未配置身份，已为本仓库设置 $fbName <$fbEmail>"
    }
    git add -A
    git commit -m "feat: init $repo with MyGo native UI" --quiet
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "首次提交失败（检查 git user.name/user.email），跳过建仓。"
        $NoRepo = $true
    }

    # 5) 同名公开仓库并推送
    if (-not $NoRepo) {
        $vis = if ($Private) { "--private" } else { "--public" }
        Write-Host "==> gh repo create $repo $vis --source . --remote origin --push"
        & gh repo create $repo $vis --source . --remote origin --push
        if ($LASTEXITCODE -ne 0) { Write-Warning "仓库创建/推送失败，本地项目已完成：$target" }
    }

    Write-Host ""
    Write-Host "完成：$target"
    Write-Host "  cd `"$target`""
    Write-Host "  go tool mygo dev      # 热重载开发"
    Write-Host "  go test ./...         # 视图测试"
    Write-Host "  go tool mygo vet      # 生命周期检查"
    Write-Host "  go tool mygo build    # 出包"
}
finally {
    Pop-Location
}
