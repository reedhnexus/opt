#Requires -Version 7.4
$ErrorActionPreference = 'Stop'
$issuerTool = Join-Path $PSScriptRoot 'keygen.ps1'
$publicHeader = Join-Path $PSScriptRoot '../src/license_pubkey.h'
. (Join-Path $PSScriptRoot 'licence-registry.ps1')

function Get-IssuerPath {
    $path = $env:PVOP_PRIVATE_KEY
    if (-not $path) { $path = Join-Path $env:LOCALAPPDATA 'PurvanshOptimizer/issuer.pem' }
    if (-not (Test-Path -LiteralPath $publicHeader -PathType Leaf)) {
        throw 'Put this tools folder inside your extracted Phantom Optimiser source beside the src folder.'
    }
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw 'Existing issuer.pem was not found. Check the saved location or set PVOP_PRIVATE_KEY.'
    }
    return $path
}

function New-CustomerMessage([string]$Token) {
    $payload = $Token.Split('.')[1].Replace('-', '+').Replace('_', '/')
    $payload = $payload.PadRight($payload.Length + (4 - $payload.Length % 4) % 4, '=')
    $claims = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($payload)) | ConvertFrom-Json
    $expiry = Get-LicenceExpiryLabel $claims.exp
    @"
Hi $($claims.name),

Thanks for choosing Phantom Optimiser! Here is your $($claims.tier) licence.

Licence ID
$($claims.id)

Licence key
$Token

Expiry
$expiry

Open Phantom Optimiser, go to Licence, choose Enter licence code, and paste your key.

Phantom Optimiser
"@
}

if (-not $IsWindows) { throw 'The Phantom Optimiser Licensing Center requires Windows.' }
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()

$form = [Windows.Forms.Form]::new()
$form.Text = 'Phantom Optimiser Licensing Center'
$form.ClientSize = [Drawing.Size]::new(664, 600)
$form.MinimumSize = [Drawing.Size]::new(680, 640)
$form.StartPosition = [Windows.Forms.FormStartPosition]::CenterScreen
$form.Font = [Drawing.Font]::new('Segoe UI', 10)
$form.BackColor = [Drawing.Color]::FromArgb(248, 247, 245)

function Add-Label($Text, $X, $Y, $Width, $Height = 24) {
    $label = [Windows.Forms.Label]::new()
    $label.Text = $Text
    $label.Location = [Drawing.Point]::new($X, $Y)
    $label.Size = [Drawing.Size]::new($Width, $Height)
    $form.Controls.Add($label)
    return $label
}

function Add-Button($Text, $X, $Y, $Width) {
    $button = [Windows.Forms.Button]::new()
    $button.Text = $Text
    $button.Location = [Drawing.Point]::new($X, $Y)
    $button.Size = [Drawing.Size]::new($Width, 37)
    $form.Controls.Add($button)
    return $button
}

function Add-TextBox($X, $Y, $Width) {
    $box = [Windows.Forms.TextBox]::new()
    $box.Location = [Drawing.Point]::new($X, $Y)
    $box.Width = $Width
    $form.Controls.Add($box)
    return $box
}

$title = Add-Label 'Phantom Optimiser Licensing Center' 24 19 600 44
$title.Font = [Drawing.Font]::new('Segoe UI', 20, [Drawing.FontStyle]::Bold)
$null = Add-Label 'Issue licences with your existing issuer key.' 26 65 604
$null = Add-Label 'Customer name' 26 105 292
$null = Add-Label 'Validity' 362 105 268
$name = Add-TextBox 26 130 309
$name.MaxLength = 64
$validity = Add-TextBox 362 130 274
$validity.Text = '30d'
$null = Add-Label 'Examples: 1m, 30d, 1mon, 1y, L for lifetime' 362 161 274 30

$generate = Add-Button 'Generate licence' 26 194 143
$generate.BackColor = [Drawing.Color]::FromArgb(42, 36, 33)
$generate.ForeColor = [Drawing.Color]::White
$generate.FlatStyle = [Windows.Forms.FlatStyle]::Flat
$form.AcceptButton = $generate
$check = Add-Button 'Check issuer' 180 194 132
$sync = Add-Button 'Sync public header' 322 194 153
$tools = Add-Button 'Licence tools' 485 194 151

