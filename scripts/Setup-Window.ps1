#Requires -Version 5.1
<#
.SYNOPSIS
    The installation window that Setup.cmd opens: choose with ticks, then Install.

.DESCRIPTION
    It shows what is installed now and runs Install.ps1 with the choices. The
    texts are in setup-texts.json, in the language of Windows when it is there.

.PARAMETER Language
    Language of the texts, for example "it". Default: the language of Windows.

.PARAMETER NoShow
    Do not show the window. For the tests, which dot-source this script.
#>
param(
    [string]$Language = (Get-UICulture).Name,
    [switch]$NoShow
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ClaudeProfiles.ps1')
if (-not ('DualClaudeDpi' -as [type])) {
    Add-Type 'using System.Runtime.InteropServices; public static class DualClaudeDpi { [DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); }'
}
# Without this Windows stretches the window and the text is blurred.
[void][DualClaudeDpi]::SetProcessDPIAware()
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()

$all = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'setup-texts.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
$codes = @($all.PSObject.Properties.Name)
$code = $codes | Where-Object { $_ -eq $Language } | Select-Object -First 1
if (-not $code) { $code = $codes | Where-Object { $_.Split('-')[0] -eq $Language.Split('-')[0] } | Select-Object -First 1 }
if (-not $code) { $code = 'en' }
$t = $all.$code

$g = [Drawing.Graphics]::FromHwnd([IntPtr]::Zero); $scale = $g.DpiX / 96; $g.Dispose()
function Px([double]$n) { [int][Math]::Round($n * $scale) }
$width = Px 520
$ink = [Drawing.Color]::FromArgb(31, 30, 29)
$quiet = [Drawing.Color]::FromArgb(95, 92, 87)
$font = New-Object Drawing.Font('Segoe UI', 10)
$small = New-Object Drawing.Font('Segoe UI', 9)
$bold = New-Object Drawing.Font('Segoe UI Semibold', 10)

$form = New-Object Windows.Forms.Form
$form.Text = 'Dual Claude'
$form.Font = $font
$form.BackColor = [Drawing.Color]::White
$form.ForeColor = $ink
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false
$form.StartPosition = 'CenterScreen'
$form.AutoScroll = $true

$installer = Join-Path $PSScriptRoot 'Install.ps1'
$body = New-Object Windows.Forms.FlowLayoutPanel
$body.FlowDirection = 'TopDown'
$body.WrapContents = $false
$body.AutoSize = $true
$body.Padding = New-Object Windows.Forms.Padding((Px 24), (Px 18), (Px 24), (Px 22))
$form.Controls.Add($body)

# As big as its content. On a small screen it scrolls instead of hiding the button.
function Set-WindowSize {
    $body.PerformLayout()
    $size = $body.PreferredSize
    $area = [Windows.Forms.Screen]::FromControl($form).WorkingArea
    $max = $area.Height - ($form.Height - $form.ClientSize.Height)
    $w = [Math]::Max($size.Width, $width + $body.Padding.Horizontal)
    if ($size.Height -gt $max) { $w += [Windows.Forms.SystemInformation]::VerticalScrollBarWidth }
    $form.ClientSize = New-Object Drawing.Size($w, [Math]::Min($size.Height, $max))
    if ($form.Bottom -gt $area.Bottom) { $form.Top = [Math]::Max($area.Top, $area.Bottom - $form.Height) }
}

function Add-Text([string]$Text, $Font, $Color, [int]$Top, [int]$Left = 0) {
    $l = New-Object Windows.Forms.Label
    $l.Text = $Text; $l.Font = $Font; $l.ForeColor = $Color; $l.UseMnemonic = $false
    $l.AutoSize = $true
    $l.MaximumSize = New-Object Drawing.Size(($width - $Left), 0)
    $l.Margin = New-Object Windows.Forms.Padding($Left, $Top, 0, 0)
    $body.Controls.Add($l)
    $l
}

[void](Add-Text $t.title (New-Object Drawing.Font('Segoe UI Semibold', 16)) $ink 0)
[void](Add-Text $t.intro $font $quiet (Px 4))
[void](Add-Text $t.account $bold $ink (Px 16))
$list = New-Object Windows.Forms.ComboBox
$list.DropDownStyle = 'DropDownList'
$list.Width = Px 240
$list.Margin = New-Object Windows.Forms.Padding(0, (Px 4), 0, (Px 6))
$list.AccessibleName = $t.account
foreach ($n in 2..9) {
    $have = Get-InstalledProfile $n
    [void]$list.Items.Add($(if ($have) { "$($have.Name)  $([char]0x2713)" } else { "Claude $n" }))
}
$body.Controls.Add($list)

$box = @{}
$note = @{}
foreach ($key in 'frame', 'board', 'others', 'wrong', 'page', 'separate') {
    $c = New-Object Windows.Forms.CheckBox
    $c.Name = $key
    $c.Text = $t.$key
    $c.Font = $bold
    $c.UseMnemonic = $false
    $c.AutoSize = $true
    $c.MaximumSize = New-Object Drawing.Size($width, 0)
    $c.Margin = New-Object Windows.Forms.Padding(0, (Px 10), 0, 0)
    $body.Controls.Add($c)
    $box[$key] = $c
    $note[$key] = Add-Text $t."${key}Note" $small $quiet (Px 1) (Px 19)
}

$go = New-Object Windows.Forms.Button
$go.Name = 'go'
$go.AutoSize = $true
$go.Font = $bold
$go.FlatStyle = 'Flat'
$go.FlatAppearance.BorderSize = 0
$go.BackColor = [Drawing.Color]::FromArgb(63, 92, 184)
$go.ForeColor = [Drawing.Color]::White
$go.Padding = New-Object Windows.Forms.Padding((Px 18), (Px 5), (Px 18), (Px 5))
$go.Margin = New-Object Windows.Forms.Padding(0, (Px 20), 0, 0)
$body.Controls.Add($go)
$form.AcceptButton = $go
$result = Add-Text '' $font $ink (Px 12)
$result.Name = 'result'
$result.Visible = $false

$box.others.Add_CheckedChanged({ if ($box.others.Checked) { $box.board.Checked = $true } })
$box.board.Add_CheckedChanged({ if (-not $box.board.Checked) { $box.others.Checked = $false } })

# Tick what is installed now.
$refresh = {
    $have = Get-InstalledProfile ($list.SelectedIndex + 2)
    $home1 = Join-Path $env:USERPROFILE '.claude'
    $box.frame.Checked = [bool]($have -and $have.Frame)
    $box.separate.Checked = [bool]($have -and $have.SeparateCode)
    $box.others.Checked = Test-Path -LiteralPath (Get-ClaudeBoardSkillDir (Get-OtherAIsDir))
    $box.board.Checked = Test-Path -LiteralPath (Get-ClaudeBoardSkillDir $home1)
    foreach ($pair in @('wrong', 'wrong-once'), @('page', 'reply-as-page')) {
        $state = Get-ClaudeExtraState $home1 $pair[1]
        $c = $box[$pair[0]]
        $c.Checked = $state -ne 'none'
        # Installed by the user, not by this program: only shown.
        $c.Enabled = $state -ne 'user'
        $note[$pair[0]].Text = if ($state -eq 'user') { $t.yours } else { $t."$($pair[0])Note" }
    }
    $go.Text = if ($have) { $t.update } else { $t.install }
}
$list.Add_SelectedIndexChanged({ $result.Visible = $false; & $refresh; Set-WindowSize })
$list.SelectedIndex = 0

$go.Add_Click({
    $number = $list.SelectedIndex + 2
    $have = Get-InstalledProfile $number
    $options = @{ Number = $number; Frame = $box.frame.Checked; SeparateCode = $box.separate.Checked; Board = $box.board.Checked; OtherAIs = $box.others.Checked }
    if ($box.wrong.Enabled) { $options.WrongOnce = $box.wrong.Checked }
    if ($box.page.Enabled) { $options.ReplyAsPage = $box.page.Checked }
    # Keep the choices made earlier on the command line.
    if ($have) { $options.Name = $have.Name; $options.DataDir = $have.DataDir; $options.NoDesktop = $have.NoDesktop }
    $go.Enabled = $false
    $result.ForeColor = $ink
    $result.Text = $t.working
    $result.Visible = $true
    $form.Refresh()
    try {
        $out = @(& $installer @options 3>&1 6>&1)
        $out | ForEach-Object { Write-Host "$_" }
        $name = if ($have) { $have.Name } else { "Claude $number" }
        $text = $(if ($have) { $t.updated } else { $t.installed }).Replace('{name}', $name)
        if ($box.wrong.Enabled -and $box.wrong.Checked -and -not (Test-Python)) { $text += "`n`n" + $t.python }
        $result.Text = $text
        $list.Items[$number - 2] = "$name  $([char]0x2713)"
        $result.Visible = $true
        $go.Text = $t.update
    }
    catch {
        $result.ForeColor = [Drawing.Color]::FromArgb(176, 32, 32)
        $result.Text = $t.failed + "`n" + $_.Exception.Message
        $result.Visible = $true
    }
    $go.Enabled = $true
    Set-WindowSize
    $form.ScrollControlIntoView($result)
})

if (-not $NoShow) { [void]$form.ShowDialog() }
