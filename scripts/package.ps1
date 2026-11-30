[CmdletBinding()]
param(
    [string]$Version = ""
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$config = Get-Content (Join-Path $repoRoot "wow-dev.config.json") -Raw | ConvertFrom-Json
$addonName = $config.addonName

if (-not $Version) {
    $gitTag = ""
    try {
        $gitTag = (git -C $repoRoot describe --tags --always 2>$null)
    } catch {}
    if ($gitTag) {
        $Version = $gitTag.Trim()
    } else {
        $Version = "0.1.0-dev"
    }
}

$distDir = Join-Path $repoRoot "dist"
$stagingRoot = Join-Path $distDir "_staging"
$stagingAddon = Join-Path $stagingRoot $addonName
$zipPath = Join-Path $distDir "$addonName-$Version.zip"

if (Test-Path $stagingRoot) { Remove-Item $stagingRoot -Recurse -Force }
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }

New-Item -ItemType Directory -Path $stagingAddon -Force | Out-Null

$excludeDirs = @(".git", ".github", ".tools", ".vscode", ".agents", "dist", "docs", "scripts", ".release")
$excludeFiles = @(
    ".editorconfig", ".gitattributes", ".gitignore", ".luacheckrc", ".luarc.json", ".pkgmeta",
    "stylua.toml", "wow-dev.config.json", "wow-dev.local.json", "AGENTS.md", "PROJECT_RULES.md", "README.md"
)

Get-ChildItem -Path $repoRoot -Force | ForEach-Object {
    if ($_.PSIsContainer) {
        if ($excludeDirs -notcontains $_.Name) {
            Copy-Item -Path $_.FullName -Destination (Join-Path $stagingAddon $_.Name) -Recurse -Force
        }
    } else {
        if ($excludeFiles -notcontains $_.Name -and $_.Extension -ne ".zip") {
            Copy-Item -Path $_.FullName -Destination (Join-Path $stagingAddon $_.Name) -Force
        }
    }
}

# Stamp @project-version@ in staged TOC file(s)
Get-ChildItem -Path $stagingAddon -Filter "*.toc" -File | ForEach-Object {
    $content = Get-Content -Path $_.FullName -Raw
    $stamped = $content -replace '@project-version@', $Version
    [System.IO.File]::WriteAllText($_.FullName, $stamped, (New-Object System.Text.UTF8Encoding($false)))
}

# Create a ZIP-spec compliant archive using POSIX forward slashes (required for CurseForge & macOS/Linux)
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zipStream = [System.IO.File]::Open($zipPath, [System.IO.FileMode]::Create)
try {
    $archive = New-Object System.IO.Compression.ZipArchive($zipStream, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        $stagingRootFull = (Resolve-Path $stagingRoot).Path
        Get-ChildItem -Path $stagingAddon -Recurse -File | ForEach-Object {
            $rel = $_.FullName.Substring($stagingRootFull.Length).TrimStart('\', '/') -replace '\\', '/'
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $archive,
                $_.FullName,
                $rel,
                [System.IO.Compression.CompressionLevel]::Optimal
            ) | Out-Null
        }
    } finally {
        $archive.Dispose()
    }
} finally {
    $zipStream.Dispose()
}
Remove-Item -Path $stagingRoot -Recurse -Force

Write-Host "[ok] Built CurseForge-ready package: $zipPath" -ForegroundColor Green
