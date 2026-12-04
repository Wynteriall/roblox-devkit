<#
.SYNOPSIS
    Automated repository guardrail for roblox-devkit (PowerShell 5.1).
.DESCRIPTION
    Enforces mechanical hygiene across the devkit repo:
      1. .gitattributes exists.
      2. Zero UTF-8 BOM (0xEF 0xBB 0xBF) on text/code/config files.
      3. Valid PowerShell AST syntax on all scripts/*.ps1.
      4. Valid JSON syntax on all *.json files (excluding .scratch/).
      5. No bare `if __STUDIO_DEV__ then` bug in docs/templates/code (must check `~= false`).
      6. No unpinned `raw.githubusercontent.com/.../main/` downloads in scripts/.
      7. No non-existent `System.IO.UTF8Encoding` type in docs/scripts (must use `System.Text.UTF8Encoding`).
      8. Valid Node syntax (`node --check`) on all *.mjs files.
      9. Rokit tool version parity between starter-kit/rokit.toml and scripts/setup-workstation.ps1.
     10. Rojo manifest parity + no "Workspace" mapping between starter-kit/default.project.json and build.project.json.
     11. Runs `node scripts/validate-plugin.mjs` automatically once present (Phase 2+).
     12. Runs offline `starter-kit/` Luau checks (stylua --check src tests scripts, Lune unit tests, hot-loop audit) unless -SkipStarterKitLuau is passed.
#>
[CmdletBinding()]
param(
    [switch]$SkipStarterKitLuau
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent $PSScriptRoot
$Failures = New-Object System.Collections.Generic.List[string]
$Stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
$CheckCount = 0

function Add-Failure {
    param([string]$Message)
    $Failures.Add($Message)
}

function Get-RepoFiles {
    $all = Get-ChildItem -LiteralPath $RepoRoot -Recurse -File -Force | Where-Object {
        $rel = $_.FullName.Substring($RepoRoot.Length).TrimStart('\')
        (-not ($rel -match '^(\.git|\.scratch|node_modules|Packages|ServerPackages|dist|\.tools)(\\|$)') )
    }
    return @($all)
}

$files = Get-RepoFiles

# 1. .gitattributes check
$CheckCount++
if (-not (Test-Path -LiteralPath (Join-Path $RepoRoot '.gitattributes'))) {
    Add-Failure "[gitattributes] Missing .gitattributes at repo root"
}

# 2. Zero UTF-8 BOM check on text/code/config files
$CheckCount++
$bomExts = @('.md', '.json', '.toml', '.luau', '.lua', '.mjs', '.cjs', '.js', '.ps1', '.yml', '.yaml', '.blink', '.txt', '.gitignore', '.gitattributes', '.luaurc')
foreach ($f in $files) {
    $ext = $f.Extension.ToLowerInvariant()
    $name = $f.Name.ToLowerInvariant()
    if (($bomExts -contains $ext) -or ($bomExts -contains $name)) {
        if ($f.Length -ge 3) {
            $fs = [System.IO.File]::OpenRead($f.FullName)
            try {
                $buf = New-Object byte[] 3
                $read = $fs.Read($buf, 0, 3)
                if ($read -eq 3 -and $buf[0] -eq 0xEF -and $buf[1] -eq 0xBB -and $buf[2] -eq 0xBF) {
                    $rel = $f.FullName.Substring($RepoRoot.Length + 1)
                    Add-Failure "[utf8-bom] UTF-8 BOM found in $rel (re-save without BOM)"
                }
            } finally {
                $fs.Dispose()
            }
        }
    }
}

# 3. PowerShell AST syntax & pure 7-bit ASCII check on all *.ps1 (prevents PS 5.1 Win-1252 mojibake)
$CheckCount++
$psFiles = @($files | Where-Object { $_.Extension.ToLowerInvariant() -eq '.ps1' })
foreach ($pf in $psFiles) {
    $bytes = [System.IO.File]::ReadAllBytes($pf.FullName)
    for ($b = 0; $b -lt $bytes.Length; $b++) {
        if ($bytes[$b] -gt 127) {
            $rel = $pf.FullName.Substring($RepoRoot.Length + 1)
            Add-Failure "[ps1-ascii] ${rel}: non-ASCII byte (0x$($bytes[$b].ToString('X2'))) found; keep .ps1 pure 7-bit ASCII for PowerShell 5.1"
            break
        }
    }
    $tokens = $null
    $parseErrors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($pf.FullName, [ref]$tokens, [ref]$parseErrors)
    if ($parseErrors -and $parseErrors.Count -gt 0) {
        $rel = $pf.FullName.Substring($RepoRoot.Length + 1)
        foreach ($err in $parseErrors) {
            Add-Failure "[ps1-syntax] ${rel}:$($err.Extent.StartLineNumber): $($err.Message)"
        }
    }
}

# 4. JSON parse check on all *.json
$CheckCount++
$jsonFiles = @($files | Where-Object { $_.Extension.ToLowerInvariant() -eq '.json' })
foreach ($jf in $jsonFiles) {
    try {
        $raw = [System.IO.File]::ReadAllText($jf.FullName)
        [void]($raw | ConvertFrom-Json)
    } catch {
        $rel = $jf.FullName.Substring($RepoRoot.Length + 1)
        Add-Failure "[json] Invalid JSON in ${rel}: $($_.Exception.Message)"
    }
}

# 5. Ban bare `if __STUDIO_DEV__ then` outside historical Phase 1 evidence/research docs
$CheckCount++
$codeAndSpecFiles = @($files | Where-Object {
    $rel = $_.FullName.Substring($RepoRoot.Length + 1)
    $ext = $_.Extension.ToLowerInvariant()
    (($ext -in @('.luau', '.lua', '.md')) -and ($rel -ne 'docs\phase1-verification-log.md') -and (-not $rel.StartsWith('docs\research\')))
})
foreach ($cf in $codeAndSpecFiles) {
    $lines = [System.IO.File]::ReadAllLines($cf.FullName)
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '\bif\s+__STUDIO_DEV__\s+then\b' -and $lines[$i] -notmatch 'never bare') {
            $rel = $cf.FullName.Substring($RepoRoot.Length + 1)
            Add-Failure "[studio-dev-guard] ${rel}:$($i + 1): bare 'if __STUDIO_DEV__ then' evaluates falsy in Studio dev; use 'if __STUDIO_DEV__ ~= false and RunService:IsStudio() then'"
        }
    }
}

# 6. Ban unpinned raw.githubusercontent.com/.../main/ downloads in scripts/
$CheckCount++
$scriptFiles = @($files | Where-Object {
    $rel = $_.FullName.Substring($RepoRoot.Length + 1)
    $rel.StartsWith('scripts\') -and ($_.Name -ne 'check-repo.ps1')
})
foreach ($sf in $scriptFiles) {
    $lines = [System.IO.File]::ReadAllLines($sf.FullName)
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match 'raw\.githubusercontent\.com/[^/\s]+/[^/\s]+/main/') {
            $rel = $sf.FullName.Substring($RepoRoot.Length + 1)
            Add-Failure "[unpinned-url] ${rel}:$($i + 1): unpinned raw.githubusercontent.com .../main/ URL; pin to an exact commit SHA or release tag"
        }
    }
}

# 7. Ban non-existent System.IO.UTF8Encoding type across scripts/docs
$CheckCount++
$utf8TypeFiles = @($files | Where-Object {
    $rel = $_.FullName.Substring($RepoRoot.Length + 1)
    $ext = $_.Extension.ToLowerInvariant()
    (($ext -in @('.ps1', '.md')) -and ($rel -ne 'scripts\check-repo.ps1'))
})
foreach ($uf in $utf8TypeFiles) {
    $lines = [System.IO.File]::ReadAllLines($uf.FullName)
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match 'System\.IO\.UTF8Encoding') {
            $rel = $uf.FullName.Substring($RepoRoot.Length + 1)
            Add-Failure "[utf8-type] ${rel}:$($i + 1): System.IO.UTF8Encoding does not exist in .NET; use System.Text.UTF8Encoding"
        }
    }
}

# 8. Node syntax check on all *.mjs scripts
$CheckCount++
$mjsFiles = @($files | Where-Object { $_.Extension.ToLowerInvariant() -eq '.mjs' })
foreach ($mf in $mjsFiles) {
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $out = & node --check $mf.FullName 2>&1
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevPref
    }
    if ($code -ne 0) {
        $rel = $mf.FullName.Substring($RepoRoot.Length + 1)
        Add-Failure "[mjs-syntax] ${rel}: $($out -join ' | ')"
    }
}

# 9. Rokit tool version parity between starter-kit/rokit.toml and scripts/setup-workstation.ps1
$rokitTomlPath = Join-Path $RepoRoot 'starter-kit\rokit.toml'
$setupWsPath = Join-Path $RepoRoot 'scripts\setup-workstation.ps1'
if ((Test-Path -LiteralPath $rokitTomlPath) -and (Test-Path -LiteralPath $setupWsPath)) {
    $CheckCount++
    $tomlTools = @{}
    foreach ($line in [System.IO.File]::ReadAllLines($rokitTomlPath)) {
        if ($line -match '^\s*([a-z0-9_-]+)\s*=\s*"([^"]+)"\s*$') {
            $tomlTools[$Matches[1]] = $Matches[2]
        }
    }
    $setupTools = @{}
    foreach ($line in [System.IO.File]::ReadAllLines($setupWsPath)) {
        if ($line -match "Alias\s*=\s*'([^']+)'\s*;\s*Spec\s*=\s*'([^']+)'") {
            $setupTools[$Matches[1]] = $Matches[2]
        }
    }
    if ($tomlTools.Count -eq 0 -or $setupTools.Count -eq 0) {
        Add-Failure "[rokit-parity] Failed to parse tool specs from starter-kit/rokit.toml ($($tomlTools.Count)) or scripts/setup-workstation.ps1 ($($setupTools.Count))"
    } else {
        foreach ($k in $tomlTools.Keys) {
            if (-not $setupTools.ContainsKey($k)) {
                Add-Failure "[rokit-parity] Tool '$k' in starter-kit/rokit.toml is missing from scripts/setup-workstation.ps1"
            } elseif ($setupTools[$k] -ne $tomlTools[$k]) {
                Add-Failure "[rokit-parity] Tool '$k' version mismatch: rokit.toml=$($tomlTools[$k]) vs setup-workstation.ps1=$($setupTools[$k])"
            }
        }
        foreach ($k in $setupTools.Keys) {
            if (-not $tomlTools.ContainsKey($k)) {
                Add-Failure "[rokit-parity] Tool '$k' in scripts/setup-workstation.ps1 is missing from starter-kit/rokit.toml"
            }
        }
    }
}

# 10. Rojo manifest parity + no-Workspace guard (default.project.json vs build.project.json)
$defaultProjPath = Join-Path $RepoRoot 'starter-kit\default.project.json'
$buildProjPath = Join-Path $RepoRoot 'starter-kit\build.project.json'
if ((Test-Path -LiteralPath $defaultProjPath) -and (Test-Path -LiteralPath $buildProjPath)) {
    $CheckCount++
    $defRaw = [System.IO.File]::ReadAllText($defaultProjPath)
    $bldRaw = [System.IO.File]::ReadAllText($buildProjPath)
    if ($defRaw -match '"Workspace"\s*:') {
        Add-Failure '[rojo-manifest] starter-kit/default.project.json must not map "Workspace"'
    }
    if ($bldRaw -match '"Workspace"\s*:') {
        Add-Failure '[rojo-manifest] starter-kit/build.project.json must not map "Workspace"'
    }
    try {
        $defNormText = [regex]::Replace($defRaw, '"\$path"\s*:\s*"src/', '"$path": "dist/')
        $defCanon = ($defNormText | ConvertFrom-Json | ConvertTo-Json -Depth 20 -Compress)
        $bldCanon = ($bldRaw | ConvertFrom-Json | ConvertTo-Json -Depth 20 -Compress)
        if ($defCanon -ne $bldCanon) {
            Add-Failure '[rojo-manifest] starter-kit/default.project.json and build.project.json drifted (must match modulo src/ -> dist/)'
        }
    } catch {
        Add-Failure "[rojo-manifest] Failed to compare Rojo manifests: $($_.Exception.Message)"
    }
}

# 11. Run plugin schema validator once Phase 2 creates it
$pluginValidator = Join-Path $RepoRoot 'scripts\validate-plugin.mjs'
if (Test-Path -LiteralPath $pluginValidator) {
    $CheckCount++
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $out = & node $pluginValidator 2>&1
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevPref
    }
    if ($code -ne 0) {
        Add-Failure "[validate-plugin] exit ${code}: $($out -join ' | ')"
    }
}

# 12. Run offline starter-kit Luau checks (stylua, Lune unit tests, hot-loop audit)
$starterKitDir = Join-Path $RepoRoot 'starter-kit'
if ((-not $SkipStarterKitLuau) -and (Test-Path -LiteralPath $starterKitDir)) {
    $rokitBin = Join-Path $env:USERPROFILE '.rokit\bin'
    if (Test-Path -LiteralPath $rokitBin) {
        $env:PATH = "$rokitBin;$env:PATH"
    }

    $starterChecks = @(
        @{ Name = 'starter-kit-stylua'; Exe = 'stylua'; Args = @('--check', 'src', 'tests', 'scripts') },
        @{ Name = 'starter-kit-lune-tests'; Exe = 'lune'; Args = @('run', 'tests/unit/run.luau') },
        @{ Name = 'starter-kit-hotloops'; Exe = 'lune'; Args = @('run', 'scripts/perf/audit_hotloops.luau') }
    )

    Push-Location $starterKitDir
    try {
        foreach ($sc in $starterChecks) {
            $CheckCount++
            $cmd = Get-Command $sc.Exe -ErrorAction SilentlyContinue
            if ($null -eq $cmd) {
                Add-Failure "[$($sc.Name)] Missing CLI '$($sc.Exe)' on PATH (run setup-workstation.ps1 or pass -SkipStarterKitLuau)"
                continue
            }
            $prevPref = $ErrorActionPreference
            $ErrorActionPreference = 'Continue'
            try {
                $out = & $sc.Exe @($sc.Args) 2>&1
                $code = $LASTEXITCODE
            } finally {
                $ErrorActionPreference = $prevPref
            }
            if ($code -ne 0) {
                $detail = ($out | ForEach-Object { $_.ToString() }) -join ' | '
                Add-Failure "[$($sc.Name)] exit ${code}: $detail"
            }
        }
    } finally {
        Pop-Location
    }
}

$Stopwatch.Stop()
if ($Failures.Count -gt 0) {
    Write-Host "FAIL: $($Failures.Count) repo guardrail failure(s) across $CheckCount checks ($($Stopwatch.ElapsedMilliseconds) ms):" -ForegroundColor Red
    foreach ($fail in $Failures) {
        Write-Host "  - $fail" -ForegroundColor Red
    }
    exit 1
}

Write-Host "PASS: $CheckCount repo checks green ($($Stopwatch.ElapsedMilliseconds) ms, $($files.Count) files scanned)." -ForegroundColor Green
exit 0
