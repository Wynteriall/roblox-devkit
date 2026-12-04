<#
.SYNOPSIS
    Idempotent Windows 11 ($0) fresh-device toolchain installer and PATH auditor for roblox-devkit.
.DESCRIPTION
    Bootstraps a brand-new Windows 11 machine (or audits an existing one) under the Lean Kit Rule:
      0. Installs missing Core system prerequisites via winget (git, node, python, uv/uvx, ffmpeg)
         unless -SkipPrereqInstall is passed, and rejects the Windows 11 Microsoft Store python stub.
      1. Audits/unshadows ~/.local/bin/{rojo,lune}.exe so ~/.rokit/bin takes precedence and enables
         this repo's .githooks/pre-commit guardrail when inside a Git checkout.
      2. Bootstraps pinned Rokit v1.2.0 (SHA-256 verified) if absent, installs all 10 pinned Rokit
         tools globally (including locked Blink 0.18.9), and installs the Rojo Studio plugin when
         Roblox Studio is present.
      3. Installs Blender LTS 4.5 (via winget) and installs/enables the pinned ahujasid/blender-mcp
         addon (never Roblox/roblox-blender-plugin).
      4. Verifies all Core prerequisites on PATH and checks Roblox Studio MCP readiness.

    Optional pillar kits are installed ONLY when explicitly requested:
      -WithPbrTools    Install portable Material Maker 1.8 (SHA-256 verified)
      -WithAudioTools  Install portable rfxgen 5.0 CLI (SHA-256 verified)
      -WithAnimAddons  Install Blender addons Rokoko v1-4-4 + RBXMonkey 3.1.3 (SHA-256 verified)
      -All             Install Core + all optional pillar kits
