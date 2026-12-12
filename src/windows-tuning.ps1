# The app supplies $request as a JSON object. Use its fields as data.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

$policy = 'HKLM:\Software\Policies\Microsoft\Windows'
$storage = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy'
$graphics = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
$diagnostics = "$policy\DataCollection"
$privacy = "$policy\AppPrivacy"
$gameMode = 'HKCU:\Software\Microsoft\GameBar'
$capture = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'
$personalize = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$maximumState = 'HKCU:\Software\Purvansh Gaming\Adrenaline\Maximum'
$powercfg = Join-Path ([Environment]::SystemDirectory) 'powercfg.exe'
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

function Invoke-PowerCfg {
    $output = & $powercfg @args
    if ($LASTEXITCODE -ne 0) { throw "Windows power configuration failed ($LASTEXITCODE)." }
    return ($output -join "`n")
}

function Find-PowerPlanIds([string] $Output) {
    # GUIDs have the same format on every Windows display language.
    ([regex]::Matches($Output, '(?i)\b[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\b')).Value
}

function Get-ActivePowerPlan {
    $id = Find-PowerPlanIds (Invoke-PowerCfg '/getactivescheme') | Select-Object -First 1
    if (-not $id) { throw 'Could not identify the active Windows power plan.' }
    return $id
}

function Get-MaximumSettings {
    @(
        @{ Id = 'GameMode'; Tweak = 'gameMode'; Path = $gameMode; Name = 'AutoGameModeEnabled'; Value = 1 },
        @{ Id = 'Capture'; Tweak = 'capture'; Path = $capture; Name = 'HistoricalCaptureEnabled'; Value = 0 },
        @{ Id = 'Transparency'; Tweak = 'transparency'; Path = $personalize; Name = 'EnableTransparency'; Value = 0 }
    )
}

function Restore-Maximum($Snapshot) {
    if ($Snapshot.Version -ne 1 -or $null -eq $Snapshot.Previous) {
        throw 'The Maximum settings backup is invalid.'
    }
    $settings = @(Get-MaximumSettings | Where-Object { $null -ne $Snapshot.Previous.PSObject.Properties[$_.Id] })
    foreach ($setting in $settings) {
        $saved = $Snapshot.Previous.PSObject.Properties[$setting.Id]
        if ($null -ne $saved.Value -and $saved.Value -notin @(0, 1)) {
            throw 'The Maximum settings backup is invalid.'
        }
    }
    $priorPlan = [guid]::Empty
    if ($Snapshot.AppliedPower -and -not [guid]::TryParse([string]$Snapshot.PreviousPower, [ref]$priorPlan)) {
        throw 'The saved Windows power plan is invalid.'
    }

    foreach ($setting in $settings) {
        $old = $Snapshot.Previous.PSObject.Properties[$setting.Id].Value
        if ((Read-Value $setting.Path $setting.Name) -eq $setting.Value) {
            if ($null -eq $old) { Remove-Value $setting.Path $setting.Name }
            else { Write-Value $setting.Path $setting.Name ([int]$old) }
        }
    }
    if ($Snapshot.AppliedPower -and (Get-ActivePowerPlan) -eq $Snapshot.AppliedPower) {
        Invoke-PowerCfg '/setactive' ($priorPlan.ToString()) | Out-Null
    }
    Remove-Value $maximumState 'Snapshot'
}

function Set-MaximumProfile([bool] $Enabled, [string[]] $Tweaks) {
    # Serialize this profile across app windows and keep an undo point across restarts.
    $mutex = [Threading.Mutex]::new($false, 'Local\AdrenalineMaximumProfile')
    $locked = $false
    try {
        try { $locked = $mutex.WaitOne(0) }
        catch [Threading.AbandonedMutexException] { $locked = $true }
        if (-not $locked) { throw 'Another Phantom Optimiser window is changing Maximum performance.' }
        $saved = Read-Value $maximumState 'Snapshot'
        if (-not $Enabled) {
            if ($saved) { Restore-Maximum (ConvertFrom-Json -InputObject $saved) }
            return
        }
        if ($saved) { return }

        $target = $null
        $active = $null
        if ($Tweaks -contains 'performancePower') {
            $plans = @(Find-PowerPlanIds (Invoke-PowerCfg '/list'))
            $target = @('e9a42b02-d5df-448d-aa00-03f14749eb61', '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c') |
                Where-Object { $_ -in $plans } | Select-Object -First 1
            $active = Get-ActivePowerPlan
            if ($target -eq $active) { $target = $null }
        }

        $settings = @(Get-MaximumSettings | Where-Object { $_.Tweak -in $Tweaks })
        $previous = @{}
        foreach ($setting in $settings) {
            $old = Read-Value $setting.Path $setting.Name
            if ($null -ne $old -and ($old -isnot [int] -or $old -notin @(0, 1))) {
                throw 'One of the Windows preferences uses an unexpected value. Maximum was left unchanged.'
            }
            $previous[$setting.Id] = $old
        }
        $snapshot = [pscustomobject]@{
            Version = 1
            Previous = [pscustomobject]$previous
            PreviousPower = $active
            AppliedPower = $target
        }
        Write-Value $maximumState 'Snapshot' (ConvertTo-Json -InputObject $snapshot -Compress) 'String'
        try {
            foreach ($setting in $settings) {
                Write-Value $setting.Path $setting.Name $setting.Value
            }
            if ($target) { Invoke-PowerCfg '/setactive' $target | Out-Null }
        } catch {
            $failure = $_.Exception.Message
            try { Restore-Maximum $snapshot }
            catch { throw "$failure Recovery is pending. Move the slider to Balanced to retry." }
            throw $failure
        }
    } finally {
        if ($locked) { $mutex.ReleaseMutex() }
        $mutex.Dispose()
    }
}

