#Requires -Version 5.1
<#
.SYNOPSIS
    Removes the shortcuts and scripts installed by Install.ps1.

.PARAMETER Number
    Profile number used when installing (default 2).

.PARAMETER Name
    Display name used when installing. Default: "Claude <Number>".

.PARAMETER DataDir
    Data folder used when installing. Needed only with -RemoveProfile.

.PARAMETER ProfileName
    Version 1 option: data folder name under %LOCALAPPDATA%.

.PARAMETER App
    Claude (default) or ChatGPT.

.PARAMETER RemoveProfile
    Also delete the profile's data folder (its sign-in, settings and local
    data). Close its Claude window first, also in the notification area.
    A Claude Code folder made with -SeparateCode is not deleted.
#>
param(
    [int]$Number = 2,
    [string]$Name,
    [string]$DataDir,
    [string]$ProfileName,
    [ValidateSet('Claude', 'ChatGPT')][string]$App = 'Claude',
    [switch]$RemoveProfile
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ClaudeProfiles.ps1')
$p = Resolve-ClaudeProfile -App $App -Number $Number -Name $Name -DataDir $DataDir -ProfileName $ProfileName

foreach ($folder in [Environment]::GetFolderPath('Programs'), [Environment]::GetFolderPath('Desktop')) {
    if (-not $folder) { continue }
    foreach ($file in "$($p.Name).lnk", "$($p.Name) - Login.lnk") {
        $path = Join-Path $folder $file
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force; Write-Host "Removed: $path" }
    }
}

$installDirs = @((Get-ClaudeInstallDir), (Get-ClaudeOldInstallDir)) | Where-Object { Test-Path -LiteralPath $_ }
foreach ($dir in $installDirs) {
    foreach ($file in "$($p.Name).vbs", "$($p.Name) - Login.vbs") {
        $path = Join-Path $dir $file
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force }
    }
}
if (Test-Path $p.Icon) { Remove-Item $p.Icon -Force }
# Remove the scripts only when no other installed name still uses them.
$lastOne = -not ($installDirs | ForEach-Object { Get-ChildItem -LiteralPath $_ -Filter '*.vbs' | Where-Object { -not $_.Name.StartsWith('_') } })
# The board and the extra skills: this profile's own copy, and the shared one with the last profile.
$configDirs = @()
if ($App -eq 'Claude') { $configDirs += Join-Path $env:USERPROFILE ".claude-$($p.Number)" }
if ($lastOne) { $configDirs += (Join-Path $env:USERPROFILE '.claude'), (Get-OtherAIsDir) }
foreach ($c in $configDirs) {
    if ($c -ne (Get-OtherAIsDir)) { Set-ClaudeBoardHook $c $false }
    foreach ($extra in $ClaudeExtras) { Remove-ClaudeExtra $c $extra }
    $skillDir = Get-ClaudeBoardSkillDir $c
    if (Test-Path -LiteralPath $skillDir) { Remove-Item -LiteralPath $skillDir -Recurse -Force; Write-Host "Removed: $skillDir" }
}
if ($lastOne) {
    $programs = [Environment]::GetFolderPath('Programs')
    if ($programs) {
        foreach ($file in 'Claude Board.lnk', 'Dual Claude.lnk') {
            $path = Join-Path $programs $file
            if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force; Write-Host "Removed: $path" }
        }
    }
    if (Test-Path -LiteralPath (Get-ClaudeBoardDir)) { Write-Host "The board notes were not deleted: $(Get-ClaudeBoardDir)" }
    if (Test-Path -LiteralPath (Get-ClaudeBoardFile)) { Remove-Item -LiteralPath (Get-ClaudeBoardFile) -Force }
}
if ($lastOne) {
    $toolIcon = Join-Path (Get-ClaudeIconDir) 'dual-claude.ico'
    if (Test-Path -LiteralPath $toolIcon) { Remove-Item -LiteralPath $toolIcon -Force }
    foreach ($dir in $installDirs) { Remove-Item -LiteralPath $dir -Recurse -Force; Write-Host "Removed: $dir" }
}

if ($RemoveProfile) {
    # A wrong -DataDir must not delete the main app's data or the user's files.
    $target = $p.DataDir + '\'
    foreach ($keep in $env:USERPROFILE, $env:APPDATA, $env:LOCALAPPDATA, (Join-Path $env:APPDATA 'Claude'), (Join-Path $env:LOCALAPPDATA 'Claude-Data')) {
        if (($keep.TrimEnd('\') + '\').StartsWith($target, [StringComparison]::OrdinalIgnoreCase)) { throw "Not deleted: $($p.DataDir) is not the folder of an extra profile." }
    }
    if ($target.StartsWith((Join-Path $env:LOCALAPPDATA 'Claude-Data\'), [StringComparison]::OrdinalIgnoreCase)) { throw "Not deleted: $($p.DataDir) belongs to the main Claude app." }
    if (Get-ClaudeProfileProcess $p.DataDir) {
        Write-Warning "Profile not removed: Claude is still running with $($p.DataDir). Close it (also in the notification area) and run this again."
    }
    elseif (Test-Path -LiteralPath $p.DataDir) {
        Remove-Item -LiteralPath $p.DataDir -Recurse -Force
        Write-Host "Removed profile: $($p.DataDir)"
    }
}
