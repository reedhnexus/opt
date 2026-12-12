[CmdletBinding()]
param (
    [Parameter(Mandatory = $true)]
    [string] $QtRoot,

    [string] $RevocationUrl = $env:PHANTOM_REVOCATION_URL
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$build = Join-Path $root "build"
$dist = Join-Path $root "dist"
$qt = (Resolve-Path -LiteralPath $QtRoot).Path

if (-not (Test-Path -LiteralPath (Join-Path $qt "lib/cmake/Qt6/Qt6Config.cmake"))) {
    throw "QtRoot must point to your Qt MSVC x64 kit, for example C:\Qt\6.8.3\msvc2022_64."
}

function Invoke-BuildTool {
    param([string] $Tool, [string[]] $ToolArgs)
    & $Tool @ToolArgs
    if ($LASTEXITCODE -ne 0) {
        throw "$Tool exited with code $LASTEXITCODE."
    }
}

Invoke-BuildTool cmake @("-S", $root, "-B", $build, "-G", "Visual Studio 17 2022",
    "-A", "x64", "-DCMAKE_PREFIX_PATH=$qt", "-DPHANTOM_REVOCATION_URL=$RevocationUrl")
Invoke-BuildTool cmake @("--build", $build, "--config", "Release", "--parallel")
Invoke-BuildTool cpack @("--config", (Join-Path $build "CPackConfig.cmake"),
    "-C", "Release", "-G", "NSIS", "-B", $dist)
Invoke-BuildTool cpack @("--config", (Join-Path $build "CPackConfig.cmake"),
    "-C", "Release", "-G", "WIX", "-B", $dist)

Get-ChildItem -LiteralPath $dist -File |
    Where-Object { $_.Extension -in ".msi", ".exe" } |
    Select-Object Name, Length
