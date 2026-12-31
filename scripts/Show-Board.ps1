#Requires -Version 5.1
<#
.SYNOPSIS
    The shared board in a window: to do, taken, done.

.DESCRIPTION
    Opened by the "Claude Board" shortcut. It shows the notes as they change,
    searches all of them, writes new ones, and gives back the ones that an AI
    left half way.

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
. (Join-Path $PSScriptRoot 'Board.ps1')
. (Join-Path $PSScriptRoot 'Texts.ps1')
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
$bt = Get-WindowText $Language
$boardPath = Get-ClaudeBoardDir
# The person chose this folder, and the PC that holds it may be off.
if ((Test-Path -LiteralPath (Get-ClaudeBoardFile)) -and -not (Test-BoardReachable $boardPath)) {
    if ($NoShow) { $boardOff = $true; return }
    [void][Windows.MessageBox]::Show("$($bt.boardOff)`n`n$boardPath", $bt.boardTitle, 'OK', 'Warning')
    [Environment]::Exit(1)
}
foreach ($s in 'todo', 'taken', 'done') { New-Item -ItemType Directory -Force -Path (Join-Path $boardPath $s) | Out-Null }

$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Width="1080" Height="720" MinWidth="720" MinHeight="460" Background="#F4F2EE" Foreground="#1F1E1D"
        FontFamily="Segoe UI" FontSize="14" WindowStartupLocation="CenterScreen" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <Style x:Key="Quiet" TargetType="Button">
      <Setter Property="Background" Value="White"/><Setter Property="BorderBrush" Value="#CFCAC1"/><Setter Property="Padding" Value="14,6"/><Setter Property="Margin" Value="8,0,0,0"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="5" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.85"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#1F1E1D"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Main" TargetType="Button" BasedOn="{StaticResource Quiet}"><Setter Property="Background" Value="#3F5CB8"/><Setter Property="BorderBrush" Value="#3F5CB8"/><Setter Property="Foreground" Value="White"/><Setter Property="FontWeight" Value="SemiBold"/></Style>
    <Style TargetType="ListBoxItem"><Setter Property="Padding" Value="0"/><Setter Property="Margin" Value="0,0,0,8"/><Setter Property="HorizontalContentAlignment" Value="Stretch"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem">
        <Border x:Name="b" Background="White" BorderBrush="#E0DCD3" BorderThickness="1" CornerRadius="6" Padding="12,10"><ContentPresenter/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsSelected" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#3F5CB8"/><Setter TargetName="b" Property="Background" Value="#EEF2FD"/></Trigger><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#8FA2DD"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <DataTemplate x:Key="Card"><StackPanel>
      <TextBlock Text="{Binding Title}" FontWeight="SemiBold" TextWrapping="Wrap"/>
      <TextBlock Text="{Binding Who}" Foreground="#5F5C57" FontSize="12.5" TextWrapping="Wrap" Margin="0,3,0,0"/>
      <TextBlock Text="{Binding Mark}" Foreground="{Binding MarkColor}" FontWeight="SemiBold" FontSize="12.5" TextWrapping="Wrap" Margin="0,3,0,0" Visibility="{Binding MarkVisible}"/>
    </StackPanel></DataTemplate>
    <Style TargetType="ListBox"><Setter Property="Background" Value="Transparent"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Padding" Value="0"/><Setter Property="ScrollViewer.HorizontalScrollBarVisibility" Value="Disabled"/><Setter Property="ItemTemplate" Value="{StaticResource Card}"/></Style>
    <Style TargetType="TextBox"><Setter Property="Padding" Value="8,6"/><Setter Property="BorderBrush" Value="#CFCAC1"/><Setter Property="VerticalContentAlignment" Value="Center"/></Style>
  </Window.Resources>
  <Grid Margin="20,16,20,18">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
    <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
    <DockPanel Grid.ColumnSpan="2" Margin="0,0,0,14" LastChildFill="True">
      <TextBlock x:Name="heading" FontSize="22" FontWeight="SemiBold" VerticalAlignment="Center" DockPanel.Dock="Left"/>
      <Button x:Name="folder" Style="{StaticResource Quiet}" DockPanel.Dock="Right"/>
      <Button x:Name="add" Style="{StaticResource Main}" DockPanel.Dock="Right"/>
      <Grid Margin="24,0,0,0" MaxWidth="380" HorizontalAlignment="Right" MinWidth="200"><TextBox x:Name="search" Width="280"/><TextBlock x:Name="searchHint" Foreground="#77736C" Margin="12,0" VerticalAlignment="Center" IsHitTestVisible="False"/></Grid>
    </DockPanel>
    <Grid Grid.Row="1">
      <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="16"/><ColumnDefinition/><ColumnDefinition Width="16"/><ColumnDefinition/></Grid.ColumnDefinitions>
      <DockPanel Grid.Column="0"><TextBlock x:Name="todoHead" DockPanel.Dock="Top" FontWeight="SemiBold" Foreground="#A8401C" Margin="2,0,0,8"/><Grid><TextBlock x:Name="empty" Foreground="#5F5C57" TextWrapping="Wrap" Margin="2,4,8,0"/><ListBox x:Name="todoList"/></Grid></DockPanel>
      <DockPanel Grid.Column="2"><TextBlock x:Name="takenHead" DockPanel.Dock="Top" FontWeight="SemiBold" Foreground="#2C4BB3" Margin="2,0,0,8"/><ListBox x:Name="takenList"/></DockPanel>
      <DockPanel Grid.Column="4"><TextBlock x:Name="doneHead" DockPanel.Dock="Top" FontWeight="SemiBold" Foreground="#1F7A4A" Margin="2,0,0,8"/><ListBox x:Name="doneList"/></DockPanel>
    </Grid>
    <Border x:Name="side" Grid.Row="1" Grid.Column="1" Width="370" Margin="18,0,0,0" Background="White" BorderBrush="#E0DCD3" BorderThickness="1" CornerRadius="8" Padding="16" Visibility="Collapsed">
      <Grid>
        <DockPanel x:Name="detail">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,0,10"><Button x:Name="close" Content="&#x2715;" Style="{StaticResource Quiet}" Padding="9,4" DockPanel.Dock="Right" VerticalAlignment="Top"/><TextBlock x:Name="noteTitle" FontSize="17" FontWeight="SemiBold" TextWrapping="Wrap"/></DockPanel>
          <WrapPanel DockPanel.Dock="Bottom" Margin="-8,12,0,0"><Button x:Name="back" Style="{StaticResource Quiet}" Margin="8,6,0,0"/><Button x:Name="check" Style="{StaticResource Quiet}" Margin="8,6,0,0"/></WrapPanel>
          <TextBox x:Name="noteText" IsReadOnly="True" TextWrapping="Wrap" BorderThickness="0" Padding="0" VerticalScrollBarVisibility="Auto" VerticalContentAlignment="Top"/>
        </DockPanel>
        <DockPanel x:Name="write" Visibility="Collapsed">
          <StackPanel DockPanel.Dock="Top">
            <DockPanel><Button x:Name="closeNew" Content="&#x2715;" Style="{StaticResource Quiet}" Padding="9,4" DockPanel.Dock="Right"/><TextBlock x:Name="newHead" FontSize="17" FontWeight="SemiBold" VerticalAlignment="Center"/></DockPanel>
            <TextBlock x:Name="titleLabel" Margin="0,10,0,4"/><TextBox x:Name="newTitle" MaxLength="120"/>
            <TextBlock x:Name="forLabel" Margin="0,10,0,4"/><ComboBox x:Name="newFor" Padding="8,6"/>
            <TextBlock x:Name="checkLabel" Margin="0,10,0,4"/><ComboBox x:Name="newCheck" Padding="8,6"/>
            <TextBlock x:Name="textLabel" Margin="0,10,0,4"/>
          </StackPanel>
          <StackPanel DockPanel.Dock="Bottom"><TextBlock x:Name="warn" Foreground="#5F5C57" FontSize="12.5" TextWrapping="Wrap" Margin="0,8,0,8"/><Button x:Name="save" Style="{StaticResource Main}" HorizontalAlignment="Left" Margin="0"/></StackPanel>
          <TextBox x:Name="newText" AcceptsReturn="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" VerticalContentAlignment="Top" MinHeight="90"/>
        </DockPanel>
      </Grid>
    </Border>
  </Grid>
