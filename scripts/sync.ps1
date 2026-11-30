[CmdletBinding()]
param(
    [string]$Message = "",
    [string]$Release = "",
    [switch]$SkipCheck
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot

# 1. Verify code before pushing to GitHub / CurseForge
if (-not $SkipCheck) {
    & (Join-Path $PSScriptRoot "check.ps1")
    if ($LASTEXITCODE -ne 0) {
        throw "Checks failed. Fix errors before syncing to GitHub/CurseForge."
    }
}

# 2. Ensure GitHub remote exists
$remotes = @(git -C $repoRoot remote)
if ($remotes -notcontains "origin") {
    throw "Git remote 'origin' is not configured yet. Run: .\scripts\setup-curseforge.ps1 -GitHubRepoUrl <url>"
}
$originUrl = (git -C $repoRoot remote get-url origin).Trim()

# 3. Stage & commit pending changes if any
$status = git -C $repoRoot status --porcelain
if ($status) {
    if (-not $Message) {
        $Message = if ($Release) { "chore: release v$Release" } else { "chore: update GlorenUI" }
    }
    git -C $repoRoot add -A
    git -C $repoRoot commit -m $Message
    if ($LASTEXITCODE -ne 0) { throw "git commit failed." }
    Write-Host "[ok] Committed changes: $Message" -ForegroundColor Green
} else {
    Write-Host "[info] Working tree clean; nothing new to commit." -ForegroundColor DarkGray
}

# 4. Push branch to GitHub (triggers CurseForge Alpha Sync workflow automatically)
$branch = (git -C $repoRoot rev-parse --abbrev-ref HEAD).Trim()
git -C $repoRoot push -u origin $branch
if ($LASTEXITCODE -ne 0) { throw "git push failed." }
Write-Host "[ok] Pushed '$branch' to $originUrl" -ForegroundColor Green

# 5. Optionally tag & push a Beta/Release version
if ($Release) {
    $tag = if ($Release.StartsWith("v")) { $Release } else { "v$Release" }
    git -C $repoRoot tag -a $tag -m "Release $tag"
    if ($LASTEXITCODE -ne 0) { throw "git tag $tag failed." }
    git -C $repoRoot push origin $tag
    if ($LASTEXITCODE -ne 0) { throw "git push tag $tag failed." }
    Write-Host "[ok] Pushed tag '$tag' -> GitHub Actions will publish to CurseForge & GitHub Releases." -ForegroundColor Cyan
} else {
    Write-Host "[ok] GitHub Actions will automatically build & upload a CurseForge Alpha build." -ForegroundColor Cyan
}
