#Requires -Version 5.1
<#
.SYNOPSIS
    Installs Start menu and desktop shortcuts for an extra Claude desktop account.

.DESCRIPTION
    Profile 1 is your normal Claude app. This script sets up profile N
    (default 2): the same app with its own data folder, sign-in, taskbar
    button and icon colour.

    It copies the scripts to %USERPROFILE%\ClaudeProfiles\app and creates two
    shortcuts, in the Start menu and on the desktop:
      "<Name>"          opens the extra Claude instance;
      "<Name> - Login"  starts it together with the sign-in forwarder for
                        10 minutes (needed only for the first sign-in, or
                        after signing out).
    The shortcuts run through a small .vbs launcher so no console window flashes.

.PARAMETER Number
    Profile number, 2 or higher. Sets the default name ("Claude <Number>"),
    the data folder (%USERPROFILE%\ClaudeProfiles\claude-<Number>), the
    taskbar ID and the icon colour (2 blue, 3 green, 4 purple, 5+ grey).

.PARAMETER Name
    Display name of the shortcuts. Default: "Claude <Number>".

.PARAMETER DataDir
    Full path of the data folder. Keep it outside AppData: there the
    Microsoft Store package redirects the files and extensions fail to install.

.PARAMETER ProfileName
    Version 1 option: data folder name under %LOCALAPPDATA%. Not recommended,
    see DataDir. To move an existing version 1 profile, use Move-ClaudeProfile.ps1.

.PARAMETER SeparateCode
    Give the Claude Code sessions of this profile their own settings, memory
    and history, in %USERPROFILE%\.claude-<Number>. Without it, every profile
    uses the same %USERPROFILE%\.claude folder. The new folder starts empty.

.PARAMETER Frame
    Draw a frame in the profile's colour, with its name, around its windows.

.PARAMETER Board
    Set up a board in %USERPROFILE%\ClaudeProfiles\board, where the Claude
    accounts on this PC leave each other ideas and jobs. It adds a Claude Code
    skill to the .claude folder, so the main app can use the board too.
    -Board:$false turns it off for every account. The notes stay.

.PARAMETER BoardNews
    Claude Code says by itself, at the start of a session, which notes wait for
    that account. It adds a SessionStart hook to the settings of Claude Code.

.PARAMETER BoardDir
    Put the board in another folder, for example one that several PCs can see
    (a network folder, or one kept in sync). The notes move there. Use the same
    folder on each PC. An empty text puts it back in the normal place.

.PARAMETER OtherAIs
    Let other AIs on this PC use the board too: it adds the same skill to
    %USERPROFILE%\.agents\skills, which Codex, Cursor and others read. What they
    read goes to the company that runs them. Turns the board on.

.PARAMETER WrongOnce
    Add the skill wrong-once, which keeps count of the mistakes already made in
    a project. Every account shares it. It needs Python 3.9 or later. With Git
    on the PC it is installed as a plugin, which can also stop Claude; without
    Git only its instructions are copied.

.PARAMETER ReplyAsPage
    Add the skill reply-as-page: Claude answers with a page. Every account
    shares it.

.PARAMETER BackgroundPills
    Add the plugin background-pills: a row above the message box of Claude Code
    shows the work running in the background, with the time left. Needs Git.

    Board, BoardNews, OtherAIs, WrongOnce, ReplyAsPage
    and BackgroundPills stay as they are when you leave
    them out. Turn one off with, for example, -WrongOnce:$false.

.PARAMETER KeepOpen
    Open the account again when an update of the app closed it. One hidden
    PowerShell process then runs while the account is open.

.PARAMETER App
    ChatGPT sets up a second ChatGPT desktop app (it also holds Codex) with its
    own sign-in, in the same way. Default: Claude.

.PARAMETER NoDesktop
    Create the Start menu shortcuts only.