#>
[CmdletBinding()]
param(
    [switch]$SkipPrereqInstall,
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
$RepoRoot = Split-Path -Parent $PSScriptRoot
$ToolsRoot = Join-Path $env:LOCALAPPDATA 'roblox-devkit-tools'
$DownloadsDir = Join-Path $ToolsRoot 'downloads'
$UserHome = $env:USERPROFILE
$LocalBin = Join-Path $UserHome '.local\bin'
$RokitBin = Join-Path $UserHome '.rokit\bin'
$BackupDir = Join-Path $UserHome '.local\shadowed-backup'

# Pinned release URLs and verified SHA-256 checksums
$RokitVersion = '1.2.0'
$RokitX64Url = "https://github.com/rojo-rbx/rokit/releases/download/v$RokitVersion/rokit-$RokitVersion-windows-x86_64.zip"
$RokitX64Sha256 = 'F9BA1704014FF67D51E8005F605955C7C26D2429A5312A9419DC477FC310E96D'
$RokitArm64Url = "https://github.com/rojo-rbx/rokit/releases/download/v$RokitVersion/rokit-$RokitVersion-windows-aarch64.zip"
$RokitArm64Sha256 = 'AFF0E76E304FDC938CFFA5B7EE1E183A052ACAC541868B4271192F20C734282A'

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

function Refresh-SessionPath {
    $machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ([string]::IsNullOrWhiteSpace($machinePath)) {
        $env:Path = if ($null -eq $userPath) { '' } else { $userPath }
    } elseif ([string]::IsNullOrWhiteSpace($userPath)) {
        $env:Path = $machinePath
    } else {
        $env:Path = "$machinePath;$userPath"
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
    Refresh-SessionPath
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

function Find-RealPython {
    $cmds = @(Get-Command 'python' -All -ErrorAction SilentlyContinue)
    foreach ($cmd in $cmds) {
        $src = $cmd.Source
        if ([string]::IsNullOrWhiteSpace($src)) { continue }
        # Reject the built-in Windows 11 Microsoft Store App Execution Alias stub
        if ($src -match '\\Microsoft\\WindowsApps\\python(\d+(\.\d+)?)?\.exe$') { continue }
        $ver = Invoke-NativeChecked -Exe $src -Arguments @('--version')
        if ($ver.ExitCode -eq 0 -and (($ver.Output -join ' ') -match 'Python\s+\d+\.\d+')) {
            return $src
        }
    }
    return $null
}

function Install-WingetPackage {
    param(
        [string]$PackageId,
        [string]$DisplayName
    )
    $wingetCmd = Get-Command 'winget' -ErrorAction SilentlyContinue
    if (-not $wingetCmd) {
        throw "winget is required to install $DisplayName ($PackageId). Install App Installer from Microsoft Store or install $DisplayName manually."
    }
    Write-Host "  Installing $DisplayName ($PackageId) via winget ..." -ForegroundColor DarkGray
    $res = Invoke-NativeChecked -Exe 'winget' -Arguments @(
        'install',
        '--id', $PackageId,
        '--exact',
        '--silent',
        '--accept-package-agreements',
        '--accept-source-agreements'
    )
    # 0 = installed; -1978335189 (0x8A15002B) = already installed with no available upgrade
    if ($res.ExitCode -ne 0 -and $res.ExitCode -ne -1978335189) {
        throw "winget failed to install $PackageId (exit $($res.ExitCode)): $($res.Output -join ' ')"
    }
    Refresh-SessionPath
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
# 0. Bootstrap Missing Core System Prerequisites (git, node, python, uv, ffmpeg)
# ==============================================================================
Write-Section "0. Core System Prerequisites (git, node, python, uv, ffmpeg)"

Refresh-SessionPath

$prereqSpecs = @(
    @{ Cmd = 'git';    WingetId = 'Git.Git';           Name = 'Git' },
    @{ Cmd = 'node';   WingetId = 'OpenJS.NodeJS.LTS'; Name = 'Node.js LTS' },
    @{ Cmd = 'python'; WingetId = 'Python.Python.3.12'; Name = 'Python 3.12' },
    @{ Cmd = 'uv';     WingetId = 'astral-sh.uv';      Name = 'uv / uvx' },
    @{ Cmd = 'ffmpeg'; WingetId = 'Gyan.FFmpeg';       Name = 'FFmpeg' }
)

foreach ($spec in $prereqSpecs) {
    $resolved = $null
    if ($spec.Cmd -eq 'python') {
        $resolved = Find-RealPython
    } else {
        $found = Get-Command $spec.Cmd -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) { $resolved = $found.Source }
    }

    if ($resolved) {
        Write-Ok "$($spec.Name) already present: $resolved"
        continue
    }

    if ($SkipPrereqInstall) {
        throw "Required prerequisite '$($spec.Cmd)' is missing (re-run without -SkipPrereqInstall or install $($spec.WingetId))."
    }

    Install-WingetPackage -PackageId $spec.WingetId -DisplayName $spec.Name

    # Add common default install paths to User PATH if winget registered them only for future shells
    $extraPaths = @()
    if ($spec.Cmd -eq 'git' -and (Test-Path -LiteralPath 'C:\Program Files\Git\cmd')) {
        $extraPaths += 'C:\Program Files\Git\cmd'
    } elseif ($spec.Cmd -eq 'node' -and (Test-Path -LiteralPath 'C:\Program Files\nodejs')) {
        $extraPaths += 'C:\Program Files\nodejs'
    } elseif ($spec.Cmd -eq 'python') {
        $pyBase = Join-Path $env:LOCALAPPDATA 'Programs\Python'
        if (Test-Path -LiteralPath $pyBase) {
            $pyDirs = @(Get-ChildItem -LiteralPath $pyBase -Directory -Filter 'Python3*' -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
            if ($pyDirs.Count -gt 0) {
                $extraPaths += $pyDirs[0].FullName
                $pyScripts = Join-Path $pyDirs[0].FullName 'Scripts'
                if (Test-Path -LiteralPath $pyScripts) { $extraPaths += $pyScripts }
            }
        }
    } elseif ($spec.Cmd -eq 'uv') {
        $wingetLinks = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links'
        if (Test-Path -LiteralPath $wingetLinks) { $extraPaths += $wingetLinks }
    } elseif ($spec.Cmd -eq 'ffmpeg') {
        $wingetLinks = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links'
        if (Test-Path -LiteralPath $wingetLinks) { $extraPaths += $wingetLinks }
    }
    if ($extraPaths.Count -gt 0) {
        Update-UserPath -EnsurePresent $extraPaths
    }

    if ($spec.Cmd -eq 'python') {
        $resolved = Find-RealPython
    } else {
        $found = Get-Command $spec.Cmd -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) { $resolved = $found.Source }
    }
    if (-not $resolved) {
        throw "Installed $($spec.Name) ($($spec.WingetId)), but '$($spec.Cmd)' is still not discoverable on PATH. Open a new terminal and re-run setup-workstation.ps1."
    }
    Write-Ok "Installed $($spec.Name): $resolved"
}

# ==============================================================================
# 1. Audit and unshadow ~/.local/bin/{rojo,lune}.exe + activate repo git hooks
# ==============================================================================
Write-Section "1. PATH Hygiene, Unshadowing ~/.local/bin & Repo Git Hooks"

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

$gitDirPath = Join-Path $RepoRoot '.git'
$gitHooksDir = Join-Path $RepoRoot '.githooks'
if ((Test-Path -LiteralPath $gitDirPath) -and (Test-Path -LiteralPath $gitHooksDir)) {
    $hookCfg = Invoke-NativeChecked -Exe 'git' -Arguments @('-C', $RepoRoot, 'config', '--local', 'core.hooksPath', '.githooks')
    if ($hookCfg.ExitCode -eq 0) {
        Write-Ok "Configured repo git hooks (core.hooksPath = .githooks)"
    } else {
        Write-WarnLine "Could not configure core.hooksPath: $($hookCfg.Output -join ' ')"
    }
}

# ==============================================================================
# 2. Pinned Rokit Bootstrap & Tools (Core -- all 10 tools + Rojo Studio plugin)
# ==============================================================================
Write-Section "2. Pinned Rokit Toolchain (Core)"

$rokitCmd = Get-Command 'rokit' -ErrorAction SilentlyContinue
if (-not $rokitCmd) {
    $arch = [string]$env:PROCESSOR_ARCHITECTURE
    $isArm64 = $arch.Equals('ARM64', [System.StringComparison]::OrdinalIgnoreCase)
    $rokitUrl = if ($isArm64) { $RokitArm64Url } else { $RokitX64Url }
    $rokitSha = if ($isArm64) { $RokitArm64Sha256 } else { $RokitX64Sha256 }
    $rokitArchLabel = if ($isArm64) { 'aarch64' } else { 'x86_64' }

    $rokitZip = Join-Path $DownloadsDir "rokit-$RokitVersion-windows-$rokitArchLabel.zip"
    Download-VerifiedFile -Url $rokitUrl -DestPath $rokitZip -ExpectedSha256 $rokitSha

    $rokitStage = Join-Path $DownloadsDir "rokit-$RokitVersion-stage"
    if (Test-Path -LiteralPath $rokitStage) {
        Remove-Item -LiteralPath $rokitStage -Recurse -Force
    }
    Expand-Archive -LiteralPath $rokitZip -DestinationPath $rokitStage -Force
    $stagedRokitExe = Get-ChildItem -LiteralPath $rokitStage -Filter 'rokit.exe' -Recurse | Select-Object -First 1
    if (-not $stagedRokitExe) {
        throw "rokit.exe not found inside $rokitZip"
    }

    Write-Host "  Bootstrapping Rokit v$RokitVersion (self-install) ..." -ForegroundColor DarkGray
    $selfRes = Invoke-NativeChecked -Exe $stagedRokitExe.FullName -Arguments @('self-install')
    Remove-Item -LiteralPath $rokitStage -Recurse -Force -ErrorAction SilentlyContinue
    if ($selfRes.ExitCode -ne 0) {
        throw "rokit self-install failed (exit $($selfRes.ExitCode)): $($selfRes.Output -join ' ')"
    }

    Update-UserPath -EnsurePresent @($RokitBin) -MustPrecedeEntry $RokitBin -BeforeEntry $LocalBin
    $rokitCmd = Get-Command 'rokit' -ErrorAction SilentlyContinue
    if (-not $rokitCmd) {
        throw "Rokit installed but 'rokit' was not found on PATH ($RokitBin)."
    }
    Write-Ok "Installed Rokit v$RokitVersion ($($rokitCmd.Source))"
} else {
    Write-Ok "Rokit already installed: $($rokitCmd.Source)"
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

# Install Rojo Studio plugin automatically when Roblox Studio directory exists
$robloxLocalDir = Join-Path $env:LOCALAPPDATA 'Roblox'
if (Test-Path -LiteralPath $robloxLocalDir) {
    $studioPluginsDir = Join-Path $robloxLocalDir 'Plugins'
    Ensure-Directory $studioPluginsDir
    $rojoPlugRes = Invoke-NativeChecked -Exe 'rojo' -Arguments @('plugin', 'install')
    if ($rojoPlugRes.ExitCode -eq 0) {
        Write-Ok "Rojo Studio plugin installed in $studioPluginsDir"
    } else {
        Write-WarnLine "Could not install Rojo Studio plugin automatically: $($rojoPlugRes.Output -join ' ')"
    }
} else {
    Write-WarnLine "Roblox Studio not detected at $robloxLocalDir yet; install Roblox Studio and re-run setup-workstation.ps1 (or run 'rojo plugin install')."
}

# ==============================================================================
# 3. Blender LTS + Pinned blender-mcp Addon (Core) + Opt-In Anim Addons
# ==============================================================================
Write-Section "3. Blender LTS & Pinned Addons (No Roblox/roblox-blender-plugin)"

$blenderExe = Find-BlenderExe
if (-not $blenderExe -and -not $SkipBlenderInstall) {
    Install-WingetPackage -PackageId 'BlenderFoundation.Blender.LTS.4.5' -DisplayName 'Blender LTS 4.5'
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
# 5. Verify Core Prerequisites on PATH & Roblox Studio MCP Readiness
# ==============================================================================
Write-Section "5. Verify Core Tools on PATH & Studio MCP Readiness"

$requiredCmds = New-Object System.Collections.Generic.List[string]
foreach ($c in @('node', 'uv', 'uvx', 'ffmpeg', 'git', 'python', 'blender')) {
    $requiredCmds.Add($c)
}
if ($WithPbrTools)   { $requiredCmds.Add('material_maker') }
if ($WithAudioTools) { $requiredCmds.Add('rfxgen') }

foreach ($cmdName in $requiredCmds) {
    if ($cmdName -eq 'python') {
        $realPy = Find-RealPython
        if (-not $realPy) {
            throw "Required tool 'python' is missing from PATH (only WindowsApps store stub or nothing found)."
        }
        Write-Ok "python => $realPy"
        continue
    }
    $found = Get-Command $cmdName -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $found) {
        throw "Required tool '$cmdName' is missing from PATH."
    }
    Write-Ok "$cmdName => $($found.Source)"
}

$studioMcpBat = Join-Path $env:LOCALAPPDATA 'Roblox\mcp.bat'
if (Test-Path -LiteralPath $studioMcpBat) {
    Write-Ok "Roblox Studio MCP launcher found: $studioMcpBat"
} else {
    Write-WarnLine "Roblox Studio MCP launcher not found at $studioMcpBat yet. Complete Stage 1 of scripts/setup-human-wizard.ps1 after installing Roblox Studio."
}

Write-Section "Setup Complete"
Write-Host "Workstation toolchain checks passed. Re-open terminals to pick up updated User PATH." -ForegroundColor Green
Write-Host "Next step (one-time per device): powershell -ExecutionPolicy Bypass -File scripts/setup-human-wizard.ps1" -ForegroundColor Cyan
exit 0
