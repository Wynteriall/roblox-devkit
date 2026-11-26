<#
.SYNOPSIS
    Idempotent Windows 11 ($0) workstation toolchain installer and PATH auditor for roblox-devkit.
.DESCRIPTION
    1. Audits and unshadows ~/.local/bin/{rojo,lune}.exe so ~/.rokit/bin takes precedence.
    2. Installs/verifies pinned Rokit tools globally (testing 1Axen/blink@0.18.9 with automatic fallback to red-blox/zap@0.6.29 only if broken).
    3. Installs Blender LTS (4.5 via winget) and installs/enables rokoko-studio-live-blender, RBXMonkey (Cautioned/Blender-Animations-Plugin), and blender-mcp addon (never Roblox/roblox-blender-plugin).
    4. Installs portable Material Maker and rfxgen into %LOCALAPPDATA%\roblox-devkit-tools and adds them to User PATH.
    5. Verifies node, uv, uvx, ffmpeg, git, and python on PATH.
#>
[CmdletBinding()]
param(
    [switch]$SkipBlenderInstall
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$ToolsRoot = Join-Path $env:LOCALAPPDATA 'roblox-devkit-tools'
$DownloadsDir = Join-Path $ToolsRoot 'downloads'
$UserHome = $env:USERPROFILE
$LocalBin = Join-Path $UserHome '.local\bin'
$RokitBin = Join-Path $UserHome '.rokit\bin'
$BackupDir = Join-Path $UserHome '.local\shadowed-backup'

$MaterialMakerVersion = '1.8'
$MaterialMakerUrl = "https://github.com/RodZill4/material-maker/releases/download/$MaterialMakerVersion/material_maker_1_8_windows.zip"
$RfxgenVersion = '5.0'
$RfxgenUrl = "https://github.com/raysan5/rfxgen/releases/download/$RfxgenVersion/rfxgen_v5.0_win_x64.zip"

$RokokoVersion = 'v1-4-4'
$RokokoUrl = "https://github.com/Rokoko/rokoko-studio-live-blender/archive/refs/tags/$RokokoVersion.zip"
$RbxMonkeyVersion = '3.1.3'
$RbxMonkeyUrl = "https://github.com/Cautioned/Blender-Animations-Plugin/releases/download/$RbxMonkeyVersion/rbx_anims_v3.1.3.zip"
$BlenderMcpAddonUrl = "https://raw.githubusercontent.com/ahujasid/blender-mcp/main/addon.py"

$Summary = New-Object System.Collections.Generic.List[string]

function Write-Section {
    param([string]$Title)
    Write-Host "`n=== $Title ===" -ForegroundColor Cyan
}

function Write-Ok {
    param([string]$Msg)
    Write-Host "  [OK] $Msg" -ForegroundColor Green
    $Summary.Add("[OK] $Msg")
}

function Write-WarnLine {
    param([string]$Msg)
    Write-Host "  [WARN] $Msg" -ForegroundColor Yellow
    $Summary.Add("[WARN] $Msg")
}

function Ensure-Directory {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -ItemType Directory -Path $Path -Force | Out-Null
    }
}

function Normalize-PathEntry {
    param([string]$Entry)
    return $Entry.Trim().TrimEnd('\')
}

function Update-UserPath {
    param(
        [string[]]$EnsurePresent = @(),
        [string]$MustPrecedeEntry = '',
        [string]$BeforeEntry = ''
    )

    $rawUserPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ($null -eq $rawUserPath) { $rawUserPath = '' }

    $entries = New-Object System.Collections.Generic.List[string]
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)

    foreach ($part in ($rawUserPath -split ';')) {
        $trimmed = $part.Trim()
        if ([string]::IsNullOrWhiteSpace($trimmed)) { continue }
        $norm = Normalize-PathEntry $trimmed
        if ($seen.Add($norm)) {
            $entries.Add($trimmed)
        }
    }

    foreach ($add in $EnsurePresent) {
        if ([string]::IsNullOrWhiteSpace($add)) { continue }
        $norm = Normalize-PathEntry $add
        if ($seen.Add($norm)) {
            $entries.Add($add)
        }
    }

    if (-not [string]::IsNullOrWhiteSpace($MustPrecedeEntry) -and -not [string]::IsNullOrWhiteSpace($BeforeEntry)) {
        $normA = Normalize-PathEntry $MustPrecedeEntry
        $normB = Normalize-PathEntry $BeforeEntry
        $idxA = -1
        $idxB = -1
        for ($i = 0; $i -lt $entries.Count; $i++) {
            $n = Normalize-PathEntry $entries[$i]
            if ($n.Equals($normA, [System.StringComparison]::OrdinalIgnoreCase)) { $idxA = $i }
            if ($n.Equals($normB, [System.StringComparison]::OrdinalIgnoreCase)) { $idxB = $i }
        }
        if ($idxA -ge 0 -and $idxB -ge 0 -and $idxA -gt $idxB) {
            $valA = $entries[$idxA]
            $entries.RemoveAt($idxA)
            $entries.Insert($idxB, $valA)
        }
    }

    $newUserPath = ($entries -join ';')
    if ($newUserPath -ne $rawUserPath) {
        [Environment]::SetEnvironmentVariable('Path', $newUserPath, 'User')
    }

    # Refresh current session PATH (User first, then Machine, preserving uniqueness)
    $machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $env:Path = "$newUserPath;$machinePath"
}

