#Requires -Version 5.1
<#
.SYNOPSIS
    The window for the accounts: add, open, change and remove them.

.DESCRIPTION
    Setup.cmd opens it, and later the "Dual Claude" shortcut. It shows what is
    installed now and runs Install.ps1 with the choices made with the ticks. The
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
. (Join-Path $PSScriptRoot 'Texts.ps1')
if (-not ('DualClaudeDpi' -as [type])) {
    Add-Type 'using System.Runtime.InteropServices; public static class DualClaudeDpi { [DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); }'
}
# Without this Windows stretches the window and the text is blurred.
[void][DualClaudeDpi]::SetProcessDPIAware()
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()

$t = Get-WindowText $Language

$g = [Drawing.Graphics]::FromHwnd([IntPtr]::Zero); $scale = $g.DpiX / 96; $g.Dispose()
function Px([double]$n) { [int][Math]::Round($n * $scale) }
$width = Px 720
$half = Px 344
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

function Add-Text([string]$Text, $Font, $Color, [int]$Top, [int]$Left = 0, $To = $body, [int]$Wide = $width) {
    $l = New-Object Windows.Forms.Label
    $l.Text = $Text; $l.Font = $Font; $l.ForeColor = $Color; $l.UseMnemonic = $false
    $l.AutoSize = $true
    $l.MaximumSize = New-Object Drawing.Size(($Wide - $Left), 0)
    $l.Margin = New-Object Windows.Forms.Padding($Left, $Top, 0, 0)
    $To.Controls.Add($l)
    $l
}

[void](Add-Text $t.title (New-Object Drawing.Font('Segoe UI Semibold', 16)) $ink 0)
[void](Add-Text $t.intro $font $quiet (Px 4))
[void](Add-Text $t.account $bold $ink (Px 16))
$bar = New-Object Windows.Forms.FlowLayoutPanel
$bar.AutoSize = $true
$bar.WrapContents = $true
$bar.MaximumSize = New-Object Drawing.Size($width, 0)
$bar.Margin = New-Object Windows.Forms.Padding(0, (Px 4), 0, (Px 8))
$body.Controls.Add($bar)
$list = New-Object Windows.Forms.ComboBox
$list.DropDownStyle = 'DropDownList'
$list.Width = Px 210
$list.Margin = New-Object Windows.Forms.Padding(0, (Px 2), (Px 10), 0)
$list.AccessibleName = $t.account
$list.Name = 'list'
$slots = @(2..9 | ForEach-Object { @{ App = 'Claude'; Number = $_ } }) + @(2..4 | ForEach-Object { @{ App = 'ChatGPT'; Number = $_ } })
foreach ($slot in $slots) {
    $have = Get-InstalledProfile $slot.Number $slot.App
    [void]$list.Items.Add($(if ($have) { "$($have.Name)  $([char]0x2713)" } else { "$($slot.App) $($slot.Number)" }))
}
$bar.Controls.Add($list)

function Add-Button([string]$Name, [string]$Text, $To) {
    $b = New-Object Windows.Forms.Button
    $b.Name = $Name; $b.Text = $Text; $b.AutoSize = $true; $b.UseMnemonic = $false
    $b.FlatStyle = 'Flat'
    $b.FlatAppearance.BorderColor = [Drawing.Color]::FromArgb(207, 202, 193)
    $b.Padding = New-Object Windows.Forms.Padding((Px 6), (Px 1), (Px 6), (Px 1))
    $b.Margin = New-Object Windows.Forms.Padding(0, 0, (Px 8), (Px 4))
    $To.Controls.Add($b)
    $b
}
$open = Add-Button 'open' $t.open $bar
$login = Add-Button 'login' $t.login $bar
$chats = Add-Button 'chats' $t.chats $bar
$remove = Add-Button 'remove' $t.remove $bar

$grid = New-Object Windows.Forms.TableLayoutPanel
$grid.AutoSize = $true
$grid.ColumnCount = 2
$grid.Margin = New-Object Windows.Forms.Padding(0)
$body.Controls.Add($grid)
$box = @{}
$note = @{}
$place = 0
foreach ($key in 'frame', 'board', 'keep', 'news', 'separate', 'others', 'pills', 'wrong', 'page') {
    $cell = New-Object Windows.Forms.FlowLayoutPanel
    $cell.FlowDirection = 'TopDown'; $cell.WrapContents = $false; $cell.AutoSize = $true
    $cell.Margin = New-Object Windows.Forms.Padding(0, (Px 8), (Px 28), 0)
    $grid.Controls.Add($cell, ($place % 2), [Math]::Floor($place / 2))
    $place++
    $c = New-Object Windows.Forms.CheckBox
    $c.Name = $key
    $c.Text = $t.$key
    $c.Font = $bold
    $c.UseMnemonic = $false
    $c.AutoSize = $true
    $c.MaximumSize = New-Object Drawing.Size($half, 0)
    $c.Margin = New-Object Windows.Forms.Padding(0)
    $cell.Controls.Add($c)
    $box[$key] = $c
    $note[$key] = Add-Text $t."${key}Note" $small $quiet (Px 1) (Px 19) $cell $half
}

