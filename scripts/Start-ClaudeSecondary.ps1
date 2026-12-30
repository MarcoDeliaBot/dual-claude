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

.PARAMETER KeepOpen
    Open the profile again when an update of the app closed it. This script then
    keeps running, hidden, until you close the profile yourself.

.PARAMETER App
    Claude (default) or ChatGPT.
#>
param(
    [string]$DataDir,
    [string]$ProfileName = 'Claude-Second',
    [string]$ConfigDir,
    [string]$AppId,
    [string]$Name,
    [string]$Icon,
    [string]$FrameColor,
    [switch]$KeepOpen,
    [ValidateSet('Claude', 'ChatGPT')][string]$App = 'Claude'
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
    if ($App -eq 'Claude') { if ($Name) { $env:DUAL_CLAUDE_PROFILE = $Name } }
    else {
        # ChatGPT keeps its sign-in in these two places, not in --user-data-dir.
        $env:CODEX_HOME = Join-Path $DataDir 'codex'
        $env:CODEX_ELECTRON_USER_DATA_PATH = Join-Path $DataDir 'electron'
        $env:DUAL_CLAUDE_PROFILE = $null
        New-Item -ItemType Directory -Force -Path $env:CODEX_HOME, $env:CODEX_ELECTRON_USER_DATA_PATH | Out-Null
    }
    $version = (Get-ClaudePackage $App).Version
    Start-ClaudeApp "--user-data-dir=`"$DataDir`"" -App $App
}
catch {
    # The shortcut runs this script hidden: without a message box nothing would show.
    $title = if ($Name) { $Name } else { 'Dual Claude' }
    (New-Object -ComObject WScript.Shell).Popup("$App could not start.`n`n$($_.Exception.Message)", 0, $title, 16) | Out-Null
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

if ($KeepOpen) {
    # Opened twice: the first one is already watching, and draws the frame too.
    $first = $false
    $keep = New-Object Threading.Mutex($true, ('DualClaude.Keep.' + ($DataDir.ToLowerInvariant() -replace '[^a-z0-9]', '_')), [ref]$first)
    if (-not $first) { return }
}
if ($FrameColor) {
    & (Join-Path $PSScriptRoot 'Show-ClaudeFrame.ps1') -DataDir $DataDir -Color $FrameColor -Label $Name
}
if (-not $KeepOpen) { return }

while (Get-ClaudeProfileProcess $DataDir) { Start-Sleep -Seconds 5 }
# Closed. By an update, when the version is another one within a few minutes: while
# Windows replaces the package it can also be missing. Otherwise by the person.
$deadline = (Get-Date).AddMinutes(3)
while ((Get-Date) -lt $deadline) {
    $now = try { (Get-ClaudePackage $App).Version } catch { $null }
    if ($now -and $now -ne $version) {
        Start-Sleep -Seconds 5
        $keep.ReleaseMutex(); $keep.Dispose()
        Start-Process -FilePath (Join-Path $env:WINDIR 'System32\wscript.exe') -ArgumentList "`"$vbs`""
        return
    }
    # Opened again by hand in the meantime.
    if ($now -and (Get-ClaudeProfileProcess $DataDir)) { break }
    Start-Sleep -Seconds 3
}
$keep.ReleaseMutex()
