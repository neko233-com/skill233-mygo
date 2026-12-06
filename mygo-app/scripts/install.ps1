#Requires -Version 7.0
<#
.SYNOPSIS
  把 mygo-app skill 装到本机各种 coding agent 的 skill 目录。

.EXAMPLE
  pwsh install.ps1                          # codex/opencode(~/.agents) + claude + opencode 原生目录
  pwsh install.ps1 -Targets agents,claude   # 只装两处
  pwsh install.ps1 -Project D:\Code\my-app  # 只装到项目 .agents/skills/
#>
[CmdletBinding()]
param(
    [ValidateSet("agents", "claude", "opencode", "user-skills")]
    [string[]]$Targets = @("agents", "claude", "opencode", "user-skills"),

    [string]$Project,

    [switch]$WithAgents
)

$ErrorActionPreference = "Stop"
$source = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..")).Path
if (-not (Test-Path -LiteralPath (Join-Path $source "SKILL.md"))) {
    throw "找不到 SKILL.md，请把脚本放在 <skill>/scripts/ 下运行：$source"
}

function Install-Skill([string]$dest, [string]$label) {
    $parent = Split-Path -Parent $dest
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
    Copy-Item -LiteralPath $source -Destination $dest -Recurse -Force
    # 去掉开发期残留
    Remove-Item -LiteralPath (Join-Path $dest ".git") -Recurse -Force -ErrorAction SilentlyContinue
    [pscustomobject]@{ Agent = $label; Path = $dest }
}

$home_ = [Environment]::GetFolderPath("UserProfile")
$results = @()

if ($Project) {
    $proj = (Resolve-Path -LiteralPath $Project).Path
    $results += Install-Skill (Join-Path $proj ".agents\skills\mygo-app") "project(.agents)"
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
else {
    foreach ($t in $Targets) {
        switch ($t) {
            "agents" { $results += Install-Skill (Join-Path $home_ ".agents\skills\mygo-app") "codex/opencode (~/.agents)" }
            "claude" { $results += Install-Skill (Join-Path $home_ ".claude\skills\mygo-app") "claude code (~/.claude)" }
            "opencode" { $results += Install-Skill (Join-Path $home_ ".config\opencode\skills\mygo-app") "opencode (~/.config/opencode)" }
            "user-skills" {
                $ws = Join-Path $env:LOCALAPPDATA "DoubaoWork\User Data\Default\.doubaowork\agent_mode\workspace\.user_skills"
                if (Test-Path -LiteralPath $ws) {
                    $results += Install-Skill (Join-Path $ws "mygo-app") "doubao (.user_skills)"
                }
                else {
                    Write-Verbose "跳过 user-skills：$ws 不存在"
                }
            }
        }
    }
}

$results | Format-Table -AutoSize
Write-Host "装好了。重开 agent 会话即可发现 mygo-app。"