$where = New-Object Windows.Forms.FlowLayoutPanel
$where.AutoSize = $true
$where.Margin = New-Object Windows.Forms.Padding(0, (Px 14), 0, 0)
$body.Controls.Add($where)
$folderLabel = Add-Text '' $small $quiet (Px 7) 0 $where (Px 520)
$folderLabel.Margin = New-Object Windows.Forms.Padding(0, (Px 7), (Px 10), 0)
$folder = Add-Button 'folder' $t.folder $where

$end = New-Object Windows.Forms.FlowLayoutPanel
$end.AutoSize = $true
$end.Margin = New-Object Windows.Forms.Padding(0, (Px 14), 0, 0)
$body.Controls.Add($end)
$go = New-Object Windows.Forms.Button
$go.Name = 'go'
$go.AutoSize = $true
$go.Font = $bold
$go.FlatStyle = 'Flat'
$go.FlatAppearance.BorderSize = 0
$go.BackColor = [Drawing.Color]::FromArgb(63, 92, 184)
$go.ForeColor = [Drawing.Color]::White
$go.Padding = New-Object Windows.Forms.Padding((Px 18), (Px 5), (Px 18), (Px 5))
$go.Margin = New-Object Windows.Forms.Padding(0)
$end.Controls.Add($go)
$form.AcceptButton = $go
$result = Add-Text '' $font $ink (Px 12)
$result.Name = 'result'
$result.Visible = $false

$setup = @{ BoardDir = $null; Sure = $false }
function Show-Result([string]$Text, [bool]$Bad) {
    $result.ForeColor = if ($Bad) { [Drawing.Color]::FromArgb(176, 32, 32) } else { $ink }
    $result.Text = $Text
    $result.Visible = [bool]$Text
}
function Get-Slot { $slots[$list.SelectedIndex] }

$box.others.Add_CheckedChanged({ if ($box.others.Checked) { $box.board.Checked = $true } })
$box.news.Add_CheckedChanged({ if ($box.news.Checked) { $box.board.Checked = $true } })
$box.board.Add_CheckedChanged({ if (-not $box.board.Checked) { $box.others.Checked = $false; $box.news.Checked = $false }; $where.Visible = $box.board.Checked; if ($form.Visible) { Set-WindowSize } })

# Tick what is installed now.
$refresh = {
    $slot = Get-Slot
    $have = Get-InstalledProfile $slot.Number $slot.App
    $claude = $slot.App -eq 'Claude'
    $home1 = Join-Path $env:USERPROFILE '.claude'
    $box.frame.Checked = [bool]($have -and $have.Frame)
    $box.keep.Checked = [bool]($have -and $have.KeepOpen)
    $box.separate.Checked = [bool]($have -and $have.SeparateCode)
    $box.separate.Enabled = $claude
    $box.board.Checked = Test-Path -LiteralPath (Get-ClaudeBoardSkillDir $home1)
    $box.others.Checked = Test-Path -LiteralPath (Get-ClaudeBoardSkillDir (Get-OtherAIsDir))
    $settings = Join-Path $home1 'settings.json'
    $box.news.Checked = (Test-Path -LiteralPath $settings) -and [IO.File]::ReadAllText($settings).Contains('Get-BoardNews.ps1')
    foreach ($pair in @('wrong', 'wrong-once'), @('page', 'reply-as-page'), @('pills', 'background-pills')) {
        $state = Get-ClaudeExtraState $home1 $pair[1]
        $c = $box[$pair[0]]
        $c.Checked = $state -ne 'none'
        # Installed by the user, not by this program: only shown.
        $c.Enabled = $state -ne 'user'
        $note[$pair[0]].Text = if ($state -eq 'user') { $t.yours } else { $t."$($pair[0])Note" }
    }
    $setup.BoardDir = $null
    $setup.Sure = $false
    $remove.Text = $t.remove
    $folderLabel.Text = "$($t.boardIn) $(Get-ClaudeBoardDir)"
    $where.Visible = $box.board.Checked
    foreach ($b in $open, $remove) { $b.Visible = [bool]$have }
    foreach ($b in $login, $chats) { $b.Visible = [bool]($have -and $claude) }
    $go.Text = if ($have) { $t.update } else { $t.install }
}
$list.Add_SelectedIndexChanged({ $result.Visible = $false; & $refresh; Set-WindowSize })
$list.SelectedIndex = 0

