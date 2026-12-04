<#
.SYNOPSIS
    Syncs Roblox global types, Selene stdlib, Wally packages, Rojo sourcemap, and Luau package types.
#>
[CmdletBinding()]
param(
    [switch]$RefreshTypes
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$ToolsDir = Join-Path $ProjectRoot '.tools'
$GlobalTypesPath = Join-Path $ToolsDir 'globalTypes.d.luau'
$GlobalTypesUrl = 'https://luau-lsp.pages.dev/type-definitions/globalTypes.None.d.luau'
$RobloxStdPath = Join-Path $ProjectRoot 'roblox.yml'

$rokitBin = Join-Path $env:USERPROFILE '.rokit\bin'
if (Test-Path -LiteralPath $rokitBin) {
    $env:PATH = "$rokitBin;$env:PATH"
}

foreach ($requiredCli in @('selene', 'wally', 'rojo', 'wally-package-types')) {
    if (-not (Get-Command $requiredCli -ErrorAction SilentlyContinue)) {
        Write-Host "FAIL [prereq]: Required CLI '$requiredCli' not found on PATH. Run setup-workstation.ps1 from roblox-devkit and re-open your terminal." -ForegroundColor Red
        exit 1
    }
}

function Invoke-NativeStep {
    param(
        [string]$Label,
        [string]$Exe,
        [string[]]$Arguments
    )
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $out = & $Exe @Arguments 2>&1
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevPref
    }
    if ($code -ne 0) {
        $detail = ($out | ForEach-Object { $_.ToString() }) -join "`n"
        Write-Host "FAIL [$Label] exit ${code}:`n$detail" -ForegroundColor Red
        exit $code
    }
}

Push-Location $ProjectRoot
try {
    if (-not (Test-Path -LiteralPath $ToolsDir)) {
        New-Item -ItemType Directory -Path $ToolsDir -Force | Out-Null
    }

    if ($RefreshTypes -or -not (Test-Path -LiteralPath $GlobalTypesPath)) {
        $tmpPath = "$GlobalTypesPath.tmp"
        if (Test-Path -LiteralPath $tmpPath) {
            Remove-Item -LiteralPath $tmpPath -Force
        }
        Invoke-WebRequest -Uri $GlobalTypesUrl -OutFile $tmpPath -UseBasicParsing
        Move-Item -LiteralPath $tmpPath -Destination $GlobalTypesPath -Force
    }

    if ($RefreshTypes -or -not (Test-Path -LiteralPath $RobloxStdPath)) {
        Invoke-NativeStep -Label 'selene generate-roblox-std' -Exe 'selene' -Arguments @('generate-roblox-std')
    }

    Invoke-NativeStep -Label 'wally install' -Exe 'wally' -Arguments @('install')
    Invoke-NativeStep -Label 'rojo sourcemap' -Exe 'rojo' -Arguments @('sourcemap', 'default.project.json', '--output', 'sourcemap.json', '--include-non-scripts')

    if (Test-Path -LiteralPath (Join-Path $ProjectRoot 'Packages')) {
        Invoke-NativeStep -Label 'wally-package-types Packages' -Exe 'wally-package-types' -Arguments @('--sourcemap', 'sourcemap.json', 'Packages')
    }
    if (Test-Path -LiteralPath (Join-Path $ProjectRoot 'ServerPackages')) {
        Invoke-NativeStep -Label 'wally-package-types ServerPackages' -Exe 'wally-package-types' -Arguments @('--sourcemap', 'sourcemap.json', 'ServerPackages')
    }

    Invoke-NativeStep -Label 'rojo sourcemap (post-types)' -Exe 'rojo' -Arguments @('sourcemap', 'default.project.json', '--output', 'sourcemap.json', '--include-non-scripts')

    Write-Host "PASS: sync-packages complete." -ForegroundColor Green
} finally {
    Pop-Location
}
exit 0