function Download-IfMissing {
    param(
        [string]$Url,
        [string]$DestPath
    )
    Ensure-Directory (Split-Path -Parent $DestPath)
    if (Test-Path -LiteralPath $DestPath) {
        return
    }
    Write-Host "  Downloading $Url ..." -ForegroundColor DarkGray
    Invoke-WebRequest -Uri $Url -OutFile $DestPath -UseBasicParsing -Headers @{ 'User-Agent' = 'roblox-devkit-setup' }
}

function Find-BlenderExe {
    $cmd = Get-Command 'blender' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd -and (Test-Path -LiteralPath $cmd.Source)) {
        return $cmd.Source
    }
    $candidates = @(
        'C:\Program Files\Blender Foundation\Blender 4.5\blender.exe',
        'C:\Program Files\Blender Foundation\Blender 4.2\blender.exe'
    )
    foreach ($c in $candidates) {
        if (Test-Path -LiteralPath $c) { return $c }
    }
    $pfDir = 'C:\Program Files\Blender Foundation'
    if (Test-Path -LiteralPath $pfDir) {
        $found = Get-ChildItem -Path $pfDir -Filter 'blender.exe' -Recurse -ErrorAction SilentlyContinue |
            Sort-Object FullName -Descending | Select-Object -First 1
        if ($found) { return $found.FullName }
    }
    return $null
}

# ==============================================================================
# 1. Audit and unshadow ~/.local/bin/{rojo,lune}.exe
# ==============================================================================
Write-Section "1. PATH Hygiene & Unshadowing ~/.local/bin"

Ensure-Directory $ToolsRoot
Ensure-Directory $DownloadsDir

foreach ($shadowName in @('rojo.exe', 'lune.exe')) {
    $shadowPath = Join-Path $LocalBin $shadowName
    if (Test-Path -LiteralPath $shadowPath) {
        Ensure-Directory $BackupDir
        $destBackup = Join-Path $BackupDir $shadowName
        Move-Item -LiteralPath $shadowPath -Destination $destBackup -Force
        Write-Ok "Unshadowed $shadowPath (moved to $destBackup)"
    } else {
        Write-Ok "No stale shadow at $shadowPath"
    }
}

Update-UserPath -EnsurePresent @($RokitBin) -MustPrecedeEntry $RokitBin -BeforeEntry $LocalBin
Write-Ok "User PATH ordered with $RokitBin ahead of $LocalBin"

# ==============================================================================
# 2. Pinned Rokit Tools (with Blink Windows 11 test + Zap fallback)
# ==============================================================================
Write-Section "2. Pinned Rokit Toolchain"

$rokitCmd = Get-Command 'rokit' -ErrorAction SilentlyContinue
if (-not $rokitCmd) {
    throw "rokit is not installed or not on PATH ($RokitBin). Install Rokit first: https://github.com/rojo-rbx/rokit"
}

