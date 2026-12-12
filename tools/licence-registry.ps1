function Get-LicenceExpiryLabel([long]$Expiry) {
    if ($Expiry -eq 0) { return 'Lifetime' }
    return [DateTimeOffset]::FromUnixTimeSeconds($Expiry).ToString(
        "yyyy-MM-dd HH:mm:ss 'UTC'", [Globalization.CultureInfo]::InvariantCulture)
}

function Get-SignedLicenceClaims($Signer, [string]$InputText) {
    $tokens = [regex]::Matches($InputText, '(?<![\w.-])PVOP1\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+(?![\w.-])')
    if ($tokens.Count -ne 1) { throw 'Copy one complete licence key or its original customer message.' }
    $parts = $tokens[0].Value.Split('.')
    try {
        $valid = $Signer.VerifyData([Text.Encoding]::ASCII.GetBytes("$($parts[0]).$($parts[1])"),
            [Convert]::FromBase64String(($parts[2] + '==').Replace('-', '+').Replace('_', '/')),
            [Security.Cryptography.HashAlgorithmName]::SHA256,
            [Security.Cryptography.DSASignatureFormat]::IeeeP1363FixedFieldConcatenation)
        if (-not $valid) { throw 'Bad signature' }
        $payload = $parts[1].Replace('-', '+').Replace('_', '/')
        $payload = $payload.PadRight($payload.Length + (4 - $payload.Length % 4) % 4, '=')
        $claims = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($payload)) | ConvertFrom-Json -AsHashtable
        if ($claims.v -ne 1 -or $claims.id -cnotmatch '^[0-9a-f]{32}$' -or -not $claims.name -or
            $claims.exp -lt 0 -or $claims.exp -gt [DateTimeOffset]::MaxValue.ToUnixTimeSeconds()) { throw 'Bad claims' }
        return $claims
    } catch { throw 'The licence could not be verified with the current issuer.' }
}

function Open-LicenceRegistry($Signer) {
    $directory = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'PurvanshOptimizer/issued-licences'
    [void][IO.Directory]::CreateDirectory($directory)
    $fingerprint = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($Signer.ExportSubjectPublicKeyInfo()))
    $path = Join-Path $directory "$fingerprint.json"
    $deadline = [Diagnostics.Stopwatch]::StartNew()
    while ($true) {
        try {
            $lock = [IO.File]::Open("$path.lock", 'OpenOrCreate', 'ReadWrite', 'None')
            break
        } catch [IO.IOException] {
            if ($deadline.ElapsedMilliseconds -ge 2000) { throw 'The licence registry is busy. Try again.' }
            Start-Sleep -Milliseconds 50
        }
    }
    try {
        $records = @{}
        if ([IO.File]::Exists($path)) {
            $records = [IO.File]::ReadAllText($path) | ConvertFrom-Json -AsHashtable
            if ($records -isnot [Collections.IDictionary]) { throw 'Invalid licence registry.' }
        }
        return @{ Path = $path; Lock = $lock; Records = $records }
    } catch {
        $lock.Dispose()
        throw
    }
}

function Write-AtomicLicenceFile([string]$Path, [string]$Text) {
    $temp = $Path + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
    try {
        [IO.File]::WriteAllText($temp, $Text)
        [IO.File]::Move($temp, $Path, $true)
    } finally { [IO.File]::Delete($temp) }
}

function Save-LicenceRegistry($Registry) {
    Write-AtomicLicenceFile $Registry.Path (ConvertTo-Json -InputObject $Registry.Records -Depth 4 -Compress)
}

function Add-IssuedLicence($Registry, $Claims) {
    if ($Registry.Records.Contains($Claims.id)) { return }
    $Registry.Records[$Claims.id] = @{
        id = $Claims.id; name = $Claims.name; tier = $Claims.tier; exp = [long]$Claims.exp
        machine = [string]$Claims.machine; paused = $false; revoked = $false; seq = [long]0
    }
    Save-LicenceRegistry $Registry
}
