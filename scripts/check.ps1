[CmdletBinding()]
param(
    [switch]$FixFormat
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$luacheckExe = Join-Path $repoRoot ".tools\bin\luacheck.exe"
$styluaExe = Join-Path $repoRoot ".tools\bin\stylua.exe"

if (-not (Test-Path $luacheckExe) -or -not (Test-Path $styluaExe)) {
    Write-Host "[info] Dev tools missing. Running scripts/setup-tools.ps1..." -ForegroundColor Yellow
    & (Join-Path $PSScriptRoot "setup-tools.ps1")
}

$failed = $false

# 1. Validate TOC files exist on disk
Write-Host "=== 1. Validating GlorenUI.toc ===" -ForegroundColor Cyan
$tocPath = Join-Path $repoRoot "GlorenUI.toc"
if (-not (Test-Path $tocPath)) {
    Write-Error "GlorenUI.toc not found at $tocPath"
}
$tocLines = Get-Content $tocPath
$hasForeverInterface = $false
$missingFiles = @()
foreach ($raw in $tocLines) {
    $line = $raw.Trim()
    if (-not $line) { continue }
    if ($line -match '^##\s*Interface\s*:\s*(.+)$') {
        if ($Matches[1] -match '\b16\d{3}\b') {
            $hasForeverInterface = $true
        }
        continue
    }
    if ($line.StartsWith("#")) { continue }
    $relPath = $line -replace '/', '\'
    $fullPath = Join-Path $repoRoot $relPath
    if (-not (Test-Path $fullPath -PathType Leaf)) {
        $missingFiles += $relPath
    }
}
if (-not $hasForeverInterface) {
    Write-Host "[FAIL] GlorenUI.toc does not declare a WoW: Forever Interface (16xxx)!" -ForegroundColor Red
    $failed = $true
}
if ($missingFiles.Count -gt 0) {
    Write-Host "[FAIL] Missing files listed in GlorenUI.toc: $($missingFiles -join ', ')" -ForegroundColor Red
    $failed = $true
} else {
    Write-Host "[ok] TOC valid (Interface 16xxx present, all listed files exist)." -ForegroundColor Green
}

# Collect addon Lua directories/files to check
$luaTargets = @()
foreach ($dir in @("Core", "UI", "Modules", "Locales")) {
    $p = Join-Path $repoRoot $dir
    if (Test-Path $p) { $luaTargets += $p }
}
Get-ChildItem -Path $repoRoot -Filter "*.lua" -File | ForEach-Object { $luaTargets += $_.FullName }

# 2. StyLua (run before Luacheck when -FixFormat is passed so formatting fixes line lengths first)
Write-Host "`n=== 2. Running StyLua ===" -ForegroundColor Cyan
$styluaArgs = @("--config-path", (Join-Path $repoRoot "stylua.toml"))
if (-not $FixFormat) {
    $styluaArgs += "--check"
}
$styluaArgs += $luaTargets
& $styluaExe @styluaArgs
if ($LASTEXITCODE -ne 0) {
    if (-not $FixFormat) {
        Write-Host "[hint] Run '.\scripts\check.ps1 -FixFormat' to auto-format Lua files." -ForegroundColor Yellow
    }
    $failed = $true
} else {
    Write-Host "[ok] StyLua formatting passed." -ForegroundColor Green
}

# 3. Luacheck
Write-Host "`n=== 3. Running Luacheck ===" -ForegroundColor Cyan
Push-Location $repoRoot
try {
    & $luacheckExe @luaTargets
    if ($LASTEXITCODE -ne 0) {
        $failed = $true
    }
} finally {
    Pop-Location
}

if ($failed) {
    Write-Host "`nChecks FAILED." -ForegroundColor Red
    exit 1
}

Write-Host "`nAll checks PASSED!" -ForegroundColor Green