</Window>
'@
$window = [Windows.Markup.XamlReader]::Parse($xaml)
$ui = @{}
foreach ($m in [regex]::Matches($xaml, 'x:Name="(\w+)"')) { $n = $m.Groups[1].Value; if ($n -ne 'b') { $ui[$n] = $window.FindName($n) } }
$window.Title = $bt.boardTitle
$icon = Join-Path (Get-ClaudeIconDir) 'dual-claude.ico'
if (Test-Path -LiteralPath $icon) { try { $window.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([IO.MemoryStream][IO.File]::ReadAllBytes($icon), 'None', 'OnLoad') } catch { } }
$ui.heading.Text = $bt.boardTitle
$ui.add.Content = $bt.newNote; $ui.folder.Content = $bt.openFolder; $ui.searchHint.Text = $bt.search
$ui.back.Content = $bt.giveBack; $ui.check.Content = $bt.askCheck; $ui.close.ToolTip = $bt.close; $ui.closeNew.ToolTip = $bt.close
$ui.newHead.Text = $bt.newNote; $ui.titleLabel.Text = $bt.noteTitle; $ui.forLabel.Text = $bt.noteFor; $ui.checkLabel.Text = $bt.noteCheck
$ui.textLabel.Text = $bt.noteText; $ui.save.Content = $bt.save; $ui.warn.Text = $bt.noSecrets; $ui.empty.Text = $bt.empty
foreach ($pair in @('search', 'search'), @('newTitle', 'noteTitle'), @('newFor', 'noteFor'), @('newCheck', 'noteCheck'), @('newText', 'noteText'), @('todoList', 'todo'), @('takenList', 'taken'), @('doneList', 'done'), @('close', 'close'), @('closeNew', 'close')) {
    [Windows.Automation.AutomationProperties]::SetName($ui[$pair[0]], $bt.($pair[1]))
}

