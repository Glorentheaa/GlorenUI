[CmdletBinding()]
param(
    [switch]$Force
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$toolsDir = Join-Path $repoRoot ".tools"
$binDir = Join-Path $toolsDir "bin"
$typesDir = Join-Path $toolsDir "types"

New-Item -ItemType Directory -Path $binDir, $typesDir -Force | Out-Null

function Get-FileIfNeeded {
    param(
        [string]$Url,
        [string]$Destination,
        [string]$Label
    )
    if ((Test-Path $Destination) -and -not $Force) {
        Write-Host "[skip] $Label already present ($Destination)" -ForegroundColor DarkGray
        return
    }
    Write-Host "[download] $Label ..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri $Url -OutFile $Destination -UseBasicParsing
    Write-Host "[ok] $Label -> $Destination" -ForegroundColor Green
}

# 1. Luacheck (standalone Windows binary)
$luacheckExe = Join-Path $binDir "luacheck.exe"
Get-FileIfNeeded `
    -Url "https://github.com/lunarmodules/luacheck/releases/download/v1.2.0/luacheck.exe" `
    -Destination $luacheckExe `
    -Label "luacheck v1.2.0"

# 2. StyLua (standalone Windows binary)
$styluaExe = Join-Path $binDir "stylua.exe"
if ((Test-Path $styluaExe) -and -not $Force) {
    Write-Host "[skip] StyLua already present ($styluaExe)" -ForegroundColor DarkGray
} else {
    $styluaZip = Join-Path $toolsDir "stylua.zip"
    Get-FileIfNeeded `
        -Url "https://github.com/JohnnyMorganz/StyLua/releases/download/v2.6.0/stylua-windows-x86_64.zip" `
        -Destination $styluaZip `
        -Label "StyLua v2.6.0"
    Expand-Archive -Path $styluaZip -DestinationPath $binDir -Force
    Remove-Item -Path $styluaZip -Force
    Write-Host "[ok] StyLua extracted -> $styluaExe" -ForegroundColor Green
}

# 3. WoW: Forever (Interface 16001) LuaLS API definitions & Luacheck globals
Get-FileIfNeeded `
    -Url "https://raw.githubusercontent.com/Atraeau/WoW-Addons/main/types/WowForeverAPI.lua" `
    -Destination (Join-Path $typesDir "WowForeverAPI.lua") `
    -Label "WoW Forever 16001 LuaLS API types"

Get-FileIfNeeded `
    -Url "https://raw.githubusercontent.com/Atraeau/WoW-Addons/main/types/luacheck-globals.lua" `
    -Destination (Join-Path $typesDir "luacheck-globals.lua") `
    -Label "WoW Forever 16001 Luacheck globals"

Write-Host "`nAll dev tools are ready in $toolsDir" -ForegroundColor Green
