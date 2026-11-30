[CmdletBinding()]
param(
    [ValidateSet("Link", "Copy", "Unlink", "Status")]
    [string]$Action = "Link"
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$configPath = Join-Path $repoRoot "wow-dev.config.json"
$localConfigPath = Join-Path $repoRoot "wow-dev.local.json"

$config = Get-Content $configPath -Raw | ConvertFrom-Json
if (Test-Path $localConfigPath) {
    $local = Get-Content $localConfigPath -Raw | ConvertFrom-Json
    foreach ($prop in $local.PSObject.Properties) {
        $config | Add-Member -MemberType NoteProperty -Name $prop.Name -Value $prop.Value -Force
    }
}

$addonName = $config.addonName
$addonsDir = Join-Path (Join-Path $config.wowRoot $config.flavor) "Interface\AddOns"
$targetPath = Join-Path $addonsDir $addonName

function Test-IsReparsePoint([string]$Path) {
    if (-not (Test-Path $Path)) { return $false }
    $item = Get-Item -LiteralPath $Path -Force
    return [bool]($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint)
}

function Remove-TargetSafely([string]$Path) {
    if (-not (Test-Path $Path)) { return }
    if (Test-IsReparsePoint $Path) {
        # Remove junction ONLY without touching target contents
        [System.IO.Directory]::Delete($Path, $false)
        Write-Host "[ok] Removed directory junction: $Path" -ForegroundColor Yellow
    } else {
        Remove-Item -LiteralPath $Path -Recurse -Force
        Write-Host "[ok] Removed copied addon directory: $Path" -ForegroundColor Yellow
    }
}

if (-not (Test-Path $addonsDir)) {
    throw "WoW Forever AddOns directory not found: $addonsDir. Update wow-dev.config.json or wow-dev.local.json."
}

switch ($Action) {
    "Status" {
        if (-not (Test-Path $targetPath)) {
            Write-Host "[status] Not deployed ($targetPath does not exist)" -ForegroundColor Yellow
        } elseif (Test-IsReparsePoint $targetPath) {
            $item = Get-Item -LiteralPath $targetPath -Force
            Write-Host "[status] Linked (Junction): $targetPath -> $($item.Target)" -ForegroundColor Green
        } else {
            Write-Host "[status] Deployed as standalone copy: $targetPath" -ForegroundColor Cyan
        }
    }

    "Unlink" {
        if (-not (Test-Path $targetPath)) {
            Write-Host "[skip] Nothing to remove at $targetPath" -ForegroundColor DarkGray
        } else {
            Remove-TargetSafely $targetPath
        }
    }

    "Link" {
        if (Test-Path $targetPath) {
            Remove-TargetSafely $targetPath
        }
        New-Item -ItemType Junction -Path $targetPath -Target $repoRoot | Out-Null
        Write-Host "[ok] Junction created: $targetPath -> $repoRoot" -ForegroundColor Green
        Write-Host "     Edit files in $repoRoot and type /reload in WoW: Forever to test live." -ForegroundColor Gray
    }

    "Copy" {
        if (Test-Path $targetPath) {
            Remove-TargetSafely $targetPath
        }
        $excludeDirs = @(".git", ".github", ".tools", ".vscode", ".agents", "dist", "docs", "scripts", ".release")
        $excludeFiles = @(
            ".editorconfig", ".gitattributes", ".gitignore", ".luacheckrc", ".luarc.json", ".pkgmeta",
            "stylua.toml", "wow-dev.config.json", "wow-dev.local.json", "AGENTS.md", "PROJECT_RULES.md", "README.md"
        )
        New-Item -ItemType Directory -Path $targetPath -Force | Out-Null
        Get-ChildItem -Path $repoRoot -Force | ForEach-Object {
            if ($_.PSIsContainer) {
                if ($excludeDirs -notcontains $_.Name) {
                    Copy-Item -Path $_.FullName -Destination (Join-Path $targetPath $_.Name) -Recurse -Force
                }
            } else {
                if ($excludeFiles -notcontains $_.Name -and $_.Extension -ne ".zip") {
                    Copy-Item -Path $_.FullName -Destination (Join-Path $targetPath $_.Name) -Force
                }
            }
        }
        Write-Host "[ok] Clean copy deployed to: $targetPath" -ForegroundColor Green
    }
}