$null = Add-Label 'Customer message' 26 250 607
$message = Add-TextBox 26 279 610
$message.Multiline = $true
$message.ReadOnly = $true
$message.ScrollBars = [Windows.Forms.ScrollBars]::Vertical
$message.Height = 191
$message.BackColor = [Drawing.Color]::White
$message.Anchor = 'Top, Bottom, Left, Right'

$copyMessage = Add-Button 'Copy message' 26 482 142
$copyToken = Add-Button 'Copy key' 179 482 115
$copyMessage.Anchor = 'Bottom, Left'
$copyToken.Anchor = 'Bottom, Left'
$copyMessage.Enabled = $false
$copyToken.Enabled = $false

$status = Add-Label 'Check the issuer or generate a licence to begin.' 26 532 610 58
$status.Anchor = 'Bottom, Left, Right'
$state = @{ Token = '' }

$check.Add_Click({
    try {
        $status.Text = & $issuerTool -Action check -KeyPath (Get-IssuerPath)
    } catch {
        $status.Text = $_.Exception.Message
    }
})

$sync.Add_Click({
    try {
        & $issuerTool -Action public -KeyPath (Get-IssuerPath)
        $status.Text = 'Updated src\license_pubkey.h. Commit that file and rebuild the Windows installer.'
    } catch {
        $status.Text = $_.Exception.Message
    }
})

$generate.Add_Click({
    $state.Token = ''
    $message.Clear()
    $copyMessage.Enabled = $false
    $copyToken.Enabled = $false
    try {
        $token = & $issuerTool -Action issue -KeyPath (Get-IssuerPath) -Name $name.Text -Validity $validity.Text
        $message.Text = New-CustomerMessage $token
        $state.Token = $token
        $copyMessage.Enabled = $true
        $copyToken.Enabled = $true
        try {
            [Windows.Forms.Clipboard]::SetText($message.Text)
            $status.Text = 'Licence generated and customer message copied.'
        } catch {
            $status.Text = 'Licence generated. Select Copy message to try the clipboard again.'
        }
    } catch {
        $status.Text = $_.Exception.Message
    }
})

$copyMessage.Add_Click({
    try {
        [Windows.Forms.Clipboard]::SetText($message.Text)
        $status.Text = 'Customer message copied.'
    } catch { $status.Text = 'Clipboard unavailable. Select the message and copy it manually.' }
})

$copyToken.Add_Click({
    try {
        [Windows.Forms.Clipboard]::SetText($state.Token)
        $status.Text = 'Licence key copied.'
    } catch { $status.Text = 'Clipboard unavailable. Copy the PVOP1 key from the message.' }
})

