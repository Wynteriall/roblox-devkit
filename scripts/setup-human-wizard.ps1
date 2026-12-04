<#
.SYNOPSIS
    Native Windows PowerShell 5.1 guided wizard for human-only roblox-devkit setup steps (Spec Section 3.4).
.DESCRIPTION
    Walks through the manual GUI/credential steps that agents cannot automate:
      Stage 1: Roblox Studio install, built-in Studio MCP launcher (mcp.bat), Rojo Studio plugin, and free Studio plugins
      Stage 2: Creator-scoped Open Cloud API key (ASPHALT_API_KEY) + optional default ROBLOX_CREATOR_ID & ROBLOX_WALLY_SCOPE
      Stage 3: Day-0 Private Experience & Studio MCP Upload Folder approval
      Stage 4: Antigravity global plugin hygiene check (disable mobbin/gemini-api; keep context7/swarm)
      Stage 5: Global Roblox_Studio MCP cutover (removes duplicate global entry if present)
.PARAMETER UploadFolder
    Optional path to display for Studio MCP Upload Folder approval (defaults to <cwd>\assets\exports).
.PARAMETER Stage
    Optional stage number (1-5) to run a single stage directly (e.g. -Stage 3 for a new MVP).
#>
[CmdletBinding()]
param(
    [string]$UploadFolder = '',
    [ValidateRange(0, 5)]
    [int]$Stage = 0
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$RepoRoot = Split-Path -Parent $PSScriptRoot
$GlobalConfigPath = Join-Path $env:USERPROFILE '.gemini\config\config.json'
$GlobalMcpPath = Join-Path $env:USERPROFILE '.gemini\config\mcp_config.json'
$PluginMcpPath = Join-Path $RepoRoot 'plugins\roblox-devkit\mcp_config.json'

if ([string]::IsNullOrWhiteSpace($UploadFolder)) {
    $UploadFolder = Join-Path (Get-Location).Path 'assets\exports'
}

$Skipped = New-Object System.Collections.Generic.List[string]

function Write-StageHeader {
    param([int]$Num, [string]$Title)
    Write-Host "`n============================================================" -ForegroundColor Cyan
    Write-Host "  Stage $Num/5 : $Title" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan
}

function Write-StepLine {
    param([string]$Text)
    Write-Host "  * $Text" -ForegroundColor White
}

function Write-NoteLine {
    param([string]$Text)
    Write-Host "    $Text" -ForegroundColor DarkGray
}

function Write-WarnText {
    param([string]$Text)
    Write-Host "  [WARN] $Text" -ForegroundColor Yellow
}

function Write-DoneText {
    param([string]$Text)
    Write-Host "  [OK] $Text" -ForegroundColor Green
}

function Open-BrowserUrl {
    param([string]$Url)
    Write-Host "  -> Opening $Url" -ForegroundColor Green
    try {
        Start-Process $Url | Out-Null
    } catch {
        Write-WarnText "Could not open browser automatically. Visit manually: $Url"
    }
}

function Wait-Continue {
    param([string]$Prompt = 'Press Enter to continue')
    Read-Host "  $Prompt" | Out-Null
}

function Confirm-YesNo {
    param([string]$Question)
    $reply = Read-Host "  ? $Question [y/N]"
    return ($reply -match '^[Yy]')
}

function Invoke-Stage1 {
    Write-StageHeader 1 "Roblox Studio, Studio MCP, Rojo Plugin & Free Studio Plugins"

    $robloxDir = Join-Path $env:LOCALAPPDATA 'Roblox'
    $studioMcpBat = Join-Path $robloxDir 'mcp.bat'
    $rojoPluginPath = Join-Path $robloxDir 'Plugins\Rojo.rbxm'

    if (Test-Path -LiteralPath $robloxDir) {
        Write-DoneText "Roblox Studio directory detected at $robloxDir"
    } else {
        Write-WarnText "Roblox Studio does not appear to be installed yet ($robloxDir not found)."
        if (Confirm-YesNo "Open Roblox Studio download page in browser?") {
            Open-BrowserUrl "https://create.roblox.com/docs/studio/setup"
        }
        Write-StepLine "Install Roblox Studio and sign in before continuing."
    }

    if (Test-Path -LiteralPath $rojoPluginPath) {
        Write-DoneText "Rojo Studio plugin detected at $rojoPluginPath"
    } else {
        Write-WarnText "Rojo Studio plugin not detected at $rojoPluginPath."
        $rokitBin = Join-Path $env:USERPROFILE '.rokit\bin'
        if (Test-Path -LiteralPath $rokitBin) {
            $env:PATH = "$rokitBin;$env:PATH"
        }
        $rojoCmd = Get-Command 'rojo' -ErrorAction SilentlyContinue
        if ($rojoCmd -and (Test-Path -LiteralPath $robloxDir)) {
            if (Confirm-YesNo "Run 'rojo plugin install' now?") {
                $prevPref = $ErrorActionPreference
                $ErrorActionPreference = 'Continue'
                try {
                    $out = & rojo plugin install 2>&1
                    $code = $LASTEXITCODE
                } finally {
                    $ErrorActionPreference = $prevPref
                }
                if ($code -eq 0) {
                    Write-DoneText "Installed Rojo Studio plugin."
                } else {
                    Write-WarnText ("rojo plugin install failed: " + (($out | ForEach-Object { $_.ToString() }) -join ' '))
                }
            }
        } else {
            Write-StepLine "After installing Roblox Studio and running setup-workstation.ps1, run: rojo plugin install"
        }
    }

    if (Test-Path -LiteralPath $studioMcpBat) {
        Write-DoneText "Roblox Studio MCP launcher detected at $studioMcpBat"
    } else {
        Write-WarnText "Roblox Studio MCP launcher not found at $studioMcpBat yet."
        Write-StepLine "Open Roblox Studio -> Assistant Settings -> MCP -> enable Studio MCP integration so %LOCALAPPDATA%\Roblox\mcp.bat is created."
        $Skipped.Add("Enable Roblox Studio MCP integration so $studioMcpBat exists")
    }

    Write-StepLine "Core (recommended for UI Stories): UI Labs v1.6.1 (asset 14293316215, MIT, free)."
    if (Confirm-YesNo "Open UI Labs Creator Store page in browser?") {
        Open-BrowserUrl "https://create.roblox.com/store/asset/14293316215"
    }
    Write-StepLine "Optional (ONLY when a game needs Blender rig sync): RBXMonkey Studio Plugin (asset 16708835782, GPL-3.0, free)."
    if (Confirm-YesNo "Open RBXMonkey Creator Store page in browser?") {
        Open-BrowserUrl "https://create.roblox.com/store/asset/16708835782"
    }
    Write-StepLine "In Roblox Studio: Plugins -> Manage Plugins -> confirm Rojo and installed plugins are enabled."
    Write-NoteLine "Do NOT install Roblox/roblox-blender-plugin."
    Wait-Continue "Press Enter once Studio plugin setup is done"
}

function Invoke-Stage2 {
    Write-StageHeader 2 "Roblox Open Cloud API Key (ASPHALT_API_KEY) & Project Defaults"
    $existingKey = [Environment]::GetEnvironmentVariable('ASPHALT_API_KEY', 'User')
    if (-not [string]::IsNullOrWhiteSpace($existingKey)) {
        Write-DoneText "Windows User env var ASPHALT_API_KEY is already set (length $($existingKey.Length))."
    } else {
        Write-WarnText "Windows User env var ASPHALT_API_KEY is not set yet."
    }

    if ([string]::IsNullOrWhiteSpace($existingKey) -or (Confirm-YesNo "Create or replace ASPHALT_API_KEY now?")) {
        if (Confirm-YesNo "Open Roblox Creator Dashboard Credentials page?") {
            Open-BrowserUrl "https://create.roblox.com/dashboard/credentials"
        }
        Write-StepLine "Click 'Create API Key' -> name it 'roblox-devkit-asphalt'."
        Write-StepLine "Under 'Access Permissions' -> Add API System -> 'Assets API' -> check 'asset:read' and 'asset:write'."
        Write-StepLine "Under 'Security' -> Accepted IP Addresses: restrict to YOUR CURRENT IP (avoid 0.0.0.0/0) and set an expiration."
        Write-StepLine "Click 'Save & Generate Key' and copy the key."

        $secKey = Read-Host "  Paste your Open Cloud API key (hidden)" -AsSecureString
        $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secKey)
        try {
            $plainKey = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
        } finally {
            [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
        }

        if ([string]::IsNullOrWhiteSpace($plainKey)) {
            Write-WarnText "Empty key entered; skipping env var update."
            $Skipped.Add("Set Windows User env var ASPHALT_API_KEY")
        } else {
            [Environment]::SetEnvironmentVariable('ASPHALT_API_KEY', $plainKey, 'User')
            $env:ASPHALT_API_KEY = $plainKey
            $existingKey = $plainKey
            Write-DoneText "Saved ASPHALT_API_KEY to Windows User environment variables (not written to .env)."
        }
    }

    # Optional per-device defaults used by scripts/new-mvp.ps1
    $existingCreatorId = [Environment]::GetEnvironmentVariable('ROBLOX_CREATOR_ID', 'User')
    if (-not [string]::IsNullOrWhiteSpace($existingCreatorId)) {
        Write-DoneText "Default ROBLOX_CREATOR_ID is set to $existingCreatorId"
    }
    if ([string]::IsNullOrWhiteSpace($existingCreatorId) -or (Confirm-YesNo "Update default ROBLOX_CREATOR_ID for new projects?")) {
        $creatorInput = Read-Host "  Enter your numeric Roblox User ID (or press Enter to skip)"
        if ($creatorInput -match '^\d+$') {
            [Environment]::SetEnvironmentVariable('ROBLOX_CREATOR_ID', $creatorInput, 'User')
            $env:ROBLOX_CREATOR_ID = $creatorInput
            $existingCreatorId = $creatorInput
            Write-DoneText "Saved ROBLOX_CREATOR_ID=$creatorInput to Windows User environment variables."
        } elseif (-not [string]::IsNullOrWhiteSpace($creatorInput)) {
            Write-WarnText "Invalid numeric User ID; skipping ROBLOX_CREATOR_ID."
        }
    }

    $existingScope = [Environment]::GetEnvironmentVariable('ROBLOX_WALLY_SCOPE', 'User')
    if (-not [string]::IsNullOrWhiteSpace($existingScope)) {
        Write-DoneText "Default ROBLOX_WALLY_SCOPE is set to '$existingScope'"
    } else {
        $scopeInput = Read-Host "  Optional default Wally package scope (lowercase a-z/0-9/-/_; Enter to auto-derive from Windows username)"
        if ($scopeInput -match '^[a-z0-9_-]+$') {
            [Environment]::SetEnvironmentVariable('ROBLOX_WALLY_SCOPE', $scopeInput, 'User')
            $env:ROBLOX_WALLY_SCOPE = $scopeInput
            Write-DoneText "Saved ROBLOX_WALLY_SCOPE=$scopeInput to Windows User environment variables."
        } elseif (-not [string]::IsNullOrWhiteSpace($scopeInput)) {
            Write-WarnText "Invalid Wally scope '$scopeInput'; skipping."
        }
    }

    if ((-not [string]::IsNullOrWhiteSpace($existingKey)) -and (Confirm-YesNo "Verify live 30-day Roblox Audio upload quota now?")) {
        $userId = $existingCreatorId
        if (-not ($userId -match '^\d+$')) {
            $userId = Read-Host "  Enter your numeric Roblox User ID"
        }
        if ($userId -match '^\d+$') {
            $url = "https://apis.roblox.com/cloud/v2/users/$userId/asset-quotas?resourceType=RateLimitUpload&assetType=Audio"
            try {
                $resp = Invoke-RestMethod -Uri $url -Headers @{ 'x-api-key' = $existingKey } -Method Get
                Write-DoneText ("/asset-quotas OK: " + ($resp | ConvertTo-Json -Compress))
            } catch {
                Write-WarnText ("/asset-quotas check failed: " + $_.Exception.Message)
                Write-NoteLine "Confirm the key has 'asset:read' enabled and allows your current IP."
            }
        } else {
            Write-WarnText "Invalid numeric User ID; skipping quota check."
        }
    }
    Wait-Continue
}

function Invoke-Stage3 {
    Write-StageHeader 3 "Day-0 Private Experience & Studio MCP Upload Folder"
    Write-StepLine "Open Roblox Studio to your game's Private Experience (File -> Publish to Roblox... as Private)."
    Write-StepLine "In Studio, open Assistant Settings -> MCP Permissions."
    Write-StepLine "Enable Open Cloud scopes: 'asset:read', 'asset:write', and 'asset-permissions:write'."
    Write-StepLine "Under 'Upload Folders', approve this exact export directory:"
    Write-Host "    $UploadFolder" -ForegroundColor Yellow
    Write-NoteLine "Tip: pass -UploadFolder '<mvp>\assets\exports' when onboarding a new 1-Week MVP."
    Wait-Continue "Press Enter once Private Experience & Upload Folder are ready"
}

function Invoke-Stage4 {
    Write-StageHeader 4 "Antigravity Global Plugin Hygiene"
    if (Test-Path -LiteralPath $GlobalConfigPath) {
        try {
            $cfg = Get-Content -LiteralPath $GlobalConfigPath -Raw | ConvertFrom-Json
            $pluginsProp = if ($cfg) { $cfg.PSObject.Properties['plugins'] } else { $null }
            $pluginsObj = if ($pluginsProp) { $pluginsProp.Value } else { $null }
            foreach ($p in @('mobbin', 'gemini-api', 'context7', 'swarm')) {
                $prop = if ($pluginsObj) { $pluginsObj.PSObject.Properties[$p] } else { $null }
                if ($null -eq $prop) {
                    Write-NoteLine ("  {0}: not present" -f $p)
                } else {
                    $enProp = $prop.Value.PSObject.Properties['enabled']
                    $state = if ($null -eq $enProp) { 'enabled (default)' } elseif ($enProp.Value) { 'enabled' } else { 'disabled' }
                    Write-NoteLine ("  {0}: {1}" -f $p, $state)
                }
            }
        } catch {
            Write-WarnText "Could not parse ${GlobalConfigPath}: $($_.Exception.Message)"
        }
    } else {
        Write-NoteLine "Antigravity global config not found yet at $GlobalConfigPath (will be created on first launch)."
    }
    Write-StepLine "Confirm 'mobbin' and 'gemini-api' are DISABLED, and 'context7' + 'swarm' are ENABLED in Antigravity Plugins Manager."
    Wait-Continue
}

function Invoke-Stage5 {
    Write-StageHeader 5 "Global Roblox_Studio MCP Cutover (~/.gemini/config/mcp_config.json)"
    if (-not (Test-Path -LiteralPath $PluginMcpPath)) {
        Write-WarnText "plugins\roblox-devkit\mcp_config.json does NOT exist yet ($PluginMcpPath)."
        $Skipped.Add("Remove global Roblox_Studio from $GlobalMcpPath")
        return
    }

    if (-not (Test-Path -LiteralPath $GlobalMcpPath)) {
        Write-DoneText "No global $GlobalMcpPath found (clean fresh device -- plugin owns Studio MCP)."
        return
    }

    $raw = Get-Content -LiteralPath $GlobalMcpPath -Raw
    $json = $raw | ConvertFrom-Json
    $mcpServersProp = if ($json) { $json.PSObject.Properties['mcpServers'] } else { $null }
    $hasGlobalStudio = $mcpServersProp -and $mcpServersProp.Value -and $mcpServersProp.Value.PSObject.Properties['Roblox_Studio']

    if (-not $hasGlobalStudio) {
        Write-DoneText "Global Roblox_Studio is already absent from $GlobalMcpPath (no duplicate MCP server)."
        return
    }

    Write-StepLine "plugins\roblox-devkit\mcp_config.json detected. Removing global 'Roblox_Studio' prevents duplicate MCP servers."
    if (Confirm-YesNo "Remove 'Roblox_Studio' from $GlobalMcpPath now?") {
        Copy-Item -LiteralPath $GlobalMcpPath -Destination "$GlobalMcpPath.bak" -Force
        $json.mcpServers.PSObject.Properties.Remove('Roblox_Studio')
        $updated = ($json | ConvertTo-Json -Depth 10) + "`n"
        [System.IO.File]::WriteAllText($GlobalMcpPath, $updated, $Utf8NoBom)
        Write-DoneText "Removed global Roblox_Studio from $GlobalMcpPath (backup at $GlobalMcpPath.bak)."
    } else {
        $Skipped.Add("Remove global Roblox_Studio from $GlobalMcpPath")
    }
}

Write-Host "`nRoblox Devkit - Human-Only Setup Wizard (PowerShell 5.1)" -ForegroundColor Cyan

if ($Stage -gt 0) {
    switch ($Stage) {
        1 { Invoke-Stage1 }
        2 { Invoke-Stage2 }
        3 { Invoke-Stage3 }
        4 { Invoke-Stage4 }
        5 { Invoke-Stage5 }
    }
} else {
    Invoke-Stage1
    Invoke-Stage2
    Invoke-Stage3
    Invoke-Stage4
    Invoke-Stage5
}

Write-Host "`n=== Wizard Complete ===" -ForegroundColor Green
if ($Skipped.Count -gt 0) {
    Write-WarnText "Remaining manual items:"
    foreach ($s in $Skipped) {
        Write-NoteLine "- $s"
    }
}
exit 0
