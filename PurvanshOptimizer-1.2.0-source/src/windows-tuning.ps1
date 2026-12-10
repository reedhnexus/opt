# The caller prepends $request as JSON decoded from Base64. Use values as data only.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

$policy = 'HKLM:\Software\Policies\Microsoft\Windows'
$storage = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy'
$graphics = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
$diagnostics = "$policy\DataCollection"
$privacy = "$policy\AppPrivacy"
$bcd = Join-Path ([Environment]::SystemDirectory) 'bcdedit.exe'
$elevated = ([Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)

function Read-Value($Path, $Name) {
    if (Test-Path -LiteralPath $Path) { (Get-Item -LiteralPath $Path).GetValue($Name) }
}

function Write-Value($Path, $Name, $Value, $Type = 'DWord') {
    if (-not (Test-Path -LiteralPath $Path)) { New-Item -Path $Path -Force | Out-Null }
    New-ItemProperty -LiteralPath $Path -Name $Name -PropertyType $Type -Value $Value -Force | Out-Null
}

function Remove-Value($Path, $Name) {
    if ($null -ne (Read-Value $Path $Name)) {
        Remove-ItemProperty -LiteralPath $Path -Name $Name
    }
}

function Set-Policy($Path, $Name, $Value) {
    if ($request.enabled) {
        Write-Value $Path $Name $Value
    } elseif ((Read-Value $Path $Name) -eq $Value) {
        Remove-Value $Path $Name
    }
}

function Get-HypervisorLaunch {
    if (-not $elevated) { return $null }
    $ErrorActionPreference = 'Continue'
    $result = & $bcd /enum '{current}' 2>&1
    if ($LASTEXITCODE -ne 0) { return $null }
    return [bool]($result -match '^\s*hypervisorlaunchtype\s+Off\s*$')
}

function Get-State {
    $gpuValue = if ($request.exe) { [string](Read-Value $graphics $request.exe) } else { "" }
    $storagePolicy = Read-Value "$policy\StorageSense" "AllowStorageSenseGlobal"
    @{
        elevated = $elevated
        telemetry = ((Read-Value $diagnostics 'AllowTelemetry') -in @(0, 1))
        background = ((Read-Value $privacy 'LetAppsRunInBackground') -eq 2)
        storage = if ($null -eq $storagePolicy) { (Read-Value $storage '01') -eq 1 } else { $storagePolicy -eq 1 }
        storageManaged = $null -ne $storagePolicy
        gpu = ($gpuValue -match '(?:^|;)GpuPreference=1(?:;|$)') -eq $true
        hypervisor = Get-HypervisorLaunch
    }
}

function Get-RemovableApps {
    # Limit debloat to optional inbox apps. All packages are rechecked before removal.
    $optional = [ordered]@{
        'Clipchamp.Clipchamp' = 'Clipchamp'
        'Microsoft.BingNews' = 'Microsoft News'
        'Microsoft.BingWeather' = 'Microsoft Weather'
        'Microsoft.GamingApp' = 'Xbox'
        'Microsoft.GetHelp' = 'Get Help'
        'Microsoft.Getstarted' = 'Get Started'
        'Microsoft.MicrosoftOfficeHub' = 'Microsoft 365'
        'Microsoft.MicrosoftSolitaireCollection' = 'Solitaire Collection'
        'Microsoft.MicrosoftStickyNotes' = 'Sticky Notes'
        'Microsoft.OutlookForWindows' = 'Outlook for Windows'
        'Microsoft.People' = 'Microsoft People'
        'Microsoft.Todos' = 'Microsoft To Do'
        'Microsoft.WindowsFeedbackHub' = 'Feedback Hub'
        'Microsoft.WindowsMaps' = 'Windows Maps'
        'Microsoft.XboxGamingOverlay' = 'Xbox Game Bar'
        'Microsoft.YourPhone' = 'Phone Link'
        'Microsoft.ZuneMusic' = 'Media Player'
        'Microsoft.ZuneVideo' = 'Movies & TV'
        'MSTeams' = 'Microsoft Teams'
    }
    Get-AppxPackage -PackageTypeFilter Main | Where-Object {
        -not $_.NonRemovable -and -not $_.IsFramework -and -not $_.IsResourcePackage -and
            $optional.Contains([string]$_.Name)
    } | ForEach-Object {
        @{ id = $_.PackageFullName; name = $optional[[string]$_.Name] }
    }
}

$result = @{}
try {
    if ($request.operation -eq 'set') {
        if ($request.id -in @('telemetry', 'background', 'hypervisor') -and -not $elevated) {
            throw 'Administrator access is required for this setting.'
        }
        switch ($request.id) {
            'telemetry' {
                # Preserve stricter diagnostic limits if already present.
                if (-not $request.enabled -or (Read-Value $diagnostics 'AllowTelemetry') -ne 0) {
                    Set-Policy $diagnostics 'AllowTelemetry' 1
                }
                if (-not $request.enabled -and (Read-Value $diagnostics 'AllowTelemetry') -eq 0) {
                    Remove-Value $diagnostics 'AllowTelemetry'
                }
                break
            }
            'background' { Set-Policy $privacy 'LetAppsRunInBackground' 2; break }
            'storage' {
                if ($null -ne (Read-Value "$policy\StorageSense" 'AllowStorageSenseGlobal')) {
                    throw 'A Windows policy controls Storage Sense.'
                }
                Write-Value $storage '01' ([int][bool]$request.enabled)
                break
            }
            'gpu' {
                $exe = [string]$request.exe
                if ($exe -notmatch '^[a-z]:[\\/].+\.exe$' -or
                    ($request.enabled -and -not (Test-Path -LiteralPath $exe -PathType Leaf))) {
                    throw 'Choose an existing desktop executable.'
                }
                $existing = [string](Read-Value $graphics $exe)
                $parts = @($existing -split ';' | Where-Object { $_ -and $_ -notmatch '^GpuPreference=' })
                if ($request.enabled) { $parts += 'GpuPreference=1' }
                if ($parts.Count) { Write-Value $graphics $exe (($parts -join ';') + ';') 'String' }
                else { Remove-Value $graphics $exe }
                break
            }
            'hypervisor' {
                if ($null -eq (Get-HypervisorLaunch)) { throw 'The Windows boot configuration could not be read.' }
                $mode = if ($request.enabled) { 'Off' } else { 'Auto' }
                $output = & $bcd /set '{current}' hypervisorlaunchtype $mode 2>&1
                if ($LASTEXITCODE -ne 0) { throw ("BCDEdit: " + ($output -join ' ')) }
                $result.message = 'Boot setting updated. Restart Windows to apply it.'
                break
            }
            default { throw 'Unknown Windows setting.' }
        }
        if (-not $result.message) { $result.message = 'Windows setting updated.' }
    }

    if ($request.operation -in @('apps', 'remove')) {
        $apps = @(Get-RemovableApps)
        if ($request.operation -eq 'remove') {
            $removed = [Collections.Generic.List[string]]::new()
            $failures = [Collections.Generic.List[string]]::new()
            foreach ($id in @($request.packages)) {
                $app = $apps | Where-Object { $_.id -eq $id } | Select-Object -First 1
                if (-not $app) {
                    $failures.Add('A selected package is no longer eligible for removal.')
                    continue
                }
                try {
                    Remove-AppxPackage -Package $app.id | Out-Null
                    $removed.Add($app.name)
                } catch {
                    $failures.Add(('{0}: {1}' -f $app.name, $_.Exception.Message))
                }
            }
            $result.report = "Removed $($removed.Count) of $(@($request.packages).Count) selected apps."
            if ($removed.Count) { $result.report += "`n" + ($removed -join ', ') }
            if ($failures.Count) { $result.report += "`n`n" + ($failures -join "`n") }
            $apps = @(Get-RemovableApps)
        }
        $result.apps = @($apps | Sort-Object { $_.name })
    }
} catch {
    $result.error = $_.Exception.Message
}

if ($request.operation -in @('state', 'set')) {
    try { $result.state = Get-State } catch {
        if (-not $result.error) { $result.error = $_.Exception.Message }
    }
}
ConvertTo-Json -InputObject $result -Compress -Depth 5