$rokitCoreTools = @(
    @{ Alias = 'rojo';                Spec = 'rojo-rbx/rojo@7.7.1' },
    @{ Alias = 'lune';                Spec = 'lune-org/lune@0.11.1' },
    @{ Alias = 'selene';              Spec = 'Kampfkarren/selene@0.32.0' },
    @{ Alias = 'stylua';              Spec = 'JohnnyMorganz/StyLua@2.6.0' },
    @{ Alias = 'luau-lsp';            Spec = 'JohnnyMorganz/luau-lsp@1.70.1' },
    @{ Alias = 'wally';               Spec = 'UpliftGames/wally@0.3.2' },
    @{ Alias = 'wally-package-types'; Spec = 'JohnnyMorganz/wally-package-types@1.7.0' },
    @{ Alias = 'darklua';             Spec = 'seaofvoices/darklua@0.19.0' },
    @{ Alias = 'asphalt';             Spec = 'jackTabsCode/asphalt@2.0.2' }
)

$globalRokitToml = Join-Path $UserHome '.rokit\rokit.toml'

function Ensure-RokitGlobalTool {
    param(
        [string]$Alias,
        [string]$Spec
    )
    $existingContent = ''
    if (Test-Path -LiteralPath $globalRokitToml) {
        $existingContent = Get-Content -LiteralPath $globalRokitToml -Raw
    }
    $pattern = "(?m)^\s*" + [regex]::Escape($Alias) + "\s*=\s*`"" + [regex]::Escape($Spec) + "`""
    $shimPath = Join-Path $RokitBin ($Alias + '.exe')

    if (($existingContent -match $pattern) -and (Test-Path -LiteralPath $shimPath)) {
        Write-Ok "Rokit global $Alias ($Spec) already installed"
        return $true
    }

    Write-Host "  Installing Rokit global $Spec ..." -ForegroundColor DarkGray
    $out = & rokit add --global --force $Spec $Alias 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-WarnLine "Rokit add failed for ${Spec}: $($out -join ' ')"
        return $false
    }
    Write-Ok "Installed Rokit global $Alias ($Spec)"
    return $true
}

foreach ($tool in $rokitCoreTools) {
    $ok = Ensure-RokitGlobalTool -Alias $tool.Alias -Spec $tool.Spec
    if (-not $ok) {
        throw "Failed to install required Rokit tool $($tool.Spec)"
    }
}

# Blink primary test on Windows 11; fallback to Zap ONLY if Blink fails to install or run
$blinkOk = Ensure-RokitGlobalTool -Alias 'blink' -Spec '1Axen/blink@0.18.9'
if ($blinkOk) {
    $blinkVer = & (Join-Path $RokitBin 'blink.exe') --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Ok "Blink Windows 11 smoke check passed: $($blinkVer -join ' ')"
    } else {
        Write-WarnLine "Blink installed but failed --version (exit $LASTEXITCODE): $($blinkVer -join ' ')"
        $blinkOk = $false
    }
}
if (-not $blinkOk) {
    Write-WarnLine "Falling back to red-blox/zap@0.6.29"
    $zapOk = Ensure-RokitGlobalTool -Alias 'zap' -Spec 'red-blox/zap@0.6.29'
    if (-not $zapOk) {
        throw "Both 1Axen/blink@0.18.9 and fallback red-blox/zap@0.6.29 failed to install."
    }
    $zapVer = & (Join-Path $RokitBin 'zap.exe') --version 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "Fallback zap failed --version: $($zapVer -join ' ')"
    }
    Write-Ok "Fallback Zap verified: $($zapVer -join ' ')"
}

# Confirm rojo and lune resolve to ~/.rokit/bin
foreach ($binName in @('rojo', 'lune', 'selene', 'stylua', 'luau-lsp', 'wally', 'wally-package-types', 'darklua', 'asphalt')) {
    $resolved = (Get-Command $binName -ErrorAction Stop).Source
    if (-not $resolved.StartsWith($RokitBin, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "PATH shadow detected: $binName resolved to $resolved instead of $RokitBin"
    }
}
Write-Ok "Verified all Rokit shims resolve cleanly to $RokitBin"

# ==============================================================================
# 3. Blender LTS + Rokoko + RBXMonkey + blender-mcp Addons
# ==============================================================================
Write-Section "3. Blender LTS & Addons (No Roblox/roblox-blender-plugin)"

$blenderExe = Find-BlenderExe
if (-not $blenderExe -and -not $SkipBlenderInstall) {
    Write-Host "  Installing Blender LTS 4.5 via winget ..." -ForegroundColor DarkGray
    & winget install --id BlenderFoundation.Blender.LTS.4.5 --exact --silent --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) {
        throw "winget failed to install BlenderFoundation.Blender.LTS.4.5 (exit $LASTEXITCODE)"
    }
    $blenderExe = Find-BlenderExe
}

if (-not $blenderExe) {
    throw "Blender LTS executable not found after install."
}

$blenderDir = Split-Path -Parent $blenderExe
Update-UserPath -EnsurePresent @($blenderDir)
$blenderVerLine = (& $blenderExe --version 2>&1 | Select-Object -First 1)
Write-Ok "Blender ready: $blenderVerLine ($blenderExe)"

# Download addons (NEVER Roblox/roblox-blender-plugin)
$rokokoRawZip = Join-Path $DownloadsDir "rokoko-studio-live-blender-$RokokoVersion.zip"
$rokokoCleanZip = Join-Path $DownloadsDir "rokoko_studio_live_blender_$RokokoVersion.zip"
$rbxMonkeyZip = Join-Path $DownloadsDir "rbx_anims_v$RbxMonkeyVersion.zip"
$blenderMcpPy = Join-Path $DownloadsDir "blender_mcp_addon.py"

Download-IfMissing -Url $RokokoUrl -DestPath $rokokoRawZip
Download-IfMissing -Url $RbxMonkeyUrl -DestPath $rbxMonkeyZip
Download-IfMissing -Url $BlenderMcpAddonUrl -DestPath $blenderMcpPy

# Repack Rokoko source archive so top-level module folder is valid Python identifier (no hyphens)
if (-not (Test-Path -LiteralPath $rokokoCleanZip)) {
    $tmpStage = Join-Path $DownloadsDir 'rokoko_stage'
    if (Test-Path -LiteralPath $tmpStage) { Remove-Item -LiteralPath $tmpStage -Recurse -Force }
    Expand-Archive -LiteralPath $rokokoRawZip -DestinationPath $tmpStage -Force
    $innerDir = Get-ChildItem -LiteralPath $tmpStage -Directory | Select-Object -First 1
    if (-not $innerDir) { throw "Unexpected Rokoko archive layout in $rokokoRawZip" }
    $renamedDir = Join-Path $tmpStage 'rokoko_studio_live_blender'
    Rename-Item -LiteralPath $innerDir.FullName -NewName 'rokoko_studio_live_blender'
    Compress-Archive -Path $renamedDir -DestinationPath $rokokoCleanZip -Force
    Remove-Item -LiteralPath $tmpStage -Recurse -Force
}

$addonInstallerPy = Join-Path $ToolsRoot 'install_blender_addons.py'
$pythonScript = @'
import bpy
import os
import sys
import zipfile
import addon_utils

argv = sys.argv
if "--" not in argv:
    raise SystemExit("Missing -- args")
args = argv[argv.index("--") + 1:]
rokoko_zip, rbxmonkey_zip, blendermcp_py = args[0], args[1], args[2]

def is_enabled(substr):
    for mod in addon_utils.modules():
        name = mod.__name__
        if substr.lower() in name.lower():
            loaded_default, loaded_state = addon_utils.check(name)
            if loaded_default or loaded_state:
                return name
    return None

def install_legacy_or_extension(filepath, match_hint):
    existing = is_enabled(match_hint)
    if existing:
        print(f"ALREADY_ENABLED:{match_hint}:{existing}")
        return

    is_ext = False
    if filepath.lower().endswith(".zip"):
        with zipfile.ZipFile(filepath, "r") as zf:
            for member in zf.namelist():
                if member.endswith("blender_manifest.toml"):
                    is_ext = True
                    break

    if is_ext and hasattr(bpy.ops, "extensions") and hasattr(bpy.ops.extensions, "package_install_files"):
        bpy.ops.extensions.package_install_files(
            repo="user_default",
            filepath=filepath,
            enable_on_install=True,
            overwrite=True,
        )
        print(f"INSTALLED_EXT:{match_hint}:{filepath}")
    else:
        before = {m.__name__ for m in addon_utils.modules()}
        bpy.ops.preferences.addon_install(overwrite=True, filepath=filepath)
        addon_utils.modules_refresh()
        after = {m.__name__ for m in addon_utils.modules()}
        new_mods = list(after - before)
        target = None
        for m in new_mods:
            if match_hint.lower() in m.lower():
                target = m
                break
        if not target and new_mods:
            target = new_mods[0]
        if not target:
            for m in after:
                if match_hint.lower() in m.lower():
                    target = m
                    break
        if not target:
            raise RuntimeError(f"Could not locate installed module for {match_hint} from {filepath}")
        bpy.ops.preferences.addon_enable(module=target)
        print(f"INSTALLED_ADDON:{match_hint}:{target}")

install_legacy_or_extension(rokoko_zip, "rokoko")
install_legacy_or_extension(rbxmonkey_zip, "roblox_animations")
install_legacy_or_extension(blendermcp_py, "blender_mcp")

# Assert Roblox/roblox-blender-plugin is NOT enabled
forbidden = is_enabled("roblox_blender_plugin") or is_enabled("rbx_studio_plugin")
if forbidden:
    raise RuntimeError(f"Forbidden addon enabled: {forbidden}")

bpy.ops.wm.save_userpref()
print("ALL_ADDONS_SAVED")
'@
Set-Content -LiteralPath $addonInstallerPy -Value $pythonScript -Encoding UTF8

$blenderAddonOut = & $blenderExe --background --python-exit-code 1 --python $addonInstallerPy -- $rokokoCleanZip $rbxMonkeyZip $blenderMcpPy 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host ($blenderAddonOut -join "`n") -ForegroundColor Red
    throw "Blender addon installation failed (exit $LASTEXITCODE)"
}
foreach ($line in $blenderAddonOut) {
    if ($line -match '^(ALREADY_ENABLED|INSTALLED_EXT|INSTALLED_ADDON|ALL_ADDONS_SAVED)') {
        Write-Ok "Blender addon: $line"
    }
}