#>
param(
    [int]$Number = 2,
    [string]$Name,
    [string]$DataDir,
    [string]$ProfileName,
    [switch]$SeparateCode,
    [switch]$Frame,
    [switch]$KeepOpen,
    [ValidateSet('Claude', 'ChatGPT')][string]$App = 'Claude',
    [switch]$Board,
    [switch]$BoardNews,
    [string]$BoardDir,
    [switch]$OtherAIs,
    [switch]$WrongOnce,
    [switch]$ReplyAsPage,
    [switch]$BackgroundPills,
    [switch]$NoDesktop
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ClaudeProfiles.ps1')

if ($App -ne 'Claude' -and $SeparateCode) { throw '-SeparateCode is for Claude only.' }
$pkg = Get-ClaudePackage $App
$p = Resolve-ClaudeProfile -App $App -Number $Number -Name $Name -DataDir $DataDir -ProfileName $ProfileName
if (Test-InAppData $p.DataDir) {
    Write-Warning "The data folder $($p.DataDir) is inside AppData. Extensions (for example Windows-MCP) may fail to install in this profile. See the README."
}

$installDir = Get-ClaudeInstallDir
New-Item -ItemType Directory -Force -Path $installDir | Out-Null
# The board skill and the extras are next to the scripts folder, or in "source"
# when this is the installed copy, opened by the "Dual Claude" shortcut.
$source = Join-Path $PSScriptRoot 'source'
if (-not (Test-Path -LiteralPath $source)) { $source = Split-Path $PSScriptRoot }
if ($PSScriptRoot.TrimEnd('\') -ne $installDir) {
    Get-ChildItem -LiteralPath $PSScriptRoot -File | Where-Object { $_.Extension -in '.ps1', '.json' } | Copy-Item -Destination $installDir -Force
    $kept = Join-Path $installDir 'source'
    if (Test-Path -LiteralPath $kept) { Remove-Item -LiteralPath $kept -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $kept | Out-Null
    foreach ($d in 'board', 'extras') { Copy-Item -LiteralPath (Join-Path $source $d) -Destination $kept -Recurse -Force }
}
# Created here, by PowerShell, so the folder exists before the app starts.
New-Item -ItemType Directory -Force -Path $p.DataDir | Out-Null

New-Item -ItemType Directory -Force -Path (Get-ClaudeIconDir) | Out-Null
$iconPath = $p.Icon
try {
    New-ClaudeProfileIcon -AssetsDir (Join-Path $pkg.InstallLocation 'assets') -Path $iconPath -Number $p.Number -App $App
    $icon = "$iconPath,0"
}
catch {
    Write-Warning "Could not build the icon file ($($_.Exception.Message)). The shortcuts will use Claude.exe; run Install.ps1 again if their icon turns blank after a Claude update."
    $iconPath = Join-Path $pkg.InstallLocation $ProfileApps[$App].Exe
    $icon = "$iconPath,0"
}

$ps = 'powershell.exe -NoProfile -ExecutionPolicy Bypass'
$start = "$installDir\Start-ClaudeSecondary.ps1"
$watch = "$installDir\Watch-ClaudeLogin.ps1"
$dir = $p.DataDir
$codeArg = ''
$moreArg = $(if ($KeepOpen) { ' -KeepOpen' }) + $(if ($App -ne 'Claude') { " -App $App" })
$frameArg = if ($Frame) { " -FrameColor `"$(Get-ProfileColor $p.Number)`"" } else { '' }
if ($SeparateCode) {
    $codeDir = Join-Path $env:USERPROFILE ".claude-$($p.Number)"
    $codeArg = " -ConfigDir `"$codeDir`""
}

$startCmd = "$ps -WindowStyle Hidden -File `"$start`" -DataDir `"$dir`" -AppId `"$($p.AppId)`" -Name `"$($p.Name)`" -Icon `"$iconPath`"$codeArg$frameArg$moreArg"
$watchCmd = "$ps -WindowStyle Minimized -File `"$watch`" -DataDir `"$dir`" -Minutes 10$codeArg"
# VBScript doubles quotes inside string literals.
$startVbs = $startCmd.Replace('"', '""')
$watchVbs = $watchCmd.Replace('"', '""')
$openVbs = @"
CreateObject("WScript.Shell").Run "$startVbs", 0, False
"@
$loginVbs = @"
Set sh = CreateObject("WScript.Shell")
sh.Run "$watchVbs", 7, False
sh.Run "$startVbs", 0, False
"@
$openVbsPath = Join-Path $installDir "$($p.Name).vbs"
$loginVbsPath = Join-Path $installDir "$($p.Name) - Login.vbs"
# UTF-16: with ASCII, a user name with accented or Asian letters became ? and the shortcut did nothing.
Set-Content -LiteralPath $openVbsPath -Value $openVbs -Encoding Unicode
if ($App -eq 'Claude') { Set-Content -LiteralPath $loginVbsPath -Value $loginVbs -Encoding Unicode }
# A taskbar button pinned with an older version starts the launcher in the old folder.
$oldVbs = Join-Path (Get-ClaudeOldInstallDir) "$($p.Name).vbs"
if (Test-Path -LiteralPath $oldVbs) { Set-Content -LiteralPath $oldVbs -Value $openVbs -Encoding Unicode }

$wscript = Join-Path $env:WINDIR 'System32\wscript.exe'
$shell = New-Object -ComObject WScript.Shell

$folders = @([Environment]::GetFolderPath('Programs'))
if (-not $NoDesktop) { $folders += [Environment]::GetFolderPath('Desktop') }

# Windows returns an empty path for a folder that does not exist.
foreach ($folder in $folders | Where-Object { $_ }) {
    $items = @(@{ File = "$($p.Name).lnk"; Vbs = $openVbsPath; Text = "$App desktop, profile $($p.Number)" })
    # ChatGPT signs in without a link that Windows could give to the wrong window.
    if ($App -eq 'Claude') { $items += @{ File = "$($p.Name) - Login.lnk"; Vbs = $loginVbsPath; Text = "Sign in Claude desktop, profile $($p.Number)" } }
    foreach ($item in $items) {
        $path = Join-Path $folder $item.File
        # A new file, so nothing of an older shortcut stays.
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force }
        $lnk = $shell.CreateShortcut($path)
        $lnk.TargetPath = $wscript
        $lnk.Arguments = "`"$($item.Vbs)`""
        $lnk.IconLocation = $icon
        $lnk.Description = $item.Text
        $lnk.Save()
        Write-Host "Created: $path"
    }
}

# Shortcuts for the two windows. Their launchers start with "_": not a profile.
$toolIcon = Join-Path (Get-ClaudeIconDir) 'dual-claude.ico'
if ($iconPath -like '*.ico' -and -not (Test-Path -LiteralPath $toolIcon)) { Copy-Item -LiteralPath $iconPath -Destination $toolIcon }
function New-ToolShortcut([string]$File, [string]$Script, [string]$Vbs, [string]$Text) {
    $cmd = "$ps -STA -WindowStyle Hidden -File `"$installDir\$Script`"".Replace('"', '""')
    Set-Content -LiteralPath (Join-Path $installDir $Vbs) -Value "CreateObject(`"WScript.Shell`").Run `"$cmd`", 0, False" -Encoding Unicode
    if (-not $folders[0]) { return }
    $path = Join-Path $folders[0] $File
    if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force }
    $lnk = $shell.CreateShortcut($path)
    $lnk.TargetPath = $wscript
    $lnk.Arguments = "`"$(Join-Path $installDir $Vbs)`""
    $lnk.IconLocation = $(if (Test-Path -LiteralPath $toolIcon) { "$toolIcon,0" } else { $icon })
    $lnk.Description = $Text
    $lnk.Save()
}
New-ToolShortcut 'Dual Claude.lnk' 'Setup-Window.ps1' '_manager.vbs' 'Add, open and change the accounts'

# The main app always uses .claude; this profile may have its own folder.
$configDirs = @(Join-Path $env:USERPROFILE '.claude')
if ($SeparateCode) { $configDirs += $codeDir }
$otherDir = Get-OtherAIsDir
$boardLnk = if ($folders[0]) { Join-Path $folders[0] 'Claude Board.lnk' }
# Turning something off is for every account, so also the folders of the others.
$allDirs = @($configDirs) + @(Get-ChildItem -LiteralPath $env:USERPROFILE -Directory -Force -Filter '.claude-*' | ForEach-Object { $_.FullName }) | Select-Object -Unique

if ($PSBoundParameters.ContainsKey('BoardDir')) {
    $old = Get-ClaudeBoardDir
    $file = Get-ClaudeBoardFile
    if ($BoardDir) {
        $BoardDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($BoardDir).TrimEnd('\')
        New-Item -ItemType Directory -Force -Path $BoardDir | Out-Null
        Set-Content -LiteralPath $file -Value $BoardDir -Encoding UTF8
    }
    elseif (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file -Force }
    $new = Get-ClaudeBoardDir
    if ($new -ne $old) {
        foreach ($state in 'todo', 'taken', 'done') {
            New-Item -ItemType Directory -Force -Path (Join-Path $new $state) | Out-Null
            Get-ChildItem -LiteralPath (Join-Path $old $state) -Filter '*.md' -File -ErrorAction SilentlyContinue |
                Where-Object { -not (Test-Path -LiteralPath (Join-Path (Join-Path $new $state) $_.Name)) } |
                Move-Item -Destination (Join-Path $new $state)
        }
        # The skill holds the path: write it again.
        if ((Test-Path -LiteralPath (Get-ClaudeBoardSkillDir $configDirs[0])) -and -not $PSBoundParameters.ContainsKey('Board')) { $Board = $true }
    }
}
if ($OtherAIs -or $BoardNews) { $Board = $true }
elseif ($PSBoundParameters.ContainsKey('Board') -and -not $Board) {
    foreach ($c in @($allDirs) + $otherDir) {
        $skillDir = Get-ClaudeBoardSkillDir $c
        if (Test-Path -LiteralPath $skillDir) { Remove-Item -LiteralPath $skillDir -Recurse -Force; Write-Host "Removed: $skillDir" }
    }
    foreach ($c in $allDirs) { Set-ClaudeBoardHook $c $false }
    if ($boardLnk -and (Test-Path -LiteralPath $boardLnk)) { Remove-Item -LiteralPath $boardLnk -Force }
}
if ($PSBoundParameters.ContainsKey('OtherAIs') -and -not $OtherAIs) {
    $skillDir = Get-ClaudeBoardSkillDir $otherDir
    if (Test-Path -LiteralPath $skillDir) { Remove-Item -LiteralPath $skillDir -Recurse -Force; Write-Host "Removed: $skillDir" }
}
if ($Board) {
    $boardPath = Get-ClaudeBoardDir
    foreach ($state in 'todo', 'taken', 'done') { New-Item -ItemType Directory -Force -Path (Join-Path $boardPath $state) | Out-Null }
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $skill = [IO.File]::ReadAllText((Join-Path $source 'board\SKILL.md'), $utf8).Replace('{{BOARD}}', $boardPath)
    $pc = if (Test-Path -LiteralPath (Get-ClaudeBoardFile)) { "- **Other PCs may use this board too.** This PC is ``$env:COMPUTERNAME``. Sign as ``<your name> on $env:COMPUTERNAME``, for example ``Claude 1 on $env:COMPUTERNAME``. A note for ``Claude 1`` is for that account on any PC; one for ``Claude 1 on ANOTHER-PC`` is not for you. A file path in a note counts for the PC of whoever wrote it.`n" } else { '' }
    # The same rules for a chat, which reads the folder but not the skill. This one
    # file is for all the PCs, so it names none.
    $any = if ($pc) { "- **Other PCs may use this board too.** Add the name of the PC to yours, for example ``Claude 1 on LAPTOP``.`n" } else { '' }
    [IO.File]::WriteAllText((Join-Path $boardPath 'README.md'), ($skill.Replace('{{PC}}', $any) -replace '(?s)\A---.*?\n---\s+', ''), $utf8)
    $skill = $skill.Replace('{{PC}}', $pc)
    $boardDirs = @($configDirs)
    # Already on for the other AIs: keep their copy up to date too.
    if ($OtherAIs -or (Test-Path -LiteralPath (Get-ClaudeBoardSkillDir $otherDir))) { $boardDirs += $otherDir }
    foreach ($c in $boardDirs) {
        $skillDir = Get-ClaudeBoardSkillDir $c
        New-Item -ItemType Directory -Force -Path $skillDir | Out-Null
        [IO.File]::WriteAllText((Join-Path $skillDir 'SKILL.md'), $skill, $utf8)
    }
    New-ToolShortcut 'Claude Board.lnk' 'Show-Board.ps1' '_board.vbs' 'Shared board of your AIs'
}
if ($PSBoundParameters.ContainsKey('BoardNews')) {
    foreach ($c in $(if ($BoardNews) { $configDirs } else { $allDirs })) { Set-ClaudeBoardHook $c ([bool]$BoardNews) }
}

$wanted = @{}
if ($PSBoundParameters.ContainsKey('WrongOnce')) { $wanted['wrong-once'] = [bool]$WrongOnce }
if ($PSBoundParameters.ContainsKey('ReplyAsPage')) { $wanted['reply-as-page'] = [bool]$ReplyAsPage }
if ($PSBoundParameters.ContainsKey('BackgroundPills')) { $wanted['background-pills'] = [bool]$BackgroundPills }
foreach ($extra in $ClaudeExtras) {
    if (-not $wanted.ContainsKey($extra)) { continue }
    if (-not $wanted[$extra]) { foreach ($c in $allDirs) { Remove-ClaudeExtra $c $extra }; continue }
    foreach ($c in $configDirs) {
        if ((Get-ClaudeExtraState $c $extra) -eq 'user') { Write-Host "Already there, not changed: $extra in $c"; continue }
        # As a plugin when possible. wrong-once without Python would only give errors.
        if ($ClaudePlugins.ContainsKey($extra) -and ($extra -ne 'wrong-once' -or (Test-Python))) {
            if (Set-ClaudePlugin $c $extra $true) {
                $copy = Join-Path $c "skills\$extra"
                if (Test-Path -LiteralPath (Join-Path $copy $ExtraMarker)) { Remove-Item -LiteralPath $copy -Recurse -Force }
                Write-Host "Added as a plugin: $extra in $c"
                continue
            }
        }
        if (-not (Test-Path -LiteralPath (Join-Path $source "extras\$extra"))) {
            Write-Warning "$extra could not be installed. It needs Git (https://git-scm.com) and an internet connection, and the Code tab of Claude must have been opened once."
            continue
        }
        Remove-ClaudeExtra $c $extra
        New-Item -ItemType Directory -Force -Path (Join-Path $c 'skills') | Out-Null
        Copy-Item -LiteralPath (Join-Path $source "extras\$extra") -Destination (Join-Path $c 'skills') -Recurse -Force
        Set-Content -LiteralPath (Join-Path $c "skills\$extra\$ExtraMarker") -Value 'https://github.com/MarcoDeliaBot/dual-claude'
        Write-Host "Added: $extra in $c"
    }
}
if ($WrongOnce -and -not (Test-Python)) {
    Write-Warning 'wrong-once needs Python 3.9 or later, which was not found. Install it from https://www.python.org/downloads/ and tick "Add python.exe to PATH".'
}

Write-Host ''
if ($Board) { Write-Host "Board: $boardPath" }
Write-Host "Data folder: $dir"
if ($SeparateCode) { Write-Host "Claude Code folder: $codeDir" }
if ($App -eq 'Claude') { Write-Host "Done. First time: sign out of claude.ai in your default browser, then open '$($p.Name) - Login'." }
else { Write-Host "Done. Open '$($p.Name)' and sign in with the other account." }
