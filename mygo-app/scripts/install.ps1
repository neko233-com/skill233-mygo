#Requires -Version 7.0
<#
.SYNOPSIS
  安装 mygo-app skill：全局（各 agent 家目录）或项目级（仓库内 .agents/.claude/.opencode）。

.DESCRIPTION
  默认 -Scope both：装全局 + 当前目录的项目级。
  全局位置：
    ~/.agents/skills/mygo-app          codex / opencode / 通用 agent
    ~/.claude/skills/mygo-app          claude code
    ~/.config/opencode/skills/mygo-app opencode 原生
    <doubao workspace>/.user_skills/mygo-app
  项目位置（-Project 指定，默认当前目录）：
    .agents/skills/mygo-app  .claude/skills/mygo-app  .opencode/skills/mygo-app

.EXAMPLE
  pwsh install.ps1                               # 全局 + 当前项目
  pwsh install.ps1 -Scope global                 # 只装全局
  pwsh install.ps1 -Scope project -Project D:\Code\my-app
  pwsh install.ps1 -Link                         # 用 junction/软链，改仓库即时生效
  pwsh install.ps1 -Scope project -Project . -WithAgents   # 顺手放 AGENTS.md
#>
[CmdletBinding()]
param(
    [ValidateSet("global", "project", "both")]
    [string]$Scope = "both",

    [string]$Project = ".",

    [ValidateSet("agents", "claude", "opencode", "user-skills")]
    [string[]]$Targets = @("agents", "claude", "opencode", "user-skills"),

    [switch]$Link,
    [switch]$WithAgents
)

$ErrorActionPreference = "Stop"
$source = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..")).Path
if (-not (Test-Path -LiteralPath (Join-Path $source "SKILL.md"))) {
    throw "找不到 SKILL.md，请把脚本放在 <skill>/scripts/ 下运行：$source"
}

$isWindowsHost = $true
if (Get-Variable -Name IsWindows -Scope Global -ErrorAction SilentlyContinue) { $isWindowsHost = $IsWindows }

function Install-One {
    param([string]$dest, [string]$agentName, [string]$scopeName)

    $parent = Split-Path -Parent $dest
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }

    $mode = "copy"
    if ($Link) {
        $kind = if ($isWindowsHost) { "Junction" } else { "SymbolicLink" }
        New-Item -ItemType $kind -Path $dest -Target $source | Out-Null
        $mode = "link"
    }
    else {
        Copy-Item -LiteralPath $source -Destination $dest -Recurse -Force
    }

    [pscustomobject]@{ Scope = $scopeName; Agent = $agentName; Mode = $mode; Path = $dest }
}

$rows = @()

# ---------- 全局 ----------
if ($Scope -in @("global", "both")) {
    $home_ = [Environment]::GetFolderPath("UserProfile")

    foreach ($t in $Targets) {
        switch ($t) {
            "agents" { $rows += Install-One (Join-Path $home_ ".agents\skills\mygo-app") "codex/opencode (~/.agents)" "global" }
            "claude" { $rows += Install-One (Join-Path $home_ ".claude\skills\mygo-app") "claude code (~/.claude)" "global" }
            "opencode" { $rows += Install-One (Join-Path $home_ ".config\opencode\skills\mygo-app") "opencode (~/.config/opencode)" "global" }
            "user-skills" {
                $ws = Join-Path $env:LOCALAPPDATA "DoubaoWork\User Data\Default\.doubaowork\agent_mode\workspace\.user_skills"
                if (Test-Path -LiteralPath $ws) {
                    $rows += Install-One (Join-Path $ws "mygo-app") "doubao (.user_skills)" "global"
                }
                else {
                    Write-Verbose "跳过 user-skills：$ws 不存在"
                }
            }
        }
    }
}

# ---------- 项目级 ----------
if ($Scope -in @("project", "both")) {
    if (-not (Test-Path -LiteralPath $Project)) {
        throw "项目目录不存在：$Project"
    }
    $proj = (Resolve-Path -LiteralPath $Project).Path

    foreach ($t in $Targets) {
        switch ($t) {
            "agents" { $rows += Install-One (Join-Path $proj ".agents\skills\mygo-app") "project .agents/skills" "project" }
            "claude" { $rows += Install-One (Join-Path $proj ".claude\skills\mygo-app") "project .claude/skills" "project" }
            "opencode" { $rows += Install-One (Join-Path $proj ".opencode\skills\mygo-app") "project .opencode/skills" "project" }
        }
    }

    if ($WithAgents) {
        $agentsDst = Join-Path $proj "AGENTS.md"
        if (-not (Test-Path -LiteralPath $agentsDst)) {
            Copy-Item -LiteralPath (Join-Path $source "assets\AGENTS.md") -Destination $agentsDst
            Write-Host "写入 $agentsDst"
        }
        else {
            Write-Warning "AGENTS.md 已存在，未覆盖：$agentsDst"
        }
    }
}

$rows | Format-Table -AutoSize
Write-Host ("装好了（{0}）。重开 agent 会话即可发现 mygo-app。" -f ($(if ($Link) { "软链，改仓库即时生效" } else { "拷贝，仓库更新后重跑本脚本" })))
