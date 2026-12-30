#Requires -Version 5.1
<#
.SYNOPSIS
    Starts an extra, independent Claude desktop instance with its own profile.

.DESCRIPTION
    Claude desktop (Microsoft Store / MSIX build) only allows one instance per
    data folder. Launching it with a different --user-data-dir gives another
    instance with its own sign-in, settings and sessions, running side by side
    with the main one. If that instance is already running (also when it is
    hidden in the notification area), its window is brought back.

    With -AppId, its windows then get their own taskbar button. Windows forgets
    this when a window closes, so it is applied at every start.

.PARAMETER DataDir
    Full path of the data folder of the extra instance.

.PARAMETER ProfileName
    Version 1 option: data folder name under %LOCALAPPDATA%. Used only when
    -DataDir is not given.

.PARAMETER ConfigDir
    Folder for the settings, memory and history of the Claude Code sessions of
    this profile (CLAUDE_CONFIG_DIR). Default: the normal .claude folder.

.PARAMETER AppId
    Taskbar ID of the profile, for example ClaudeProfiles.Claude2.

.PARAMETER Name
    Name shown when the taskbar button is pinned.

.PARAMETER Icon
    Icon file of the profile.

.PARAMETER FrameColor
    Draw a frame of this colour (#RRGGBB) around the windows. This script then
    keeps running, hidden, until the profile is closed.
#>
param(
    [string]$DataDir,
    [string]$ProfileName = 'Claude-Second',
    [string]$ConfigDir,
    [string]$AppId,
    [string]$Name,
    [string]$Icon,
    [string]$FrameColor
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ClaudeProfiles.ps1')

if (-not $DataDir) { $DataDir = Join-Path $env:LOCALAPPDATA $ProfileName }
$DataDir = $DataDir.TrimEnd('\')

try {
    New-Item -ItemType Directory -Force -Path $DataDir | Out-Null
    # The app and the Claude Code sessions it starts inherit this.
    if ($ConfigDir) {
        New-Item -ItemType Directory -Force -Path $ConfigDir | Out-Null
        $env:CLAUDE_CONFIG_DIR = $ConfigDir
    }
    # The shared board uses this name to say who wrote a note.
    if ($Name) { $env:DUAL_CLAUDE_PROFILE = $Name }
    Start-ClaudeApp "--user-data-dir=`"$DataDir`""
}
catch {
    # The shortcut runs this script hidden: without a message box nothing would show.
    $title = if ($Name) { $Name } else { 'Dual Claude' }
    (New-Object -ComObject WScript.Shell).Popup("Claude could not start.`n`n$($_.Exception.Message)", 0, $title, 16) | Out-Null
    exit 1
}
if (-not $AppId) { return }

$vbs = Join-Path $PSScriptRoot "$Name.vbs"
$relaunch = '"{0}" "{1}"' -f (Join-Path $env:WINDIR 'System32\wscript.exe'), $vbs

try {
    Set-ClaudeWindowAppId -DataDir $DataDir -AppId $AppId -Name $Name -Icon $Icon -Relaunch $relaunch -WaitSec 60 -Refresh | Out-Null
}
catch {
    # The app works without it; only the taskbar button stays grouped.
}

if ($FrameColor) {
    & (Join-Path $PSScriptRoot 'Show-ClaudeFrame.ps1') -DataDir $DataDir -Color $FrameColor -Label $Name
}
