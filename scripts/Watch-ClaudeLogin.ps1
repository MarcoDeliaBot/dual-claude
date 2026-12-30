#Requires -Version 5.1
<#
.SYNOPSIS
    Forwards the browser sign-in hand-off to the secondary Claude instance.

.DESCRIPTION
    After you sign in in the browser, the browser hands the result back to the
    app with a claude://login/... link. On the Microsoft Store (MSIX) build,
    Windows opens that link through the package's protocol registration, which
    ignores HKCU\Software\Classes\claude and always starts the app without a
    custom --user-data-dir, so the link reaches the MAIN instance and the
    secondary one never gets signed in.

    This script watches, for a limited time, for Claude.exe processes started
    with a claude://login/ link and starts the secondary instance with the same
    link. Electron's single-instance lock then hands the link to the running
    secondary window, which completes the sign-in.

    Only claude://login/ links are forwarded. The query string (one-time codes)
    is never written to the log or to the console.

.PARAMETER DataDir
    Full path of the data folder of the secondary instance.

.PARAMETER ProfileName
    Version 1 option: data folder name under %LOCALAPPDATA%. Used only when
    -DataDir is not given.

.PARAMETER ConfigDir
    Same as in Start-ClaudeSecondary.ps1.

.PARAMETER Minutes
    How long to listen before exiting on its own.
#>
param(
    [string]$DataDir,
    [string]$ProfileName = 'Claude-Second',
    [string]$ConfigDir,
    [int]$Minutes = 10
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ClaudeProfiles.ps1')

Get-ClaudePackage | Out-Null
if ($ConfigDir) { $env:CLAUDE_CONFIG_DIR = $ConfigDir }
$dataDir = if ($DataDir) { $DataDir.TrimEnd('\') } else { Join-Path $env:LOCALAPPDATA $ProfileName }
$logFile = Join-Path $env:TEMP 'claude-secondary-login.log'

# Two listeners can touch the same file at the same moment: try again, and never
# stop listening because of it.
function Invoke-WithRetry([scriptblock]$Action) {
    foreach ($try in 1..20) {
        try { & $Action; return } catch { Start-Sleep -Milliseconds 50 }
    }
}

function Write-Log([string]$Message) {
    $line = '{0} {1}' -f (Get-Date -Format 'HH:mm:ss'), $Message
    Write-Host $line
    Invoke-WithRetry { Add-Content -LiteralPath $logFile -Value $line -Encoding UTF8 -ErrorAction Stop }
}

function Get-LoginProcess {
    Get-CimInstance Win32_Process `
        -Filter "Name='Claude.exe' AND CommandLine LIKE '%claude://login/%'" `
        -ErrorAction SilentlyContinue
}

# Only one listener at a time: with two, both would take the same link. The
# newest one writes its process ID here, and the older one then stops.
$ownerFile = Join-Path $env:TEMP 'claude-secondary-login.pid'
Invoke-WithRetry { Set-Content -LiteralPath $ownerFile -Value $PID -ErrorAction Stop }

# A Claude that is already running may still have an old link in its command line.
$seen = @{}
foreach ($p in Get-LoginProcess) { $seen[$p.ProcessId] = $true }
$deadline = (Get-Date).AddMinutes($Minutes)
Write-Log "Listening for the Claude sign-in link for $Minutes minutes (data folder: $dataDir)."

while ((Get-Date) -lt $deadline) {
    $owner = Get-Content -LiteralPath $ownerFile -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($owner -and $owner -ne "$PID") {
        Write-Log 'Another sign-in forwarder was opened: this one stops.'
        return
    }

    foreach ($p in Get-LoginProcess) {
        if ($seen.ContainsKey($p.ProcessId)) { continue }
        $seen[$p.ProcessId] = $true

        # Windows opens the link without a data folder. A launch that has one
        # comes from this script, for this profile or for another one.
        if (Get-UserDataDir $p.CommandLine) { continue }

        $match = [regex]::Match($p.CommandLine, 'claude://login/[^"\s]+')
        if (-not $match.Success) { continue }

        $url = $match.Value
        Start-ClaudeApp "--user-data-dir=`"$dataDir`"", '--', "`"$url`""
        Write-Log ('Forwarded to the secondary instance: {0}' -f ($url -split '\?')[0])
    }
    Start-Sleep -Milliseconds 100
}

Write-Log 'Stopped listening.'
