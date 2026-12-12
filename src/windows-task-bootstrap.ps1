$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
try {
    $inputReader = [IO.StreamReader]::new([Console]::OpenStandardInput(), [Text.Encoding]::UTF8)
    $payload = ConvertFrom-Json -InputObject ($inputReader.ReadToEnd())
    $request = $payload.request
    if ($request.operation -in @('apps', 'remove') -or
        ($request.operation -eq 'maximum' -and $request.enabled -and $request.optionalRemovals.Count -gt 0)) {
        . ([ScriptBlock]::Create($payload.inventory))
    }
    & ([ScriptBlock]::Create($payload.tuning))
} catch {
    $message = ($_.Exception.GetBaseException().Message -split '[\r\n]+', 2)[0]
    ConvertTo-Json -InputObject @{ error = "Windows task could not start. $message" } -Compress
}
