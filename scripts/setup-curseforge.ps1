[CmdletBinding()]
param(
    [string]$GitHubRepoUrl = "",
    [string]$CurseProjectId = ""
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$tocPath = Join-Path $repoRoot "GlorenUI.toc"

if (-not $GitHubRepoUrl -and -not $CurseProjectId) {
    Write-Host "Usage:" -ForegroundColor Yellow
    Write-Host "  .\scripts\setup-curseforge.ps1 -GitHubRepoUrl https://github.com/<user>/GlorenUI.git -CurseProjectId 1234567"
    exit 1
}

if ($GitHubRepoUrl) {
    $remotes = @(git -C $repoRoot remote)
    if ($remotes -contains "origin") {
        git -C $repoRoot remote set-url origin $GitHubRepoUrl
        Write-Host "[ok] Updated git remote 'origin' -> $GitHubRepoUrl" -ForegroundColor Green
    } else {
        git -C $repoRoot remote add origin $GitHubRepoUrl
        Write-Host "[ok] Added git remote 'origin' -> $GitHubRepoUrl" -ForegroundColor Green
    }
}

if ($CurseProjectId) {
    if ($CurseProjectId -notmatch '^\d+$') {
        throw "CurseProjectId must be numeric (e.g. 1234567), got: '$CurseProjectId'"
    }
    $toc = Get-Content -Path $tocPath -Raw
    if ($toc -match '(?m)^##\s*X-Curse-Project-ID:.*$') {
        $toc = [regex]::Replace($toc, '(?m)^##\s*X-Curse-Project-ID:.*$', "## X-Curse-Project-ID: $CurseProjectId")
    } else {
        $toc = $toc.TrimEnd() + "`n## X-Curse-Project-ID: $CurseProjectId`n"
    }
    [System.IO.File]::WriteAllText($tocPath, $toc, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "[ok] Set X-Curse-Project-ID: $CurseProjectId in GlorenUI.toc" -ForegroundColor Green
}

Write-Host "`n=== Current Sync Status ===" -ForegroundColor Cyan
$remotesNow = @(git -C $repoRoot remote)
$originUrl = if ($remotesNow -contains "origin") { (git -C $repoRoot remote get-url origin).Trim() } else { "" }
Write-Host "GitHub remote : $(if ($originUrl) { $originUrl } else { '<not set>' })"
$idMatch = Select-String -Path $tocPath -Pattern '^##\s*X-Curse-Project-ID:\s*(\d+)'
Write-Host "CurseForge ID : $(if ($idMatch) { $idMatch.Matches[0].Groups[1].Value } else { '<not set>' })"

if ($originUrl -match 'github\.com[:/]([^/]+/[^/.]+)') {
    $slug = $Matches[1]
    Write-Host "`nNext: add CurseForge API Token as GitHub Secret 'CF_API_TOKEN' at:" -ForegroundColor Yellow
    Write-Host "  https://github.com/$slug/settings/secrets/actions" -ForegroundColor Cyan
}
