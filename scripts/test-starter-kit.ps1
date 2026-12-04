<#
.SYNOPSIS
    Fast iterative verifier for starter-kit/ using a cached temp workspace.
.DESCRIPTION
    Reuses %TEMP%\roblox-devkit-smoke (preserving .tools/, Packages/, ServerPackages/, and roblox.yml)
    while overlaying updated starter-kit/ files, then runs verify.ps1, build-release.ps1, and
    audit_rbxl.luau against dist/release.rbxl. Pass -Clean for a full cold scaffold via new-mvp.ps1.
#>
[CmdletBinding()]
param(
    [switch]$Clean,
    [switch]$SkipReleaseBuild
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$RepoRoot = Split-Path -Parent $PSScriptRoot
$StarterKitDir = Join-Path $RepoRoot 'starter-kit'
$PluginsDir = (Resolve-Path -LiteralPath (Join-Path $RepoRoot 'plugins')).Path.Replace('\', '/')
$SmokeName = 'roblox-devkit-smoke'
$SmokeDir = Join-Path $env:TEMP $SmokeName
$Stopwatch = [System.Diagnostics.Stopwatch]::StartNew()

$PreservedDirs = @('.git', 'Packages', 'ServerPackages', 'dist', '.tools')
$PreservedFiles = @('sourcemap.json', 'roblox.yml', 'wally.lock')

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

function Sync-StarterOverlay {
    param(
        [string]$Source,
        [string]$Dest
    )
    if (-not (Test-Path -LiteralPath $Dest)) {
        New-Item -ItemType Directory -Path $Dest -Force | Out-Null
    }

    $srcFiles = @{}
    foreach ($file in [System.IO.Directory]::GetFiles($Source)) {
        $fname = [System.IO.Path]::GetFileName($file)
        if ($PreservedFiles -contains $fname) {
            continue
        }
        $srcFiles[$fname] = $true
        [System.IO.File]::Copy($file, (Join-Path $Dest $fname), $true)
    }

    foreach ($destFile in [System.IO.Directory]::GetFiles($Dest)) {
        $dfname = [System.IO.Path]::GetFileName($destFile)
        if (($PreservedFiles -contains $dfname) -or $srcFiles.ContainsKey($dfname)) {
            continue
        }
        Remove-Item -LiteralPath $destFile -Force
    }

    $srcDirs = @{}
    foreach ($dir in [System.IO.Directory]::GetDirectories($Source)) {
        $dname = [System.IO.Path]::GetFileName($dir)
        if ($PreservedDirs -contains $dname) {
            continue
        }
        $srcDirs[$dname] = $true
        Sync-StarterOverlay -Source $dir -Dest (Join-Path $Dest $dname)
    }

    foreach ($destDir in [System.IO.Directory]::GetDirectories($Dest)) {
        $ddname = [System.IO.Path]::GetFileName($destDir)
        if (($PreservedDirs -contains $ddname) -or $srcDirs.ContainsKey($ddname)) {
            continue
        }
        Remove-Item -LiteralPath $destDir -Recurse -Force
    }
}

$needsFullSync = $Clean -or (-not (Test-Path -LiteralPath $SmokeDir)) -or (-not (Test-Path -LiteralPath (Join-Path $SmokeDir 'Packages'))) -or (-not (Test-Path -LiteralPath (Join-Path $SmokeDir '.tools\globalTypes.d.luau')))

if ($Clean -and (Test-Path -LiteralPath $SmokeDir)) {
    Remove-Item -LiteralPath $SmokeDir -Recurse -Force
}

if (-not (Test-Path -LiteralPath $SmokeDir)) {
    Invoke-Step -Label 'new-mvp.ps1' -Exe 'powershell' -Arguments @(
        '-ExecutionPolicy', 'Bypass',
        '-File', (Join-Path $RepoRoot 'scripts\new-mvp.ps1'),
        '-Name', $SmokeName,
        '-ParentDir', $env:TEMP,
        '-SkipGitInit',
        '-SkipVerify'
    )
    $needsFullSync = $true
} else {
    $prevWally = ''
    $smokeWallyPath = Join-Path $SmokeDir 'wally.toml'
    if (Test-Path -LiteralPath $smokeWallyPath) {
        $prevWally = [System.IO.File]::ReadAllText($smokeWallyPath)
    }

    Sync-StarterOverlay -Source $StarterKitDir -Dest $SmokeDir

    $pluginsManifest = ([ordered]@{
        entries = @(
            [ordered]@{
                path = $PluginsDir
                include_only = @('roblox-devkit')
            }
        )
    } | ConvertTo-Json -Depth 5) + "`n"
    [System.IO.File]::WriteAllText((Join-Path $SmokeDir '.agents\plugins.json'), $pluginsManifest, $Utf8NoBom)

    foreach ($projName in @('default.project.json', 'build.project.json')) {
        $projPath = Join-Path $SmokeDir $projName
        $updated = ([System.IO.File]::ReadAllText($projPath)).Replace('"name": "roblox-mvp"', "`"name`": `"$SmokeName`"")
        [System.IO.File]::WriteAllText($projPath, $updated, $Utf8NoBom)
    }

    $wallyRaw = [System.IO.File]::ReadAllText($smokeWallyPath)
    $wallyUpdated = [regex]::Replace($wallyRaw, 'name\s*=\s*"[^"]+"', "name = `"devkit/$SmokeName`"", 1)
    [System.IO.File]::WriteAllText($smokeWallyPath, $wallyUpdated, $Utf8NoBom)

    if ($prevWally -ne $wallyUpdated) {
        $needsFullSync = $true
    }
}

Push-Location $SmokeDir
try {
    if ($needsFullSync) {
        Invoke-Step -Label 'sync-packages.ps1' -Exe 'powershell' -Arguments @('-ExecutionPolicy', 'Bypass', '-File', 'scripts/sync-packages.ps1')
    }
    Invoke-Step -Label 'verify.ps1' -Exe 'powershell' -Arguments @('-ExecutionPolicy', 'Bypass', '-File', 'scripts/verify.ps1')
    if (-not $SkipReleaseBuild) {
        Invoke-Step -Label 'build-release.ps1' -Exe 'powershell' -Arguments @('-ExecutionPolicy', 'Bypass', '-File', 'scripts/build-release.ps1')
        Invoke-Step -Label 'audit_rbxl.luau' -Exe 'lune' -Arguments @('run', 'scripts/perf/audit_rbxl.luau', 'dist/release.rbxl')
    }
} finally {
    Pop-Location
}

$Stopwatch.Stop()
Write-Host "PASS: starter-kit smoke suite green ($($Stopwatch.ElapsedMilliseconds) ms, cached=$((-not $needsFullSync)))." -ForegroundColor Green
exit 0