function Start-Launcher([string]$Suffix) {
    $slot = Get-Slot
    $have = Get-InstalledProfile $slot.Number $slot.App
    if ($have) { Start-Process -FilePath (Join-Path $env:WINDIR 'System32\wscript.exe') -ArgumentList "`"$(Join-Path (Get-ClaudeInstallDir) "$($have.Name)$Suffix.vbs")`"" }
}
$open.Add_Click({ Start-Launcher '' })
$login.Add_Click({ Start-Launcher ' - Login'; Show-Result $t.loginHelp $false; Set-WindowSize })
$chats.Add_Click({
    try {
        $n = @(& (Join-Path $PSScriptRoot 'Copy-ClaudeCodeChats.ps1') -From 1 -To (Get-Slot).Number 6>$null)[-1]
        Show-Result $t.chatsDone.Replace('{n}', "$n") $false
    }
    catch { Show-Result "$($t.failed)`n$($_.Exception.Message)" $true }
    Set-WindowSize
})
$folder.Add_Click({
    $d = New-Object Windows.Forms.FolderBrowserDialog
    $d.Description = $t.folderHelp
    $d.SelectedPath = Get-ClaudeBoardDir
    if ($d.ShowDialog($form) -eq 'OK') { $setup.BoardDir = $d.SelectedPath; $folderLabel.Text = "$($t.boardIn) $($d.SelectedPath)" }
    $d.Dispose()
})
$remove.Add_Click({
    # The second click removes: no box that a hurried person clicks away.
    if (-not $setup.Sure) { $setup.Sure = $true; $remove.Text = $t.removeSure; Show-Result $t.removeHelp $false; Set-WindowSize; return }
    try {
        $slot = Get-Slot
        $have = Get-InstalledProfile $slot.Number $slot.App
        & (Join-Path $PSScriptRoot 'Uninstall.ps1') -Number $slot.Number -App $slot.App -Name $have.Name -DataDir $have.DataDir 6>$null
        $list.Items[$list.SelectedIndex] = "$($slot.App) $($slot.Number)"
        & $refresh
        Show-Result $t.removed $false
        # The last account: the installed scripts are gone too.
        $go.Enabled = Test-Path -LiteralPath $installer
    }
    catch { Show-Result "$($t.failed)`n$($_.Exception.Message)" $true }
    Set-WindowSize
})

$go.Add_Click({
    $slot = Get-Slot
    $have = Get-InstalledProfile $slot.Number $slot.App
    $options = @{ Number = $slot.Number; App = $slot.App; Frame = $box.frame.Checked; KeepOpen = $box.keep.Checked; Board = $box.board.Checked; BoardNews = $box.news.Checked; OtherAIs = $box.others.Checked }
    if ($slot.App -eq 'Claude') { $options.SeparateCode = $box.separate.Checked }
    if ($box.wrong.Enabled) { $options.WrongOnce = $box.wrong.Checked }
    if ($box.page.Enabled) { $options.ReplyAsPage = $box.page.Checked }
    if ($box.pills.Enabled) { $options.BackgroundPills = $box.pills.Checked }
    if ($setup.BoardDir -and $box.board.Checked) { $options.BoardDir = $setup.BoardDir }
    # Keep the choices made earlier on the command line.
    if ($have) { $options.Name = $have.Name; $options.DataDir = $have.DataDir; $options.NoDesktop = $have.NoDesktop }
    $go.Enabled = $false
    Show-Result $t.working $false
    $form.Refresh()
    try {
        $out = @(& $installer @options 3>&1 6>&1)
        $out | ForEach-Object { Write-Host "$_" }
        $name = if ($have) { $have.Name } else { "$($slot.App) $($slot.Number)" }
        $text = $(if ($have) { $t.updated } elseif ($slot.App -eq 'Claude') { $t.installed } else { $t.installedOther }).Replace('{name}', $name)
        $noPython = $box.wrong.Enabled -and $box.wrong.Checked -and -not (Test-Python)
        $noPills = $box.pills.Enabled -and $box.pills.Checked -and -not (Test-ClaudePlugin (Join-Path $env:USERPROFILE '.claude') 'background-pills')
        if ($noPython) { $text += "`n`n" + $t.python }
        if ($noPills) { $text += "`n`n" + $t.noGit }
        $list.Items[$list.SelectedIndex] = "$name  $([char]0x2713)"
        & $refresh
        Show-Result $text $false
    }
    catch { Show-Result "$($t.failed)`n$($_.Exception.Message)" $true }
    $go.Enabled = $true
    Set-WindowSize
    $form.ScrollControlIntoView($result)
})

if (-not $NoShow) { [void]$form.ShowDialog() }
