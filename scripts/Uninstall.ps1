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
    [switch]$RemoveProfile
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ClaudeProfiles.ps1')
$p = Resolve-ClaudeProfile -Number $Number -Name $Name -DataDir $DataDir -ProfileName $ProfileName

foreach ($folder in [Environment]::GetFolderPath('Programs'), [Environment]::GetFolderPath('Desktop')) {
    if (-not $folder) { continue }
    foreach ($file in "$($p.Name).lnk", "$($p.Name) - Login.lnk") {
        $path = Join-Path $folder $file
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force; Write-Host "Removed: $path" }
    }
}

$installDir = Join-Path $env:LOCALAPPDATA 'ClaudeSecondary'
foreach ($file in "$($p.Name).vbs", "$($p.Name) - Login.vbs") {
    $path = Join-Path $installDir $file
    if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force }
}
if (Test-Path $p.Icon) { Remove-Item $p.Icon -Force }
# Remove the scripts only when no other installed name still uses them.
if ((Test-Path $installDir) -and -not (Get-ChildItem $installDir -Filter '*.vbs')) {
    Remove-Item $installDir -Recurse -Force
    Write-Host "Removed: $installDir"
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
