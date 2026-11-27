<#
.SYNOPSIS
    Idempotent Windows 11 ($0) workstation toolchain installer and PATH auditor for roblox-devkit.
.DESCRIPTION
    Enforces the Lean Kit Rule: by default installs/verifies ONLY the Core Toolchain:
      1. Audits and unshadows ~/.local/bin/{rojo,lune}.exe so ~/.rokit/bin takes precedence.
      2. Installs/verifies all 10 pinned Rokit tools globally (including locked Blink 0.18.9).
      3. Installs Blender LTS 4.5 (via winget) and installs/enables the pinned ahujasid/blender-mcp addon
         (never Roblox/roblox-blender-plugin).
      4. Verifies core prerequisites on PATH (node, uv, uvx, ffmpeg, git, python, blender).

    Optional pillar kits are installed ONLY when explicitly requested:
      -WithPbrTools    Install portable Material Maker 1.8 (SHA-256 verified)
      -WithAudioTools  Install portable rfxgen 5.0 CLI (SHA-256 verified)
      -WithAnimAddons  Install Blender addons Rokoko v1-4-4 + RBXMonkey 3.1.3 (SHA-256 verified)
      -All             Install Core + all optional pillar kits
#>
[CmdletBinding()]
param(
    [switch]$SkipBlenderInstall,
    [switch]$WithPbrTools,
    [switch]$WithAudioTools,
    [switch]$WithAnimAddons,
    [switch]$All
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

if ($All) {
    $WithPbrTools = $true
    $WithAudioTools = $true
    $WithAnimAddons = $true
}

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$ToolsRoot = Join-Path $env:LOCALAPPDATA 'roblox-devkit-tools'
$DownloadsDir = Join-Path $ToolsRoot 'downloads'
$UserHome = $env:USERPROFILE
$LocalBin = Join-Path $UserHome '.local\bin'
$RokitBin = Join-Path $UserHome '.rokit\bin'
$BackupDir = Join-Path $UserHome '.local\shadowed-backup'

# Pinned release URLs and verified SHA-256 checksums
$BlenderMcpCommit = '7f31a4623cafac7441ba9b97e67a8787b9069ee2'
$BlenderMcpAddonUrl = "https://raw.githubusercontent.com/ahujasid/blender-mcp/$BlenderMcpCommit/addon.py"
$BlenderMcpAddonSha256 = '8F94E20BCE81CA83A0B422D931CC4271CC0740F60EEAC6BC812ED2B85CE9DDA4'

$MaterialMakerVersion = '1.8'
$MaterialMakerUrl = "https://github.com/RodZill4/material-maker/releases/download/$MaterialMakerVersion/material_maker_1_8_windows.zip"
$MaterialMakerSha256 = '4DC604A09B8F2143F429AABA42E0829A83137C4E8B0D91B79D610C542C5EE9FF'

$RfxgenVersion = '5.0'
$RfxgenUrl = "https://github.com/raysan5/rfxgen/releases/download/$RfxgenVersion/rfxgen_v5.0_win_x64.zip"
$RfxgenSha256 = 'E634162B460FC7B6F893505842CCE316812AF2E9F8E7F570814A4A6E9B5CD28F'

$RokokoVersion = 'v1-4-4'
$RokokoUrl = "https://github.com/Rokoko/rokoko-studio-live-blender/archive/refs/tags/$RokokoVersion.zip"
$RokokoSha256 = '70D7631E2116F773BD7539501C335462116D256A912CF619DFCBCB348E34948A'

$RbxMonkeyVersion = '3.1.3'
$RbxMonkeyUrl = "https://github.com/Cautioned/Blender-Animations-Plugin/releases/download/$RbxMonkeyVersion/rbx_anims_v3.1.3.zip"
$RbxMonkeySha256 = '83B4D29659963A2D552CB3069B27436C4C6409CE154E1CF484F1FEC1127A9F2F'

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

function Write-Skip {
    param([string]$Msg)
    Write-Host "  [SKIP] $Msg" -ForegroundColor DarkGray
    $Summary.Add("[SKIP] $Msg")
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

function Invoke-NativeChecked {
    param(
        [string]$Exe,
        [string[]]$Arguments
    )
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $output = & $Exe @Arguments 2>&1
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevPref
    }
    return [pscustomobject]@{
        ExitCode = $code
        Output   = @($output | ForEach-Object { $_.ToString() })
    }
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

    # Refresh current session PATH matching standard Windows order (Machine first, then User)
    $machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    if ([string]::IsNullOrWhiteSpace($machinePath)) {
        $env:Path = $newUserPath
    } else {
        $env:Path = "$machinePath;$newUserPath"
    }
}

function Download-VerifiedFile {
    param(
        [string]$Url,
        [string]$DestPath,
        [string]$ExpectedSha256
    )
    Ensure-Directory (Split-Path -Parent $DestPath)
    if (Test-Path -LiteralPath $DestPath) {
        $existingHash = (Get-FileHash -LiteralPath $DestPath -Algorithm SHA256).Hash
        if ($existingHash.Equals($ExpectedSha256, [System.StringComparison]::OrdinalIgnoreCase)) {
            return
        }
        Write-WarnLine "Cached file hash mismatch for $DestPath (got $existingHash); re-downloading..."
        Remove-Item -LiteralPath $DestPath -Force
    }

    $tmpPath = "$DestPath.tmp"
    if (Test-Path -LiteralPath $tmpPath) {
        Remove-Item -LiteralPath $tmpPath -Force
    }

    Write-Host "  Downloading $Url ..." -ForegroundColor DarkGray
    try {
        Invoke-WebRequest -Uri $Url -OutFile $tmpPath -UseBasicParsing -Headers @{ 'User-Agent' = 'roblox-devkit-setup' }
        $actualHash = (Get-FileHash -LiteralPath $tmpPath -Algorithm SHA256).Hash
        if (-not $actualHash.Equals($ExpectedSha256, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "SHA-256 mismatch for $Url. Expected: $ExpectedSha256, Actual: $actualHash"
        }
        Move-Item -LiteralPath $tmpPath -Destination $DestPath -Force
    } finally {
        if (Test-Path -LiteralPath $tmpPath) {
            Remove-Item -LiteralPath $tmpPath -Force -ErrorAction SilentlyContinue
        }
    }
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
Write-Ok "User PATH ordered with $RokitBin ahead of $LocalBin (session PATH: Machine -> User)"

# ==============================================================================
# 2. Pinned Rokit Tools (Core -- all 10 tools including locked Blink 0.18.9)
# ==============================================================================
Write-Section "2. Pinned Rokit Toolchain (Core)"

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
    @{ Alias = 'blink';               Spec = '1Axen/blink@0.18.9' },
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
    $res = Invoke-NativeChecked -Exe 'rokit' -Arguments @('add', '--global', '--force', $Spec, $Alias)
    if ($res.ExitCode -ne 0) {
        Write-WarnLine "Rokit add failed for ${Spec}: $($res.Output -join ' ')"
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

foreach ($tool in $rokitCoreTools) {
    $binName = $tool.Alias
    $resolved = (Get-Command $binName -ErrorAction Stop).Source
    if (-not $resolved.StartsWith($RokitBin, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "PATH shadow detected: $binName resolved to $resolved instead of $RokitBin"
    }
}
Write-Ok "Verified all 10 Rokit shims resolve cleanly to $RokitBin"

# ==============================================================================
# 3. Blender LTS + Pinned blender-mcp Addon (Core) + Opt-In Anim Addons
# ==============================================================================
Write-Section "3. Blender LTS & Pinned Addons (No Roblox/roblox-blender-plugin)"

$blenderExe = Find-BlenderExe
if (-not $blenderExe -and -not $SkipBlenderInstall) {
    Write-Host "  Installing Blender LTS 4.5 via winget ..." -ForegroundColor DarkGray
    $res = Invoke-NativeChecked -Exe 'winget' -Arguments @('install', '--id', 'BlenderFoundation.Blender.LTS.4.5', '--exact', '--silent', '--accept-package-agreements', '--accept-source-agreements')
    if ($res.ExitCode -ne 0) {
        throw "winget failed to install BlenderFoundation.Blender.LTS.4.5 (exit $($res.ExitCode)): $($res.Output -join ' ')"
    }
    $blenderExe = Find-BlenderExe
}

if (-not $blenderExe) {
    throw "Blender LTS executable not found after install."
}

$blenderDir = Split-Path -Parent $blenderExe
Update-UserPath -EnsurePresent @($blenderDir)
$blenderVerRes = Invoke-NativeChecked -Exe $blenderExe -Arguments @('--version')
$blenderVerLine = ($blenderVerRes.Output | Select-Object -First 1)
Write-Ok "Blender ready: $blenderVerLine ($blenderExe)"

# Core addon: pinned ahujasid/blender-mcp commit matching uvx mcp-for-blender==2.3.3
$blenderMcpPy = Join-Path $DownloadsDir "blender_mcp_addon.py"
Download-VerifiedFile -Url $BlenderMcpAddonUrl -DestPath $blenderMcpPy -ExpectedSha256 $BlenderMcpAddonSha256

$addonSpecs = New-Object System.Collections.Generic.List[string]
$addonSpecs.Add("blender_mcp|$blenderMcpPy")

if ($WithAnimAddons) {
    $rokokoRawZip = Join-Path $DownloadsDir "rokoko-studio-live-blender-$RokokoVersion.zip"
    $rokokoCleanZip = Join-Path $DownloadsDir "rokoko_studio_live_blender_$RokokoVersion.zip"
    $rbxMonkeyZip = Join-Path $DownloadsDir "rbx_anims_v$RbxMonkeyVersion.zip"

    Download-VerifiedFile -Url $RokokoUrl -DestPath $rokokoRawZip -ExpectedSha256 $RokokoSha256
    Download-VerifiedFile -Url $RbxMonkeyUrl -DestPath $rbxMonkeyZip -ExpectedSha256 $RbxMonkeySha256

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
    $addonSpecs.Add("rokoko|$rokokoCleanZip")
    $addonSpecs.Add("roblox_animations|$rbxMonkeyZip")
} else {
    Write-Skip "Optional Blender anim addons (Rokoko, RBXMonkey) not requested -- pass -WithAnimAddons when a game needs Blender rig retargeting"
}

$addonInstallerPy = Join-Path $ToolsRoot 'install_blender_addons.py'
$pythonScript = @'
import bpy
import sys
import zipfile
import addon_utils

argv = sys.argv
if "--" not in argv:
    raise SystemExit("Missing -- args")
specs = argv[argv.index("--") + 1:]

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
        new_mods = sorted(after - before)
        target = None
        for m in new_mods:
            if match_hint.lower() in m.lower():
                target = m
                break
        if not target:
            for m in sorted(after):
                if match_hint.lower() in m.lower():
                    target = m
                    break
        if not target:
            raise RuntimeError(
                f"Could not match installed module for hint '{match_hint}' from {filepath}. "
                f"New modules discovered: {new_mods}"
            )
        bpy.ops.preferences.addon_enable(module=target)
        print(f"INSTALLED_ADDON:{match_hint}:{target}")

for spec in specs:
    hint, path = spec.split("|", 1)
    install_legacy_or_extension(path, hint)

# Assert Roblox/roblox-blender-plugin is NOT enabled
forbidden = is_enabled("roblox_blender_plugin") or is_enabled("rbx_studio_plugin")
if forbidden:
    raise RuntimeError(f"Forbidden addon enabled: {forbidden}")

bpy.ops.wm.save_userpref()
print("ALL_ADDONS_SAVED")
'@
[System.IO.File]::WriteAllText($addonInstallerPy, $pythonScript, $Utf8NoBom)

$blenderArgs = @('--background', '--python-exit-code', '1', '--python', $addonInstallerPy, '--') + $addonSpecs.ToArray()
$blenderAddonRes = Invoke-NativeChecked -Exe $blenderExe -Arguments $blenderArgs
if ($blenderAddonRes.ExitCode -ne 0) {
    Write-Host ($blenderAddonRes.Output -join "`n") -ForegroundColor Red
    throw "Blender addon installation failed (exit $($blenderAddonRes.ExitCode))"
}
foreach ($line in $blenderAddonRes.Output) {
    if ($line -match '^(ALREADY_ENABLED|INSTALLED_EXT|INSTALLED_ADDON|ALL_ADDONS_SAVED)') {
        Write-Ok "Blender addon: $line"
    }
}

# ==============================================================================
# 4. Optional Pillar Kits (Lean Kit Rule -- install only when requested)
# ==============================================================================
Write-Section "4. Optional Pillar Kits (Material Maker / rfxgen)"

if ($WithPbrTools) {
    $mmDir = Join-Path $ToolsRoot 'material-maker'
    $mmZip = Join-Path $DownloadsDir "material_maker_$MaterialMakerVersion.zip"
    $mmExe = $null
    if (Test-Path -LiteralPath $mmDir) {
        $mmExe = Get-ChildItem -Path $mmDir -Filter 'material_maker.exe' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    }
    if (-not $mmExe) {
        Download-VerifiedFile -Url $MaterialMakerUrl -DestPath $mmZip -ExpectedSha256 $MaterialMakerSha256
        Ensure-Directory $mmDir
        Expand-Archive -LiteralPath $mmZip -DestinationPath $mmDir -Force
        $mmExe = Get-ChildItem -Path $mmDir -Filter 'material_maker.exe' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    }
    if (-not $mmExe) {
        throw "material_maker.exe not found inside $mmDir"
    }
    Update-UserPath -EnsurePresent @($mmExe.DirectoryName)
    Write-Ok "Material Maker ready: $($mmExe.FullName)"
} else {
    $existingMm = Get-Command 'material_maker' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($existingMm) {
        Write-Ok "Material Maker already present on PATH: $($existingMm.Source)"
    } else {
        Write-Skip "Material Maker not requested -- pass -WithPbrTools when a game needs procedural .ptex PBR generation"
    }
}

if ($WithAudioTools) {
    $rfxDir = Join-Path $ToolsRoot 'rfxgen'
    $rfxZip = Join-Path $DownloadsDir "rfxgen_$RfxgenVersion.zip"
    $rfxExe = $null
    if (Test-Path -LiteralPath $rfxDir) {
        $rfxExe = Get-ChildItem -Path $rfxDir -Filter 'rfxgen.exe' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    }
    if (-not $rfxExe) {
        Download-VerifiedFile -Url $RfxgenUrl -DestPath $rfxZip -ExpectedSha256 $RfxgenSha256
        Ensure-Directory $rfxDir
        Expand-Archive -LiteralPath $rfxZip -DestinationPath $rfxDir -Force
        $rfxExe = Get-ChildItem -Path $rfxDir -Filter 'rfxgen.exe' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    }
    if (-not $rfxExe) {
        throw "rfxgen.exe not found inside $rfxDir"
    }
    Update-UserPath -EnsurePresent @($rfxExe.DirectoryName)
    Write-Ok "rfxgen ready: $($rfxExe.FullName)"
} else {
    $existingRfx = Get-Command 'rfxgen' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($existingRfx) {
        Write-Ok "rfxgen already present on PATH: $($existingRfx.Source)"
    } else {
        Write-Skip "rfxgen not requested -- pass -WithAudioTools when a game needs synthesized procedural SFX"
    }
}

# ==============================================================================
# 5. Verify Core Prerequisites on PATH
# ==============================================================================
Write-Section "5. Verify Core Tools on PATH"

$requiredCmds = New-Object System.Collections.Generic.List[string]
foreach ($c in @('node', 'uv', 'uvx', 'ffmpeg', 'git', 'python', 'blender')) {
    $requiredCmds.Add($c)
}
if ($WithPbrTools)   { $requiredCmds.Add('material_maker') }
if ($WithAudioTools) { $requiredCmds.Add('rfxgen') }

foreach ($cmdName in $requiredCmds) {
    $found = Get-Command $cmdName -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $found) {
        throw "Required tool '$cmdName' is missing from PATH."
    }
    Write-Ok "$cmdName => $($found.Source)"
}

Write-Section "Setup Complete"
Write-Host "Workstation toolchain checks passed. Re-open terminals to pick up updated User PATH." -ForegroundColor Green
exit 0
