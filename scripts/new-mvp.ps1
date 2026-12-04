<#
.SYNOPSIS
    Scaffolds a new 1-Week MVP workspace from starter-kit/ and links plugins/roblox-devkit.
.DESCRIPTION
    Clones starter-kit/ into <ParentDir>\<Name> (or into an existing empty/git-only folder with
    -TargetDir ... -InPlace), configures .agents/plugins.json with an explicit absolute path to
    plugins/, injects project name, Wally scope, and Asphalt creator ID, initializes Git, syncs
    Wally/Rojo/luau-lsp packages, and runs scripts/verify.ps1.
#>
[CmdletBinding()]
param(
    [string]$Name = '',

    [string]$ParentDir = '',

    [string]$TargetDir = '',

    [switch]$InPlace,

    [long]$CreatorId = -1,

    [string]$WallyScope = '',

    [switch]$SkipGitInit,
    [switch]$SkipVerify
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$RepoRoot = Split-Path -Parent $PSScriptRoot
$StarterKitDir = Join-Path $RepoRoot 'starter-kit'
$LinkPluginScript = Join-Path $RepoRoot 'scripts\link-plugin.ps1'
$WizardScript = Join-Path $RepoRoot 'scripts\setup-human-wizard.ps1'

if (-not (Test-Path -LiteralPath $StarterKitDir)) {
    throw "Missing starter-kit directory at $StarterKitDir"
}

if (-not [string]::IsNullOrWhiteSpace($TargetDir)) {
    if ([string]::IsNullOrWhiteSpace($Name)) {
        $inferred = (Split-Path -Leaf $TargetDir.TrimEnd('\', '/')).ToLowerInvariant()
        $inferred = [regex]::Replace($inferred, '[^a-z0-9]+', '-').Trim('-')
        $Name = $inferred
    }
}

if ([string]::IsNullOrWhiteSpace($Name) -or ($Name -notmatch '^[a-z0-9]+(-[a-z0-9]+)*$')) {
    throw "Invalid or missing -Name '$Name'. Use lowercase kebab-case matching ^[a-z0-9]+(-[a-z0-9]+)*$ (e.g. my-game)."
}

# Resolve CreatorId: explicit flag -> ROBLOX_CREATOR_ID env var -> 0 (placeholder)
if ($CreatorId -lt 0) {
    $envCreator = $env:ROBLOX_CREATOR_ID
    if ([string]::IsNullOrWhiteSpace($envCreator)) {
        $envCreator = [Environment]::GetEnvironmentVariable('ROBLOX_CREATOR_ID', 'User')
    }
    if (-not [string]::IsNullOrWhiteSpace($envCreator) -and ($envCreator -match '^\d+$')) {
        $CreatorId = [long]$envCreator
    } else {
        $CreatorId = 0
    }
}

# Resolve WallyScope: explicit flag -> ROBLOX_WALLY_SCOPE env var -> sanitized Windows username -> 'devkit'
if ([string]::IsNullOrWhiteSpace($WallyScope)) {
    $envScope = $env:ROBLOX_WALLY_SCOPE
    if ([string]::IsNullOrWhiteSpace($envScope)) {
        $envScope = [Environment]::GetEnvironmentVariable('ROBLOX_WALLY_SCOPE', 'User')
    }
    if (-not [string]::IsNullOrWhiteSpace($envScope) -and ($envScope -match '^[a-z0-9_-]+$')) {
        $WallyScope = $envScope
    } else {
        $sanitizedUser = ''
        if (-not [string]::IsNullOrWhiteSpace($env:USERNAME)) {
            $sanitizedUser = [regex]::Replace($env:USERNAME.ToLowerInvariant(), '[^a-z0-9_-]+', '')
        }
        $WallyScope = if ([string]::IsNullOrWhiteSpace($sanitizedUser)) { 'devkit' } else { $sanitizedUser }
    }
}

if ($WallyScope -notmatch '^[a-z0-9_-]+$') {
    throw "Invalid -WallyScope '$WallyScope'. Use lowercase characters matching ^[a-z0-9_-]+$."
}

# Resolve destination directory
$ResolvedTarget = ''
if (-not [string]::IsNullOrWhiteSpace($TargetDir)) {
    if (Test-Path -LiteralPath $TargetDir) {
        if (-not $InPlace) {
            throw "Target directory already exists: $TargetDir (pass -InPlace to initialize an already-created empty folder)"
        }
        $ResolvedTarget = (Resolve-Path -LiteralPath $TargetDir).Path
        if ((Test-Path -LiteralPath (Join-Path $ResolvedTarget 'default.project.json')) -or (Test-Path -LiteralPath (Join-Path $ResolvedTarget 'src'))) {
            throw "Target directory already looks initialized (found default.project.json or src/): $ResolvedTarget"
        }
    } else {
        New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
        $ResolvedTarget = (Resolve-Path -LiteralPath $TargetDir).Path
    }
} else {
    if ([string]::IsNullOrWhiteSpace($ParentDir)) {
        $ParentDir = Split-Path -Parent $RepoRoot
    }
    if (-not (Test-Path -LiteralPath $ParentDir)) {
        New-Item -ItemType Directory -Path $ParentDir -Force | Out-Null
    }
    $ResolvedParent = (Resolve-Path -LiteralPath $ParentDir).Path
    $candidateTarget = Join-Path $ResolvedParent $Name
    if (Test-Path -LiteralPath $candidateTarget) {
        if (-not $InPlace) {
            throw "Target directory already exists: $candidateTarget (pass -InPlace to initialize an already-created empty folder)"
        }
        if ((Test-Path -LiteralPath (Join-Path $candidateTarget 'default.project.json')) -or (Test-Path -LiteralPath (Join-Path $candidateTarget 'src'))) {
            throw "Target directory already looks initialized (found default.project.json or src/): $candidateTarget"
        }
    } else {
        New-Item -ItemType Directory -Path $candidateTarget -Force | Out-Null
    }
    $ResolvedTarget = (Resolve-Path -LiteralPath $candidateTarget).Path
}

$ExcludedDirs = @('.git', 'Packages', 'ServerPackages', 'dist', '.tools')
$ExcludedFiles = @('sourcemap.json', 'roblox.yml', 'wally.lock', 'plugins.json')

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

Write-Host "Scaffolding 1-Week MVP '$Name' (scope='$WallyScope', creatorId=$CreatorId) at $ResolvedTarget..." -ForegroundColor Cyan
Copy-StarterTree -Source $StarterKitDir -Dest $ResolvedTarget

# Link plugins/roblox-devkit with explicit forward-slash absolute path
Invoke-Step -Label 'link-plugin.ps1' -Exe 'powershell' -Arguments @('-ExecutionPolicy', 'Bypass', '-File', $LinkPluginScript, '-ProjectDir', $ResolvedTarget)

# Inject project name into Rojo manifests
foreach ($projName in @('default.project.json', 'build.project.json')) {
    $projPath = Join-Path $ResolvedTarget $projName
    $raw = [System.IO.File]::ReadAllText($projPath)
    $updated = $raw.Replace('"name": "roblox-mvp"', "`"name`": `"$Name`"")
    Write-Utf8NoBom -Path $projPath -Content $updated
}

# Inject package name into wally.toml
$wallyPath = Join-Path $ResolvedTarget 'wally.toml'
$wallyRaw = [System.IO.File]::ReadAllText($wallyPath)
$wallyUpdated = [regex]::Replace($wallyRaw, 'name\s*=\s*"[^"]+"', "name = `"$WallyScope/$Name`"", 1)
Write-Utf8NoBom -Path $wallyPath -Content $wallyUpdated

# Inject creator.id into asphalt.toml
$asphaltPath = Join-Path $ResolvedTarget 'asphalt.toml'
$asphaltRaw = [System.IO.File]::ReadAllText($asphaltPath)
$asphaltUpdated = [regex]::Replace($asphaltRaw, '(?m)^id\s*=\s*\d+', "id = $CreatorId", 1)
Write-Utf8NoBom -Path $asphaltPath -Content $asphaltUpdated

Push-Location $ResolvedTarget
try {
    if (-not $SkipGitInit) {
        if (-not (Test-Path -LiteralPath (Join-Path $ResolvedTarget '.git'))) {
            Invoke-Step -Label 'git init' -Exe 'git' -Arguments @('init')
        }
        $hooksDir = Join-Path $ResolvedTarget '.git\hooks'
        if (-not (Test-Path -LiteralPath $hooksDir)) {
            New-Item -ItemType Directory -Path $hooksDir -Force | Out-Null
        }
        $preCommitPath = Join-Path $hooksDir 'pre-commit'
        if (-not (Test-Path -LiteralPath $preCommitPath)) {
            $preCommit = "#!/usr/bin/env sh`nset -eu`npowershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1`n"
            Write-Utf8NoBom -Path $preCommitPath -Content $preCommit
        }
    }

    if (-not $SkipVerify) {
        Invoke-Step -Label 'sync-packages.ps1' -Exe 'powershell' -Arguments @('-ExecutionPolicy', 'Bypass', '-File', 'scripts/sync-packages.ps1')
        Invoke-Step -Label 'verify.ps1' -Exe 'powershell' -Arguments @('-ExecutionPolicy', 'Bypass', '-File', 'scripts/verify.ps1')
    }
} finally {
    Pop-Location
}

$exportsDir = Join-Path $ResolvedTarget 'assets\exports'
Write-Host "`nPASS: MVP scaffold ready at $ResolvedTarget" -ForegroundColor Green
if ($CreatorId -eq 0) {
    Write-Host "  [NOTE] asphalt.toml creator.id is 0. Set ROBLOX_CREATOR_ID (via setup-human-wizard.ps1 -Stage 2) or edit asphalt.toml before running 'asphalt sync cloud'." -ForegroundColor Yellow
}
Write-Host "Next Day-0 steps:" -ForegroundColor Cyan
Write-Host "  1. Open $ResolvedTarget in Antigravity and verify 'roblox-devkit' loads under Settings -> Projects -> Customizations." -ForegroundColor White
Write-Host "  2. Run Stage 3 human setup for your Private Experience & Upload Folder:" -ForegroundColor White
Write-Host "     powershell -ExecutionPolicy Bypass -File `"$WizardScript`" -Stage 3 -UploadFolder `"$exportsDir`"" -ForegroundColor DarkGray
Write-Host "  3. If migrating from a global Roblox_Studio MCP entry, run Stage 5 once:" -ForegroundColor White
Write-Host "     powershell -ExecutionPolicy Bypass -File `"$WizardScript`" -Stage 5" -ForegroundColor DarkGray
exit 0
