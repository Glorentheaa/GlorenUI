[CmdletBinding()]
param(
    [int]$TailLogs = 30,
    [switch]$ShowTaintFile
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$config = Get-Content (Join-Path $repoRoot "wow-dev.config.json") -Raw | ConvertFrom-Json
$localConfigPath = Join-Path $repoRoot "wow-dev.local.json"
if (Test-Path $localConfigPath) {
    $local = Get-Content $localConfigPath -Raw | ConvertFrom-Json
    foreach ($prop in $local.PSObject.Properties) {
        $config | Add-Member -MemberType NoteProperty -Name $prop.Name -Value $prop.Value -Force
    }
}

$foreverRoot = Join-Path $config.wowRoot $config.flavor
$wtfAccountRoot = Join-Path $foreverRoot "WTF\Account"

if (-not (Test-Path $wtfAccountRoot)) {
    throw "WTF Account directory not found: $wtfAccountRoot"
}

$svFiles = Get-ChildItem -Path $wtfAccountRoot -Recurse -Filter "GlorenUI.lua" -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Directory.Name -eq "SavedVariables" } |
    Sort-Object LastWriteTime -Descending

if (-not $svFiles -or $svFiles.Count -eq 0) {
    Write-Host "[info] No GlorenUI SavedVariables file found yet under $wtfAccountRoot." -ForegroundColor Yellow
    Write-Host "       Log into WoW: Forever and run /reload or log out so the client flushes GlorenUIDiagLog to disk." -ForegroundColor Gray
    exit 0
}

$latestSv = $svFiles[0]
Write-Host "=== GlorenUI SavedVariables Log ===" -ForegroundColor Cyan
Write-Host "File: $($latestSv.FullName)" -ForegroundColor Gray
Write-Host "Updated: $($latestSv.LastWriteTime)`n" -ForegroundColor Gray

$content = Get-Content -Path $latestSv.FullName -Raw
$diagIdx = $content.IndexOf("GlorenUIDiagLog =")
if ($diagIdx -lt 0) {
    Write-Host "[warn] GlorenUIDiagLog table not found inside $($latestSv.FullName) yet." -ForegroundColor Yellow
    exit 0
}

$diagSection = $content.Substring($diagIdx)
$lines = $diagSection -split "`r?`n"

Write-Host "--- Client & Watchdog ---" -ForegroundColor Cyan
$lines | Select-String -Pattern '\["(version|build|interface|fromBuild|toBuild|fromInterface|toInterface|seenAt)"\]\s*=' |
    Select-Object -First 16 |
    ForEach-Object { "  " + $_.Line.Trim() }

Write-Host "`n--- Errors & Taint Entries ---" -ForegroundColor Yellow
$issueLines = $lines | Select-String -Pattern '\["(source|message|action|event|count|lastSeen)"\]\s*='
if ($issueLines) {
    $issueLines | Select-Object -Last 25 | ForEach-Object { "  " + $_.Line.Trim() }
} else {
    Write-Host "  (none)" -ForegroundColor Green
}

Write-Host "`n--- Latest Metrics & Snapshots ---" -ForegroundColor Cyan
$metricLines = $lines | Select-String -Pattern '\["(memKB|fps|latencyHome|latencyWorld|SessionAverageTime|RecentAverageTime|PeakTime|TotalLoad|reason)"\]\s*='
if ($metricLines) {
    $metricLines | Select-Object -Last 25 | ForEach-Object { "  " + $_.Line.Trim() }
} else {
    Write-Host "  (no snapshots yet)" -ForegroundColor DarkGray
}

Write-Host "`n--- Recent Log Messages (last $TailLogs lines matching msg/level/ts) ---" -ForegroundColor Cyan
$logLines = $lines | Select-String -Pattern '\["(ts|level|module|msg)"\]\s*='
if ($logLines) {
    $logLines | Select-Object -Last ($TailLogs * 4) | ForEach-Object { "  " + $_.Line.Trim() }
} else {
    Write-Host "  (empty)" -ForegroundColor DarkGray
}

if ($ShowTaintFile) {
    $taintLog = Join-Path $foreverRoot "Logs\taint.log"
    Write-Host "`n=== _forever_\Logs\taint.log (GlorenUI matches) ===" -ForegroundColor Magenta
    if (Test-Path $taintLog) {
        $matches = Select-String -Path $taintLog -Pattern "GlorenUI" | Select-Object -Last 25
        if ($matches) {
            $matches | ForEach-Object { "  L$($_.LineNumber): $($_.Line)" }
        } else {
            Write-Host "  No GlorenUI references in taint.log." -ForegroundColor Green
        }
    } else {
        Write-Host "  taint.log does not exist (enable with '/console taintLog 1' in game)." -ForegroundColor DarkGray
    }
}