$tools.Add_Click({
    try { $issuerPath = Get-IssuerPath }
    catch { $status.Text = $_.Exception.Message; return }
    $dialog = [Windows.Forms.Form]::new()
    $dialog.Text = 'Licence tools'
    $dialog.ClientSize = [Drawing.Size]::new(610, 355)
    $dialog.StartPosition = 'CenterParent'
    $dialog.Font = $form.Font
    $dialog.FormBorderStyle = 'FixedDialog'
    $dialog.MaximizeBox = $false
    $dialog.MinimizeBox = $false
    $label = [Windows.Forms.Label]::new()
    $label.Text = 'Customer name'
    $label.SetBounds(16, 13, 340, 23)
    $customer = [Windows.Forms.TextBox]::new()
    $customer.SetBounds(16, 38, 352, 26)
    $customer.MaxLength = 64
    $find = [Windows.Forms.Button]::new()
    $find.Text = 'Find licences'
    $find.SetBounds(376, 34, 120, 33)
    $dialog.AcceptButton = $find
    $showPaused = [Windows.Forms.CheckBox]::new()
    $showPaused.SetBounds(16, 72, 155, 25)
    $showPaused.Text = 'Show paused'
    $import = [Windows.Forms.Button]::new()
    $import.Text = 'Import copied key'
    $import.SetBounds(448, 68, 145, 31)

    $licenceList = [Windows.Forms.ListView]::new()
    $licenceList.SetBounds(16, 104, 577, 141)
    $licenceList.View = 'Details'
    $licenceList.FullRowSelect = $true
    $licenceList.MultiSelect = $false
    $licenceList.HideSelection = $false
    [void]$licenceList.Columns.Add('Plan', 95)
    [void]$licenceList.Columns.Add('Expires', 186)
    [void]$licenceList.Columns.Add('Licence ID', 290)
    $update = [Windows.Forms.Button]::new()
    $update.Text = 'Revoke licence'
    $update.SetBounds(16, 254, 145, 35)
    $update.Enabled = $false
    $publish = [Windows.Forms.Button]::new()
    $publish.Text = 'Publish list'
    $publish.SetBounds(171, 254, 135, 35)
    $hint = [Windows.Forms.Label]::new()
    $hint.SetBounds(16, 301, 577, 44)
    $hint.Text = 'Search by the name used when issuing the licence.'
    $dialog.Controls.AddRange(@($label, $customer, $find, $showPaused, $import, $licenceList, $update, $publish, $hint))

    $expiryLabel = ${function:Get-LicenceExpiryLabel}
    $refresh = {
        $licenceList.Items.Clear()
        try {
            $records = @(& $issuerTool -Action list -KeyPath $issuerPath -Name $customer.Text -Paused:$showPaused.Checked)
            foreach ($record in $records) {
                $row = [Windows.Forms.ListViewItem]::new([string]$record.tier)
                [void]$row.SubItems.Add((& $expiryLabel $record.exp))
                [void]$row.SubItems.Add([string]$record.id)
                $row.Tag = $record
                [void]$licenceList.Items.Add($row)
            }
            $hint.Text = if ($records.Count) { 'Select a licence from the results.' }
                else { 'No matching licences found. Use Import copied key for licences issued before this version.' }
        } catch { $hint.Text = $_.Exception.Message }
    }.GetNewClosure()
    $find.Add_Click({ & $refresh }.GetNewClosure())
    $customer.Add_TextChanged({
        $licenceList.Items.Clear()
        $hint.Text = 'Select Find licences to search this name.'
    }.GetNewClosure())
    $licenceList.Add_SelectedIndexChanged({
        $update.Enabled = $licenceList.SelectedItems.Count -eq 1
    }.GetNewClosure())
    $showPaused.Add_CheckedChanged({
        $licenceList.Items.Clear()
        if ($customer.Text.Trim()) { & $refresh }
    }.GetNewClosure())
    $import.Add_Click({
        try {
            $customer.Text = & $issuerTool -Action import -KeyPath $issuerPath -LicenceText ([Windows.Forms.Clipboard]::GetText())
            & $refresh
        } catch { $hint.Text = $_.Exception.Message }
    }.GetNewClosure())
    $publish.Add_Click({
        try {
            $path = & $issuerTool -Action publish -KeyPath $issuerPath
            $hint.Text = "Signed revocation list written to $path"
        } catch { $hint.Text = $_.Exception.Message }
    }.GetNewClosure())
    $update.Add_Click({
        if ($licenceList.SelectedItems.Count -ne 1) { return }
        $record = $licenceList.SelectedItems[0].Tag
        $answer = [Windows.Forms.MessageBox]::Show($dialog,
            "Revoke this licence permanently? Supported clients lock it when they receive the updated list.",
            'Revoke licence', 'YesNo', 'Warning', 'Button2')
        if ($answer -ne 'Yes') { return }
        try {
            $path = & $issuerTool -Action revoke -KeyPath $issuerPath -LicenceId $record.id
            & $refresh
            $hint.Text = "Licence revoked. Signed revocation list written to $path"
        } catch { $hint.Text = $_.Exception.Message }
    }.GetNewClosure())
    [void]$dialog.ShowDialog($form)
    $dialog.Dispose()
})

[void]$form.ShowDialog()
$form.Dispose()
