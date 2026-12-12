#Requires -Version 7.4
$ErrorActionPreference = 'Stop'
$issuerTool = Join-Path $PSScriptRoot 'keygen.ps1'
$publicHeader = Join-Path $PSScriptRoot '../src/license_pubkey.h'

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
    $expiry = if ($claims.exp -eq 0) { 'Lifetime' } else {
        [DateTimeOffset]::FromUnixTimeSeconds($claims.exp).ToString(
            "yyyy-MM-dd HH:mm:ss 'UTC'", [Globalization.CultureInfo]::InvariantCulture)
    }
    @"
Hi $($claims.name),

Thanks for choosing Phantom Optimiser! Here is your $($claims.tier) licence.

Licence ID
$($claims.id)

Licence key
$Token

Expiry
$expiry

Open Phantom Optimiser, go to Licence, paste your key, and select Activate licence.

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
    $dialog.ClientSize = [Drawing.Size]::new(490, 305)
    $dialog.StartPosition = 'CenterParent'
    $dialog.Font = $form.Font
    $dialog.FormBorderStyle = 'FixedDialog'
    $dialog.MaximizeBox = $false
    $dialog.MinimizeBox = $false
    $label = [Windows.Forms.Label]::new()
    $label.Text = 'Licence ID'
    $label.SetBounds(16, 14, 450, 23)
    $idBox = [Windows.Forms.TextBox]::new()
    $idBox.SetBounds(16, 38, 455, 26)
    $out = [Windows.Forms.TextBox]::new()
    $out.Multiline = $true
    $out.ReadOnly = $true
    $out.SetBounds(16, 116, 455, 100)
    $hint = [Windows.Forms.Label]::new()
    $hint.SetBounds(16, 224, 455, 68)
    $hint.Text = 'The customer imports the generated code under Licence > Licence status update.'
    $dialog.Controls.AddRange(@($label, $idBox, $out, $hint))

    $updateStatus = {
        param([string]$Action)
        $out.Clear()
        try {
            $code = & $issuerTool -Action $Action -KeyPath $issuerPath -LicenceId $idBox.Text
            $out.Text = $code
            try {
                [Windows.Forms.Clipboard]::SetText($code)
                $hint.Text = 'Code copied. Ask the customer to import it from their Licence page.'
            } catch { $hint.Text = 'Code generated. Copy it from the box above.' }
        } catch { $hint.Text = $_.Exception.Message }
    }.GetNewClosure()

    $pauseButton = [Windows.Forms.Button]::new()
    $pauseButton.Text = 'Pause licence'
    $pauseButton.SetBounds(16, 72, 142, 35)
    $pauseButton.Add_Click({ & $updateStatus 'pause' }.GetNewClosure())
    $resumeButton = [Windows.Forms.Button]::new()
    $resumeButton.Text = 'Resume licence'
    $resumeButton.SetBounds(168, 72, 144, 35)
    $resumeButton.Add_Click({ & $updateStatus 'resume' }.GetNewClosure())
    $dialog.Controls.AddRange(@($pauseButton, $resumeButton))
    [void]$dialog.ShowDialog($form)
    $dialog.Dispose()
})

[void]$form.ShowDialog()
$form.Dispose()