function Invoke-MaximumAppRemovals([string[]] $Selected) {
    $installed = @(Get-StoreApps $false)
    $removed = 0
    $failures = @()
    foreach ($app in $installed) {
        if (-not $app.removable -or $app.identity -notin $Selected) { continue }
        try {
            Remove-AppxPackage -Package $app.id | Out-Null
            ++$removed
        } catch {
            $failures += ('{0}: {1}' -f $app.identity, $_.Exception.Message)
        }
    }
    $result.report = "Maximum removed $removed optional app packages from this Windows account."
    if ($failures.Count) {
        $result.report += "`n" + ($failures -join "`n")
        $result.error = 'Windows could not remove some selected apps. See the removal report in Debloat.'
    }
}

function Get-State {
    $gpuValue = if ($request.exe) { [string](Read-Value $graphics $request.exe) } else { "" }
    $storagePolicy = Read-Value "$policy\StorageSense" "AllowStorageSenseGlobal"
    $storageEnabled = (Read-Value $storage '01') -eq 1
    if ($null -ne $storagePolicy) { $storageEnabled = $storagePolicy -eq 1 }
    $hypervisorDisabled = Get-HypervisorLaunch
    @{
        elevated = $elevated
        maximum = [bool](Read-Value $maximumState 'Snapshot')
        gameMode = ((Read-Value $gameMode 'AutoGameModeEnabled') -ne 0)
        capture = ((Read-Value $capture 'HistoricalCaptureEnabled') -eq 0)
        transparency = ((Read-Value $personalize 'EnableTransparency') -eq 0)
        suggestions = ((Read-Value "$policy\CloudContent" 'DisableSoftLanding') -eq 1)
        telemetry = ((Read-Value $diagnostics 'AllowTelemetry') -in @(0, 1))
        background = ((Read-Value $privacy 'LetAppsRunInBackground') -eq 2)
        storage = $storageEnabled
        storageManaged = $null -ne $storagePolicy
        gpu = ($gpuValue -match '(?:^|;)GpuPreference=1(?:;|$)') -eq $true
        hypervisor = $hypervisorDisabled
    }
}

$result = @{}
try {
    if ($request.operation -eq 'maximum') {
        Set-MaximumProfile ([bool]$request.enabled) $request.tweaks
        if ($request.enabled -and $request.optionalRemovals.Count -gt 0) {
            Invoke-MaximumAppRemovals $request.optionalRemovals
        }
    }
    if ($request.operation -eq 'set') {
        if ($request.id -in @('telemetry', 'background', 'hypervisor', 'suggestions') -and -not $elevated) {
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
            'gameMode' { Write-Value $gameMode 'AutoGameModeEnabled' ([int][bool]$request.enabled); break }
            'capture' { Write-Value $capture 'HistoricalCaptureEnabled' ([int](-not $request.enabled)); break }
            'transparency' { Write-Value $personalize 'EnableTransparency' ([int](-not $request.enabled)); break }
            'suggestions' { Set-Policy "$policy\CloudContent" 'DisableSoftLanding' 1; break }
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
        if ($request.id -eq "gameMode" -and $request.enabled) { $result.message = "Windows Game Mode enabled." }
        if (-not $result.message) { $result.message = 'Windows setting updated.' }
    }

    if ($request.operation -eq 'remove') {
        $apps = @()
        $selected = @($request.packages)
        if ($selected -like 'desktop:*') {
            $apps += @(Get-DesktopApps)
        }
        if ($selected -notlike 'desktop:*') {
            $apps += @(Get-StoreApps $false)
        }
        $restartNeeded = $false
        $removed = [Collections.Generic.List[string]]::new()
        $failures = [Collections.Generic.List[string]]::new()
        foreach ($id in @($request.packages)) {
            $app = $apps | Where-Object { $_.id -eq $id -and $_.removable } | Select-Object -First 1
            if (-not $app) {
                $failures.Add('A selected package is no longer eligible for removal.')
                continue
            }
            try {
                if ($app.productCode) {
                    if (Remove-DesktopProduct $app.productCode) { $restartNeeded = $true }
                } else {
                    Remove-AppxPackage -Package $app.id | Out-Null
                }
                $removed.Add($app.name)
            } catch {
                $failures.Add(('{0}: {1}' -f $app.name, $_.Exception.Message))
            }
        }
        $result.report = "Removed $($removed.Count) of $(@($request.packages).Count) selected apps."
        if ($removed.Count) { $result.report += "`n" + ($removed -join ', ') }
        if ($restartNeeded) { $result.report += "`nRestart Windows to finish an MSI removal." }
        if ($failures.Count) { $result.report += "`n`n" + ($failures -join "`n") }
    }
    if ($request.operation -in @('apps', 'remove')) {
        $result.apps = @(Get-InstalledInventory)
    }
} catch {
    $result.error = $_.Exception.Message
}

if ($request.operation -in @('state', 'set', 'maximum')) {
    try { $result.state = Get-State } catch {
        if (-not $result.error) { $result.error = $_.Exception.Message }
    }
}
ConvertTo-Json -InputObject $result -Compress -Depth 5