$people = @('Claude 1') + @(2..9 | ForEach-Object { $p = Get-InstalledProfile $_; if ($p) { $p.Name } })
$others = $people + 'ChatGPT'
foreach ($p in $others) { [void]$ui.newFor.Items.Add($p); }
[void]$ui.newFor.Items.Add($bt.anyone)
[void]$ui.newCheck.Items.Add($bt.nobody)
foreach ($p in $others) { [void]$ui.newCheck.Items.Add($p) }

$view = @{ Stamp = ''; Selected = $null; Filling = $false }

function Update-Board([switch]$Force) {
    if (-not (Test-BoardReachable $boardPath)) { return }
    try { [void]@(Restore-StaleNote $boardPath) } catch { }
    $files = @(foreach ($s in 'todo', 'taken', 'done') { Get-ChildItem -LiteralPath (Join-Path $boardPath $s) -Filter '*.md' -File -ErrorAction SilentlyContinue })
    $query = $ui.search.Text.Trim()
    $stamp = (@($files | ForEach-Object { "$($_.FullName)|$($_.LastWriteTimeUtc.Ticks)" }) -join "`n") + "`n$query"
    if (-not $Force -and $stamp -eq $view.Stamp) { return }
    $view.Stamp = $stamp
    $view.Filling = $true
    $all = @(Get-BoardNote $boardPath)
    foreach ($s in 'todo', 'taken', 'done') {
        $list = @($all | Where-Object { $_.State -eq $s })
        $count = $list.Count
        if ($query) { $list = @($list | Where-Object { $_.Text.IndexOf($query, [StringComparison]::CurrentCultureIgnoreCase) -ge 0 }) }
        # The newest finished work first; what waits longest first.
        if ($s -eq 'done') { $list = @($list | Sort-Object Changed -Descending) }
        $cards = foreach ($n in $list) {
            $who = "$($n.From) $([char]0x2192) $(if ($n.For -and $n.For -ne 'anyone') { $n.For } else { $bt.anyone })"
            if ($n.TakenBy -and $s -ne 'todo' -and $n.TakenBy -ne $n.For) { $who = "$who  ($($n.TakenBy))" }
            $mark = ''; $color = '#1F7A4A'
            if ($n.Checked) {
                if ($n.Checked -match ':\s*OK\b') { $mark = "$([char]0x2713) $($bt.checkedOk)" } else { $mark = $bt.checkedBad; $color = '#B02020' }
            }
            elseif ($s -eq 'todo' -and $n.Text -match '(?im)^[ \t*]*Back to todo') { $mark = $bt.leftHalf; $color = '#A8401C' }
            elseif ($n.CheckBy) { $mark = "$($bt.checkBy) $($n.CheckBy)"; $color = '#5F5C57' }
            [pscustomobject]@{ Title = $n.Title; Who = "$who, $($n.Changed.ToString('g'))"; Mark = $mark; MarkColor = $color; MarkVisible = $(if ($mark) { 'Visible' } else { 'Collapsed' }); Note = $n }
        }
        $ui["${s}List"].ItemsSource = @($cards | Where-Object { $_ })
        $ui["${s}Head"].Text = "$($bt.$s)  $count"
        if ($s -eq 'todo') { $ui.empty.Visibility = if ($count -or $query) { 'Collapsed' } else { 'Visible' } }
    }
    $view.Filling = $false
    if ($view.Selected) {
        $same = $all | Where-Object { (Split-Path $_.Path -Leaf) -eq (Split-Path $view.Selected.Path -Leaf) } | Select-Object -First 1
        if ($same) { Show-Note $same } else { Hide-Side }
    }
}

