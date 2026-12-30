#Requires -Version 5.1
<#
.SYNOPSIS
    Copies Claude Code chats from one account to another, so you can go on there.

.DESCRIPTION
    The desktop app keeps one small file per Claude Code chat in each account's
    data folder; the conversation itself is in the .claude folder. This copies
    the small files (and the conversations, when the other account has its own
    .claude folder). Nothing is moved or replaced: the chat also stays where it
    was. Go on in one account only, or the two copies grow apart.

    Permissions given in a chat and its connectors are not copied.

.PARAMETER From
    Number of the account to copy from. 1 is the main Claude app.

.PARAMETER To
    Number of the account to copy to. Open its Code tab once before.

.PARAMETER Days
    Only chats used in the last days. Default 30.
#>
param(
    [int]$From = 1,
    [int]$To = 2,
    [int]$Days = 30
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ClaudeProfiles.ps1')
if ($From -eq $To) { throw 'Choose two different accounts.' }

function Get-ChatPlace([int]$Number) {
    if ($Number -eq 1) { $dir = Get-ClaudeMainDataDir; $code = Join-Path $env:USERPROFILE '.claude' }
    else {
        $p = Get-InstalledProfile $Number
        if (-not $p) { throw "Claude $Number is not installed." }
        $dir = $p.DataDir
        $code = Join-Path $env:USERPROFILE $(if ($p.SeparateCode) { ".claude-$Number" } else { '.claude' })
    }
    $root = if ($dir) { Join-Path $dir 'claude-code-sessions' }
    # <account>\<organisation>: the one used last belongs to who is signed in now.
    $store = if ($root -and (Test-Path -LiteralPath $root)) {
        Get-ChildItem -LiteralPath $root -Directory | ForEach-Object { Get-ChildItem -LiteralPath $_.FullName -Directory } |
            Sort-Object { (@($_) + @(Get-ChildItem -LiteralPath $_.FullName -File) | Measure-Object LastWriteTime -Maximum).Maximum } -Descending | Select-Object -First 1
    }
    [pscustomobject]@{ Store = $store; Code = $code }
}

$a = Get-ChatPlace $From
$b = Get-ChatPlace $To
if (-not $a.Store) { throw "No Claude Code chats found in account $From." }
if (-not $b.Store) { throw "Open the Code tab in account $To once, then try again." }

$utf8 = New-Object System.Text.UTF8Encoding($false)
$skip = 'enabledMcpTools', 'remoteMcpServersConfig', 'permissionMode', 'sessionPermissionUpdates', 'alwaysAllowedReasons', 'chromePermissionMode', 'chromeTabGroupId', 'classifierSummaryEnabled'
Remove-TypeData System.Array -ErrorAction SilentlyContinue
$copied = 0
foreach ($file in Get-ChildItem -LiteralPath $a.Store.FullName -Filter 'local_*.json' -File) {
    if ($file.LastWriteTime -lt (Get-Date).AddDays(-$Days)) { continue }
    $target = Join-Path $b.Store.FullName $file.Name
    if (Test-Path -LiteralPath $target) { continue }
    try { $chat = [IO.File]::ReadAllText($file.FullName, $utf8) | ConvertFrom-Json } catch { continue }
    foreach ($key in $skip) { $chat.PSObject.Properties.Remove($key) }
    # The conversation, when the other account does not read the same folder.
    if ($a.Code -ne $b.Code -and $chat.cliSessionId -match '^[\w-]+$') {
        $talk = Get-ChildItem -Path (Join-Path $a.Code 'projects') -Filter "$($chat.cliSessionId).jsonl" -Recurse -File -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $talk) { continue }
        $dir = Join-Path (Join-Path $b.Code 'projects') $talk.Directory.Name
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        if (-not (Test-Path -LiteralPath (Join-Path $dir $talk.Name))) { Copy-Item -LiteralPath $talk.FullName -Destination $dir }
    }
    $json = $chat | ConvertTo-Json -Depth 100 -Compress
    # Whole values only: a folder path may contain the same ID.
    $json = $json.Replace("`"$($a.Store.Parent.Name)`"", "`"$($b.Store.Parent.Name)`"").Replace("`"$($a.Store.Name)`"", "`"$($b.Store.Name)`"")
    [IO.File]::WriteAllText($target, $json, $utf8)
    $copied++
}
Write-Host "Chats copied: $copied"
$copied
