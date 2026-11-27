<#
.SYNOPSIS
    Scaffolds a new 1-Week MVP workspace from starter-kit/ and links plugins/roblox-devkit.
.DESCRIPTION
    Clones starter-kit/ into <ParentDir>\<Name>, configures .agents/plugins.json with an
    explicit absolute path to plugins/, injects project name and Asphalt creator ID,
    initializes Git, syncs Wally/Rojo/luau-lsp packages, and runs scripts/verify.ps1.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-z0-9]+(-[a-z0-9]+)*$')]
    [string]$Name,

    [string]$ParentDir = '',

    [long]$CreatorId = 4313371825,

    [ValidatePattern('^[a-z0-9_-]+$')]
    [string]$WallyScope = 'ivan',

    [switch]$SkipGitInit,
    [switch]$SkipVerify
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$RepoRoot = Split-Path -Parent $PSScriptRoot
$StarterKitDir = Join-Path $RepoRoot 'starter-kit'
$PluginsDir = (Resolve-Path -LiteralPath (Join-Path $RepoRoot 'plugins')).Path.Replace('\', '/')

if (-not (Test-Path -LiteralPath $StarterKitDir)) {
    throw "Missing starter-kit directory at $StarterKitDir"
}

if ([string]::IsNullOrWhiteSpace($ParentDir)) {
    $ParentDir = Split-Path -Parent $RepoRoot
}

if (-not (Test-Path -LiteralPath $ParentDir)) {
    New-Item -ItemType Directory -Path $ParentDir -Force | Out-Null
}
$ResolvedParent = (Resolve-Path -LiteralPath $ParentDir).Path
$TargetDir = Join-Path $ResolvedParent $Name

if (Test-Path -LiteralPath $TargetDir) {
    throw "Target directory already exists: $TargetDir"
}

$ExcludedDirs = @('.git', 'Packages', 'ServerPackages', 'dist', '.tools')
$ExcludedFiles = @('sourcemap.json', 'roblox.yml', 'wally.lock')

function Copy-StarterTree {
    param(
        [string]$Source,
        [string]$Dest
    )
    if (-not (Test-Path -LiteralPath $Dest)) {
        New-Item -ItemType Directory -Path $Dest -Force | Out-Null
    }
    foreach ($file in [System.IO.Directory]::GetFiles($Source)) {
        $fname = [System.IO.Path]::GetFileName($file)
        if ($ExcludedFiles -contains $fname) {
            continue
        }
        [System.IO.File]::Copy($file, (Join-Path $Dest $fname), $true)
    }
    foreach ($dir in [System.IO.Directory]::GetDirectories($Source)) {
        $dname = [System.IO.Path]::GetFileName($dir)
        if ($ExcludedDirs -contains $dname) {
            continue
        }
        Copy-StarterTree -Source $dir -Dest (Join-Path $Dest $dname)
    }
}

function Write-Utf8NoBom {
    param(
        [string]$Path,
        [string]$Content
    )
    [System.IO.File]::WriteAllText($Path, $Content, $Utf8NoBom)
}

function Invoke-Step {
    param(
        [string]$Label,
        [string]$Exe,
        [string[]]$Arguments
    )
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & $Exe @Arguments
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevPref
    }
    if ($code -ne 0) {
        throw "$Label failed with exit code $code"
    }
}

Write-Host "Scaffolding 1-Week MVP '$Name' at $TargetDir..." -ForegroundColor Cyan
Copy-StarterTree -Source $StarterKitDir -Dest $TargetDir

# Link plugins/roblox-devkit with explicit forward-slash absolute path
$agentsDir = Join-Path $TargetDir '.agents'
if (-not (Test-Path -LiteralPath $agentsDir)) {
    New-Item -ItemType Directory -Path $agentsDir -Force | Out-Null
}
$pluginsManifest = [ordered]@{
    entries = @(
        [ordered]@{
            path = $PluginsDir
            include_only = @('roblox-devkit')
        }
    )
} | ConvertTo-Json -Depth 5
Write-Utf8NoBom -Path (Join-Path $agentsDir 'plugins.json') -Content ($pluginsManifest + "`n")

# Inject project name into Rojo manifests
foreach ($projName in @('default.project.json', 'build.project.json')) {
    $projPath = Join-Path $TargetDir $projName
    $raw = [System.IO.File]::ReadAllText($projPath)
    $updated = $raw.Replace('"name": "roblox-mvp"', "`"name`": `"$Name`"")
    Write-Utf8NoBom -Path $projPath -Content $updated
}

# Inject package name into wally.toml
$wallyPath = Join-Path $TargetDir 'wally.toml'
$wallyRaw = [System.IO.File]::ReadAllText($wallyPath)
$wallyUpdated = [regex]::Replace($wallyRaw, 'name\s*=\s*"[^"]+"', "name = `"$WallyScope/$Name`"", 1)
Write-Utf8NoBom -Path $wallyPath -Content $wallyUpdated

# Inject creator.id into asphalt.toml
$asphaltPath = Join-Path $TargetDir 'asphalt.toml'
$asphaltRaw = [System.IO.File]::ReadAllText($asphaltPath)
$asphaltUpdated = [regex]::Replace($asphaltRaw, '(?m)^id\s*=\s*\d+', "id = $CreatorId", 1)
Write-Utf8NoBom -Path $asphaltPath -Content $asphaltUpdated

Push-Location $TargetDir
try {
    if (-not $SkipGitInit) {
        Invoke-Step -Label 'git init' -Exe 'git' -Arguments @('init')
        $hooksDir = Join-Path $TargetDir '.git\hooks'
        if (-not (Test-Path -LiteralPath $hooksDir)) {
            New-Item -ItemType Directory -Path $hooksDir -Force | Out-Null
        }
        $preCommit = "#!/usr/bin/env sh`nset -eu`npowershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1`n"
        Write-Utf8NoBom -Path (Join-Path $hooksDir 'pre-commit') -Content $preCommit
    }

    if (-not $SkipVerify) {
        Invoke-Step -Label 'sync-packages.ps1' -Exe 'powershell' -Arguments @('-ExecutionPolicy', 'Bypass', '-File', 'scripts/sync-packages.ps1')
        Invoke-Step -Label 'verify.ps1' -Exe 'powershell' -Arguments @('-ExecutionPolicy', 'Bypass', '-File', 'scripts/verify.ps1')
    }
} finally {
    Pop-Location
}

$exportsDir = Join-Path $TargetDir 'assets\exports'
Write-Host "`nPASS: MVP scaffold ready at $TargetDir" -ForegroundColor Green
Write-Host "Next Day-0 steps:" -ForegroundColor Cyan
Write-Host "  1. Open $TargetDir in Antigravity and verify 'roblox-devkit' loads under Settings -> Projects -> Customizations." -ForegroundColor White
Write-Host "  2. Run Stage 3 human setup for your Private Experience & Upload Folder:" -ForegroundColor White
Write-Host "     powershell -ExecutionPolicy Bypass -File scripts/setup-human-wizard.ps1 -Stage 3 -UploadFolder `"$exportsDir`"" -ForegroundColor DarkGray
Write-Host "  3. Once roblox-devkit_studio connects cleanly, remove global Roblox_Studio:" -ForegroundColor White
Write-Host "     powershell -ExecutionPolicy Bypass -File scripts/setup-human-wizard.ps1 -Stage 5" -ForegroundColor DarkGray
exit 0