function Hide-Side { $ui.side.Visibility = 'Collapsed'; $view.Selected = $null; foreach ($s in 'todo', 'taken', 'done') { $ui["${s}List"].SelectedItem = $null } }

function Show-Note($Note) {
    $view.Selected = $Note
    $ui.noteTitle.Text = $Note.Title
    if ($ui.noteText.Text -ne $Note.Text) { $ui.noteText.Text = ($Note.Text -replace '\A\s*#[^\r\n]*\s*', '') }
    $ui.back.Visibility = if ($Note.State -eq 'taken') { 'Visible' } else { 'Collapsed' }
    $ui.check.Visibility = if ($Note.State -eq 'done' -and -not $Note.Checked) { 'Visible' } else { 'Collapsed' }
    $ui.write.Visibility = 'Collapsed'; $ui.detail.Visibility = 'Visible'; $ui.side.Visibility = 'Visible'
}

function Show-NewNote([string]$Title, [string]$Text, [string]$For) {
    $view.Selected = $null
    $ui.newTitle.Text = $Title; $ui.newText.Text = $Text
    $ui.newFor.SelectedItem = if ($For) { $For } elseif ($people.Count -gt 1) { $people[1] } else { 'ChatGPT' }
    $ui.newCheck.SelectedIndex = 0
    $ui.detail.Visibility = 'Collapsed'; $ui.write.Visibility = 'Visible'; $ui.side.Visibility = 'Visible'
    [void]$ui.newTitle.Focus()
}

foreach ($s in 'todo', 'taken', 'done') {
    $ui["${s}List"].Add_SelectionChanged({
        param($sender, $e)
        if ($view.Filling -or -not $sender.SelectedItem) { return }
        foreach ($o in 'todo', 'taken', 'done') { if ($ui["${o}List"] -ne $sender) { $ui["${o}List"].SelectedItem = $null } }
        Show-Note $sender.SelectedItem.Note
    })
}
$ui.search.Add_TextChanged({ $ui.searchHint.Visibility = if ($ui.search.Text) { 'Collapsed' } else { 'Visible' }; Update-Board })
$ui.close.Add_Click({ Hide-Side })
$ui.closeNew.Add_Click({ Hide-Side })
$ui.folder.Add_Click({ Start-Process explorer.exe "`"$boardPath`"" })
$ui.add.Add_Click({ Show-NewNote })
$ui.back.Add_Click({
    $n = $view.Selected
    if ($n -and (Move-BoardNote $n.Path 'todo')) {
        $path = Join-Path $boardPath ('todo\' + (Split-Path $n.Path -Leaf))
        [IO.File]::AppendAllText($path, "`r`nBack to todo: $((Get-Date).ToString('yyyy-MM-dd HH:mm')), given back by hand. Look at what is already done before you start.`r`n", $BoardUtf8)
    }
    Update-Board -Force
})
$ui.check.Add_Click({
    $n = $view.Selected
    if (-not $n) { return }
    # Preferably another kind of AI than the one that did the work.
    $for = if ($n.TakenBy -match 'ChatGPT|Codex') { 'Claude 1' } else { 'ChatGPT' }
    Show-NewNote "Check: $($n.Title)" "$($bt.checkText)`r`n$($n.Path)" $for
})
$ui.save.Add_Click({
    if (-not $ui.newTitle.Text.Trim()) { [void]$ui.newTitle.Focus(); return }
    $for = if ($ui.newFor.SelectedItem -eq $bt.anyone) { 'anyone' } else { "$($ui.newFor.SelectedItem)" }
    $by = if ($ui.newCheck.SelectedIndex -gt 0) { "$($ui.newCheck.SelectedItem)" } else { '' }
    try {
        [void](New-BoardNote -Board $boardPath -Title $ui.newTitle.Text -From $env:USERNAME -For $for -Text $ui.newText.Text -CheckBy $by)
        $ui.warn.Text = $bt.noSecrets
        Hide-Side
        Update-Board -Force
    }
    catch { $ui.warn.Text = "$($bt.failed) $($_.Exception.Message)" }
})
$window.Add_KeyDown({ param($sender, $e) if ($e.Key -eq 'Escape') { Hide-Side } })

$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(3)
$timer.Add_Tick({ try { Update-Board } catch { } })
$window.Add_Loaded({ $timer.Start() })
$window.Add_Closed({ $timer.Stop() })
Update-Board -Force
if (-not $NoShow) { [void]$window.ShowDialog() }
