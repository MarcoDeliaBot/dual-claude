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
    [switch]$Board,
    [switch]$NoDesktop
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ClaudeProfiles.ps1')

$pkg = Get-ClaudePackage
$p = Resolve-ClaudeProfile -Number $Number -Name $Name -DataDir $DataDir -ProfileName $ProfileName
if (Test-InAppData $p.DataDir) {
    Write-Warning "The data folder $($p.DataDir) is inside AppData. Extensions (for example Windows-MCP) may fail to install in this profile. See the README."
}

$installDir = Get-ClaudeInstallDir
New-Item -ItemType Directory -Force -Path $installDir | Out-Null
foreach ($f in 'Start-ClaudeSecondary.ps1', 'Watch-ClaudeLogin.ps1', 'Show-ClaudeFrame.ps1', 'ClaudeProfiles.ps1') {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $f) -Destination $installDir -Force
}
# Created here, by PowerShell, so the folder exists before the app starts.
New-Item -ItemType Directory -Force -Path $p.DataDir | Out-Null

New-Item -ItemType Directory -Force -Path (Get-ClaudeIconDir) | Out-Null
$iconPath = $p.Icon
try {
    New-ClaudeProfileIcon -AssetsDir (Join-Path $pkg.InstallLocation 'assets') -Path $iconPath -Number $p.Number
    $icon = "$iconPath,0"
}
catch {
    Write-Warning "Could not build the icon file ($($_.Exception.Message)). The shortcuts will use Claude.exe; run Install.ps1 again if their icon turns blank after a Claude update."
    $iconPath = Join-Path $pkg.InstallLocation 'app\Claude.exe'
    $icon = "$iconPath,0"
}

$ps = 'powershell.exe -NoProfile -ExecutionPolicy Bypass'
$start = "$installDir\Start-ClaudeSecondary.ps1"
$watch = "$installDir\Watch-ClaudeLogin.ps1"
$dir = $p.DataDir
$codeArg = ''
$frameArg = if ($Frame) { " -FrameColor `"$(Get-ProfileColor $p.Number)`"" } else { '' }
if ($SeparateCode) {
    $codeDir = Join-Path $env:USERPROFILE ".claude-$($p.Number)"
    $codeArg = " -ConfigDir `"$codeDir`""
}

$startCmd = "$ps -WindowStyle Hidden -File `"$start`" -DataDir `"$dir`" -AppId `"$($p.AppId)`" -Name `"$($p.Name)`" -Icon `"$iconPath`"$codeArg$frameArg"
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
Set-Content -LiteralPath $loginVbsPath -Value $loginVbs -Encoding Unicode
# A taskbar button pinned with an older version starts the launcher in the old folder.
$oldVbs = Join-Path (Get-ClaudeOldInstallDir) "$($p.Name).vbs"
if (Test-Path -LiteralPath $oldVbs) { Set-Content -LiteralPath $oldVbs -Value $openVbs -Encoding Unicode }

$wscript = Join-Path $env:WINDIR 'System32\wscript.exe'
$shell = New-Object -ComObject WScript.Shell

$folders = @([Environment]::GetFolderPath('Programs'))
if (-not $NoDesktop) { $folders += [Environment]::GetFolderPath('Desktop') }

# Windows returns an empty path for a folder that does not exist.
foreach ($folder in $folders | Where-Object { $_ }) {
    foreach ($item in @(
            @{ File = "$($p.Name).lnk"; Vbs = $openVbsPath; Text = "Claude desktop, profile $($p.Number)" },
            @{ File = "$($p.Name) - Login.lnk"; Vbs = $loginVbsPath; Text = "Sign in Claude desktop, profile $($p.Number)" })) {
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

if ($Board) {
    $boardDir = Get-ClaudeBoardDir
    foreach ($state in 'todo', 'taken', 'done') { New-Item -ItemType Directory -Force -Path (Join-Path $boardDir $state) | Out-Null }
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $skill = [IO.File]::ReadAllText((Join-Path (Split-Path $PSScriptRoot) 'board\SKILL.md'), $utf8).Replace('{{BOARD}}', $boardDir)
    # The same rules for a chat, which reads the folder but not the skill.
    [IO.File]::WriteAllText((Join-Path $boardDir 'README.md'), ($skill -replace '(?s)\A---.*?\n---\s+', ''), $utf8)
    # The main app always uses .claude; this profile may have its own folder.
    $configDirs = @(Join-Path $env:USERPROFILE '.claude')
    if ($SeparateCode) { $configDirs += $codeDir }
    foreach ($c in $configDirs) {
        $skillDir = Get-ClaudeBoardSkillDir $c
        New-Item -ItemType Directory -Force -Path $skillDir | Out-Null
        [IO.File]::WriteAllText((Join-Path $skillDir 'SKILL.md'), $skill, $utf8)
    }
    $lnk = $shell.CreateShortcut((Join-Path $folders[0] 'Claude Board.lnk'))
    $lnk.TargetPath = $boardDir
    $lnk.Description = 'Shared board of the Claude profiles'
    $lnk.Save()
}

Write-Host ''
if ($Board) { Write-Host "Board: $boardDir" }
Write-Host "Data folder: $dir"
if ($SeparateCode) { Write-Host "Claude Code folder: $codeDir" }
Write-Host "Done. First time: sign out of claude.ai in your default browser, then open '$($p.Name) - Login'."
