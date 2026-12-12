function Measure-PackageBytes([string] $Path, [Diagnostics.Stopwatch] $Clock) {
    if (-not $Path -or $Clock.ElapsedMilliseconds -gt 6500) { return $null }
    try {
        $pending = [Collections.Generic.Stack[IO.DirectoryInfo]]::new()
        $pending.Push([IO.DirectoryInfo]::new($Path))
        $total = [long]0
        $entries = 0
        while ($pending.Count) {
            $directory = $pending.Pop()
            if ($directory.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            foreach ($entry in $directory.EnumerateFileSystemInfos()) {
                if (++$entries -gt 35000 -or $Clock.ElapsedMilliseconds -gt 6500) { return $null }
                if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
                if ($entry -is [IO.DirectoryInfo]) { $pending.Push($entry) }
                else { $total += $entry.Length }
            }
        }
        return $total
    } catch { return $null }
}

function Get-AppEffects {
    @{
        'Microsoft.WindowsStore' = 'Provides Store downloads and updates.'
        'Microsoft.DesktopAppInstaller' = 'Provides App Installer and the winget package manager.'
        'Microsoft.Windows.ShellExperienceHost' = 'Provides Windows shell interface components.'
        'Microsoft.Windows.StartMenuExperienceHost' = 'Provides the Windows Start menu.'
        'Microsoft.SecHealthUI' = 'Provides the Windows Security interface.'
        'Microsoft.GamingApp' = 'Removes the Xbox library and Game Pass launcher.'
        'Microsoft.XboxGamingOverlay' = 'Removes the Game Bar overlay and its capture shortcuts.'
        'Microsoft.YourPhone' = 'Stops Phone Link calls, notifications and device syncing.'
        'Microsoft.OutlookForWindows' = 'Removes the Outlook client and its local app data.'
        'Microsoft.MicrosoftStickyNotes' = 'Removes Sticky Notes. Unsynced notes may be lost.'
        'Microsoft.Windows.Photos' = 'Removes Photos as an available image viewer.'
        'Microsoft.WindowsCalculator' = 'Removes Windows Calculator.'
        'Microsoft.WindowsTerminal' = 'Removes Windows Terminal and its app data.'
        'Clipchamp.Clipchamp' = 'Removes the Clipchamp editor. Local or unsynced projects may be lost.'
    }
}

function Get-StoreApps([bool] $IncludeSize) {
    $effects = Get-AppEffects
    $startNames = @{}
    if ($IncludeSize) {
        try {
            Get-StartApps | ForEach-Object {
                $family = ([string]$_.AppID).Split('!')[0]
                if ($_.AppID -like '*!*' -and $_.Name -and -not $startNames.ContainsKey($family)) {
                    $startNames[$family] = $_.Name
                }
            }
        } catch { }
    }
    $clock = [Diagnostics.Stopwatch]::StartNew()
    Get-AppxPackage -PackageTypeFilter Main,Framework,Resource | ForEach-Object {
        $package = $_
        $id = [string]$package.PackageFullName
        if (-not $id) { return }
        $identity = [string]$package.Name
        $name = $startNames[[string]$package.PackageFamilyName]
        if (-not $name) { $name = $identity }
        $protected = $package.NonRemovable -or $package.IsFramework -or $package.IsResourcePackage -or
            $package.SignatureKind -eq 'System' -or
            $identity -in @('Microsoft.WindowsStore', 'Microsoft.StorePurchaseApp',
                'Microsoft.DesktopAppInstaller', 'Microsoft.SecHealthUI', 'Microsoft.AAD.BrokerPlugin',
                'Microsoft.AccountsControl', 'Microsoft.Windows.CloudExperienceHost',
                'Microsoft.Windows.ShellExperienceHost', 'Microsoft.Windows.StartMenuExperienceHost',
                'Microsoft.GamingServices')
        $effect = $effects[$identity]
        if (-not $effect) {
            $effect = if ($protected) { 'Protected package or shared dependency.' }
                else { 'Removes this app for this Windows account. Local data, integrations or file associations may be affected.' }
        }
        $kind = 'Store / MSIX'
        if ($protected) { $kind = 'Protected' }
        $bytes = $null
        if ($IncludeSize) {
            $bytes = Measure-PackageBytes -Path ($package.InstallLocation) -Clock $clock
        }
        @{
            id = $id
            identity = $identity
            name = $name
            publisher = [string]$package.Publisher
            kind = $kind
            bytes = $bytes
            version = [string]($package.Version)
            effect = $effect
            removable = -not $protected
        }
    }
}

function Get-DesktopApps {
    $seen = @{}
    $path = 'Software\Microsoft\Windows\CurrentVersion\Uninstall'
    foreach ($hive in 'CurrentUser', 'LocalMachine') {
        foreach ($view in 'Registry64', 'Registry32') {
            $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey($hive, $view)
            try {
                $branch = $base.OpenSubKey($path)
                if (-not $branch) { continue }
                try {
                    foreach ($key in $branch.GetSubKeyNames()) {
                        $item = $branch.OpenSubKey($key)
                        if (-not $item) { continue }
                        try {
                            $name = [string]$item.GetValue('DisplayName')
                            if (-not $name -or $item.GetValue('SystemComponent') -eq 1 -or
                                $item.GetValue('ParentKeyName') -or $item.GetValue('ReleaseType') -in @('Update', 'Security Update', 'Hotfix')) { continue }
                            $version = [string]$item.GetValue('DisplayVersion')
                            $publisher = [string]$item.GetValue('Publisher')
                            $fingerprint = "$name|$version|$publisher"
                            if ($seen.ContainsKey($fingerprint)) { continue }
                            $seen[$fingerprint] = $true
                            $size = $item.GetValue('EstimatedSize')
                            $blocked = $item.GetValue('NoRemove') -eq 1 -or
                                (-not $item.GetValue('UninstallString') -and -not $item.GetValue('QuietUninstallString'))
                            $msi = -not $blocked -and $hive -eq 'LocalMachine' -and
                                $name -notin @('Phantom Optimiser', 'Adrenaline', 'Purvansh Optimizer') -and $item.GetValue('WindowsInstaller') -eq 1 -and
                                $key -match '^\{[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\}$'
                            $kind = 'Desktop'
                            $productCode = $null
                            $bytes = $null
                            $effect = "The app's Windows uninstaller controls removal. Local data, shortcuts and associations may be affected."
                            if ($blocked) {
                                $kind = 'Protected'
                                $effect = 'The installer did not register a supported removal option.'
                            } elseif ($msi) {
                                $kind = 'Desktop MSI'
                                $productCode = $key
                            } else {
                                $effect = 'This desktop app has no supported in-app uninstall method.'
                            }
                            if (($size -is [int] -or $size -is [long]) -and $size -gt 0) {
                                $bytes = [long]$size * 1024
                            }
                            @{
                                id = "desktop:${hive}:${view}:$key"
                                name = $name
                                publisher = $publisher
                                kind = $kind
                                bytes = $bytes
                                version = $version
                                effect = $effect
                                removable = $msi
                                productCode = $productCode
                            }
                        } finally { $item.Dispose() }
                    }
                } finally { $branch.Dispose() }
            } finally { $base.Dispose() }
        }
    }
}

function Get-InstalledInventory {
    $desktop = @()
    $store = @()
    $errors = @()
    try { $desktop = @(Get-DesktopApps) }
    catch { $errors += 'Desktop app discovery failed: ' + $_.Exception.Message }
    try { $store = @(Get-StoreApps $true) }
    catch { $errors += 'Store package discovery failed: ' + $_.Exception.Message }
    if ($errors.Count) { $result.error = $errors -join "`n" }
    $desktop + $store | Sort-Object { $_.name }
}

function Remove-DesktopProduct([string] $ProductCode) {
    if ($ProductCode -notmatch '^\{[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\}$') {
        throw 'Invalid Windows Installer product identifier.'
    }
    $installer = Join-Path ([Environment]::SystemDirectory) 'msiexec.exe'
    $process = Start-Process -FilePath $installer -ArgumentList @('/x', $ProductCode, '/norestart') -Wait -PassThru
    switch ($process.ExitCode) {
        0 { return $false }
        3010 { return $true }
        1602 { throw 'Uninstallation was cancelled.' }
        default { throw "Windows Installer returned error $($process.ExitCode)." }
    }
}
