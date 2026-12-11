# Run in Windows PowerShell 5.1 to match the application.
$ErrorActionPreference = 'Stop'
$source = Join-Path (Split-Path $PSScriptRoot) 'src'
$bootstrap = Get-Content -LiteralPath (Join-Path $source 'windows-task-bootstrap.ps1') -Raw
$tuning = Get-Content -LiteralPath (Join-Path $source 'windows-tuning.ps1') -Raw
$inventory = Get-Content -LiteralPath (Join-Path $source 'windows-apps.ps1') -Raw
foreach ($script in @($bootstrap, $tuning, $inventory)) {
    $null = [ScriptBlock]::Create($script)
}

function Send-TestTask($Operation, $InventorySource) {
    $payload = ConvertTo-Json -InputObject @{
        request = @{ operation = $Operation; exe = '' }
        tuning = $tuning
        inventory = $InventorySource
    } -Compress -Depth 4
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($bootstrap))
    $exe = Join-Path $PSHOME 'powershell.exe'
    $process = New-Object Diagnostics.Process
    $process.StartInfo.FileName = $exe
    $process.StartInfo.Arguments = "-NoLogo -NoProfile -NonInteractive -EncodedCommand $encoded"
    $process.StartInfo.UseShellExecute = $false
    $process.StartInfo.RedirectStandardInput = $true
    $process.StartInfo.RedirectStandardOutput = $true
    $process.StartInfo.RedirectStandardError = $true
    try {
        [void]$process.Start()
        $output = $process.StandardOutput.ReadToEndAsync()
        $errors = $process.StandardError.ReadToEndAsync()
        $bytes = [Text.Encoding]::UTF8.GetBytes($payload)
        $process.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
        $process.StandardInput.BaseStream.Close()
        if (-not $process.WaitForExit(30000)) {
            $process.Kill()
            throw "Windows task timed out: $Operation"
        }
        if ($process.ExitCode -ne 0) { throw $errors.Result }
        return ConvertFrom-Json -InputObject ($output.Result.Trim([char]0xFEFF))
    } finally {
        $process.Dispose()
    }
}

# State should work even if the inventory payload cannot be parsed.
$state = Send-TestTask 'state' 'malformed inventory {'
if ($state.error -or $state.state.gameMode -isnot [bool] -or $state.state.maximum -isnot [bool]) {
    throw "State task did not return the expected gaming profile flags. $($state.error)"
}
$inventoryStub = 'function Get-InstalledInventory { @{ name = "Sample game"; bytes = [long]1234 } }'
$apps = Send-TestTask 'apps' $inventoryStub
if ($apps.error -or $apps.apps[0].name -ne 'Sample game' -or $apps.apps[0].bytes -ne 1234) {
    throw "Inventory path did not return the test app. $($apps.error)"
}
$failure = Send-TestTask 'apps' 'malformed inventory {'
if ($failure.error -notlike 'Windows task could not start.*') {
    throw 'The bridge did not convert its parser failure to JSON.'
}
Write-Host 'Windows PowerShell bridge and embedded script parsing passed.'
