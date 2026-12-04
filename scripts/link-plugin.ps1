<#
.SYNOPSIS
    Links this local roblox-devkit plugin into a Roblox MVP workspace (.agents/plugins.json).
.DESCRIPTION
    Writes <ProjectDir>\.agents\plugins.json (UTF-8 without BOM) with an explicit forward-slash
    absolute path to this repo's plugins/ directory. Use this after cloning an existing MVP onto
    a new device or moving your roblox-devkit checkout.
#>
[CmdletBinding()]
param(
    [string]$ProjectDir = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$RepoRoot = Split-Path -Parent $PSScriptRoot
$PluginsPath = Join-Path $RepoRoot 'plugins'
$PluginJsonPath = Join-Path $PluginsPath 'roblox-devkit\plugin.json'

if (-not (Test-Path -LiteralPath $PluginJsonPath)) {
    throw "Missing plugin manifest at $PluginJsonPath"
}

if ([string]::IsNullOrWhiteSpace($ProjectDir)) {
    $ProjectDir = (Get-Location).Path
}
if (-not (Test-Path -LiteralPath $ProjectDir)) {
    throw "Project directory does not exist: $ProjectDir"
}

$ResolvedProject = (Resolve-Path -LiteralPath $ProjectDir).Path
$PluginsDirForward = (Resolve-Path -LiteralPath $PluginsPath).Path.Replace('\', '/')

$agentsDir = Join-Path $ResolvedProject '.agents'
if (-not (Test-Path -LiteralPath $agentsDir)) {
    New-Item -ItemType Directory -Path $agentsDir -Force | Out-Null
}

$manifestJson = ([ordered]@{
    entries = @(
        [ordered]@{
            path = $PluginsDirForward
            include_only = @('roblox-devkit')
        }
    )
} | ConvertTo-Json -Depth 5) + "`n"

$targetManifest = Join-Path $agentsDir 'plugins.json'
[System.IO.File]::WriteAllText($targetManifest, $manifestJson, $Utf8NoBom)

Write-Host "PASS: Linked roblox-devkit ($PluginsDirForward) -> $targetManifest" -ForegroundColor Green
Write-Host "Reload/reopen $ResolvedProject in Antigravity so 'roblox-devkit' loads under Settings -> Projects -> Customizations." -ForegroundColor Cyan
exit 0