# ==============================================================================
# 4. Material Maker (Portable)
# ==============================================================================
Write-Section "4. Material Maker ($MaterialMakerVersion)"

$mmDir = Join-Path $ToolsRoot 'material-maker'
$mmZip = Join-Path $DownloadsDir "material_maker_$MaterialMakerVersion.zip"
$mmExe = $null
if (Test-Path -LiteralPath $mmDir) {
    $mmExe = Get-ChildItem -Path $mmDir -Filter 'material_maker.exe' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
}
if (-not $mmExe) {
    Download-IfMissing -Url $MaterialMakerUrl -DestPath $mmZip
    Ensure-Directory $mmDir
    Expand-Archive -LiteralPath $mmZip -DestinationPath $mmDir -Force
    $mmExe = Get-ChildItem -Path $mmDir -Filter 'material_maker.exe' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
}
if (-not $mmExe) {
    throw "material_maker.exe not found inside $mmDir"
}
Update-UserPath -EnsurePresent @($mmExe.DirectoryName)
Write-Ok "Material Maker ready: $($mmExe.FullName)"

# ==============================================================================
# 5. rfxgen CLI (Portable)
# ==============================================================================
Write-Section "5. rfxgen ($RfxgenVersion)"

$rfxDir = Join-Path $ToolsRoot 'rfxgen'
$rfxZip = Join-Path $DownloadsDir "rfxgen_$RfxgenVersion.zip"
$rfxExe = $null
if (Test-Path -LiteralPath $rfxDir) {
    $rfxExe = Get-ChildItem -Path $rfxDir -Filter 'rfxgen.exe' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
}
if (-not $rfxExe) {
    Download-IfMissing -Url $RfxgenUrl -DestPath $rfxZip
    Ensure-Directory $rfxDir
    Expand-Archive -LiteralPath $rfxZip -DestinationPath $rfxDir -Force
    $rfxExe = Get-ChildItem -Path $rfxDir -Filter 'rfxgen.exe' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
}
if (-not $rfxExe) {
    throw "rfxgen.exe not found inside $rfxDir"
}
Update-UserPath -EnsurePresent @($rfxExe.DirectoryName)
Write-Ok "rfxgen ready: $($rfxExe.FullName)"

# ==============================================================================
# 6. Verify Core Prerequisites on PATH (node, uv, uvx, ffmpeg, git, python)
# ==============================================================================
Write-Section "6. Verify Core Tools on PATH"

$requiredCmds = @('node', 'uv', 'uvx', 'ffmpeg', 'git', 'python', 'blender', 'material_maker', 'rfxgen')
foreach ($cmdName in $requiredCmds) {
    $found = Get-Command $cmdName -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $found) {
        throw "Required tool '$cmdName' is missing from PATH."
    }
    Write-Ok "$cmdName => $($found.Source)"
}

Write-Section "Setup Complete"
Write-Host "All workstation toolchain checks passed. Re-open terminals to pick up updated User PATH." -ForegroundColor Green
exit 0
