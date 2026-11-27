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
      7. Runs `node scripts/validate-plugin.mjs` automatically once present (Phase 2+).
#>
[CmdletBinding()]
param()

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

# 7. Run plugin schema validator once Phase 2 creates it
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
