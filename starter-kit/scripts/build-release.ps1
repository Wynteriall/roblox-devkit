<#
.SYNOPSIS
    Processes src/ with Darklua (__STUDIO_DEV__ = false) into dist/ and builds dist/release.rbxl.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$DistDir = Join-Path $ProjectRoot 'dist'
$OutRbxl = Join-Path $DistDir 'release.rbxl'

$rokitBin = Join-Path $env:USERPROFILE '.rokit\bin'
if (Test-Path -LiteralPath $rokitBin) {
    $env:PATH = "$rokitBin;$env:PATH"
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
    if (Test-Path -LiteralPath $DistDir) {
        Remove-Item -LiteralPath $DistDir -Recurse -Force
    }
    New-Item -ItemType Directory -Path $DistDir -Force | Out-Null

    Invoke-NativeStep -Label 'darklua' -Exe 'darklua' -Arguments @('process', '--config', 'darklua.release.json', 'src', 'dist')

    # Verify dev-only Studio markers were completely stripped from dist/
    $devMarkers = @('__StudioServerBridge', '__StudioClientBridge', 'DevkitPerfHudGui', '__DevkitUiStoryPreview')
    $distFiles = Get-ChildItem -LiteralPath $DistDir -Recurse -File -Filter '*.luau'
    foreach ($df in $distFiles) {
        $txt = [System.IO.File]::ReadAllText($df.FullName)
        foreach ($marker in $devMarkers) {
            if ($txt.Contains($marker)) {
                $rel = $df.FullName.Substring($ProjectRoot.Length + 1)
                Write-Host "FAIL [strip-check]: dev marker '$marker' remained in $rel" -ForegroundColor Red
                exit 1
            }
        }
    }

    Invoke-NativeStep -Label 'rojo build' -Exe 'rojo' -Arguments @('build', 'build.project.json', '--output', $OutRbxl)

    $sizeKb = [math]::Round((Get-Item -LiteralPath $OutRbxl).Length / 1KB, 1)
    Write-Host "PASS: release build ready at dist/release.rbxl ($sizeKb KB, dev harnesses stripped)." -ForegroundColor Green
} finally {
    Pop-Location
}
exit 0
