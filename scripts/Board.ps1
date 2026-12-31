#Requires -Version 5.1
<#
.SYNOPSIS
    Functions for the shared board. Dot-source this file.

.DESCRIPTION
    A note is a Markdown file, and the folder it is in (todo, taken, done) is
    its state. The AIs work with the files directly, as board\SKILL.md says;
    these functions do the same for the board window and for the news at the
    start of a Claude Code session.
#>

# A taken note that nobody has touched for this long is free again.
$BoardStaleHours = 2
$BoardUtf8 = New-Object System.Text.UTF8Encoding($false)

# Can the board be read now? With a board on another PC that is off, Windows
# waits more than 20 seconds, and nothing can stop it. So first a knock on the
# door of that PC, which gives up after three seconds.
function Test-BoardReachable([string]$Board, [int]$Milliseconds = 3000) {
    $path = $Board
    if ($path -match '^([A-Za-z]):') {
        $map = Get-ItemProperty -LiteralPath "HKCU:\Network\$($Matches[1])" -ErrorAction SilentlyContinue
        if ($map.RemotePath) { $path = $map.RemotePath }
    }
    # WSL, WebDAV and remote desktop folders do not answer at that door.
    if ($path -match '^\\\\([^\\@?.][^\\@]*)\\' -and $Matches[1] -notmatch '^(wsl|tsclient)') {
        $door = New-Object Net.Sockets.TcpClient
        try { if (-not $door.ConnectAsync($Matches[1], 445).Wait($Milliseconds)) { return $false } }
        catch { return $false }
        finally { $door.Close() }
    }
    [IO.Directory]::Exists($Board)
}

function Get-NoteField([string]$Text, [string]$Name) {
    $m = [regex]::Match($Text, "(?im)^[ \t>*-]*$([regex]::Escape($Name))[ \t*]*:[ \t*]*(.+?)[ \t\r]*$")
    if ($m.Success) { $m.Groups[1].Value.Trim(' ', '*', '`') } else { '' }
}

function Read-BoardNote([IO.FileInfo]$File) {
    # Another program may be writing or moving it at this moment.
    try { $text = [IO.File]::ReadAllText($File.FullName, $BoardUtf8) } catch { return }
    $title = [regex]::Match($text, '(?m)^#[ \t]+(.+?)[ \t\r]*$').Groups[1].Value
    if (-not $title) { $title = $File.BaseName }
    [pscustomobject]@{
        State   = $File.Directory.Name
        Title   = $title
        From    = Get-NoteField $text 'From'
        For     = Get-NoteField $text 'For'
        TakenBy = ([regex]::Matches($text, '(?im)^[ \t*]*Taken by[ \t*]*:[ \t*]*(.+?)[ \t\r]*$') | Select-Object -Last 1 | ForEach-Object { ($_.Groups[1].Value -split ',')[0].Trim(' ', '*') })
        CheckBy = Get-NoteField $text 'Check by'
        Checked = Get-NoteField $text 'Checked by'
        Changed = $File.LastWriteTime
        Text    = $text
        Path    = $File.FullName
    }
}

function Get-BoardNote([string]$Board, [string[]]$State = @('todo', 'taken', 'done')) {
    foreach ($s in $State) {
        $dir = Join-Path $Board $s
        if (-not (Test-Path -LiteralPath $dir)) { continue }
        Get-ChildItem -LiteralPath $dir -Filter '*.md' -File | Sort-Object Name | ForEach-Object { Read-BoardNote $_ }
    }
}

# Moves a note, never over another one. $false when someone else was faster.
function Move-BoardNote([string]$Path, [string]$State) {
    $target = Join-Path (Split-Path (Split-Path $Path)) (Join-Path $State (Split-Path $Path -Leaf))
    try { [IO.File]::Move($Path, $target); $true } catch { $false }
}

# Gives back the notes whose AI stopped half way: its chat was closed, its
# credits ran out. Moving a file does not change its date, so a note without a
# fresh "Taken by" line is given one first instead of being taken away.
function Restore-StaleNote([string]$Board, [double]$Hours = $BoardStaleHours) {
    foreach ($note in Get-BoardNote $Board 'taken') {
        $now = Get-Date
        $marks = [regex]::Matches($note.Text, '(?im)^[ \t*]*(Taken by|Back to todo)[ \t*]*:')
        $last = if ($marks.Count) { $marks[$marks.Count - 1].Groups[1].Value } else { '' }
        try {
            if ($last -ne 'Taken by') {
                [IO.File]::AppendAllText($note.Path, "`r`nTaken by: someone, $($now.ToString('yyyy-MM-dd HH:mm'))`r`n", $BoardUtf8)
            }
            elseif (($now - $note.Changed).TotalHours -ge $Hours) {
                if (-not (Move-BoardNote $note.Path 'todo')) { continue }
                $path = Join-Path (Join-Path $Board 'todo') (Split-Path $note.Path -Leaf)
                [IO.File]::AppendAllText($path, "`r`nBack to todo: $($now.ToString('yyyy-MM-dd HH:mm')), no news from $($note.TakenBy) for $([int]$Hours) hours. Look at what is already done before you start.`r`n", $BoardUtf8)
                $note
            }
        }
        catch { }
    }
}

function New-BoardNote {
    param([string]$Board, [string]$Title, [string]$From, [string]$For, [string]$Text, [string]$CheckBy)
    $now = Get-Date
    $slug = ($Title.ToLowerInvariant() -replace '[^\p{L}\p{Nd}]+', '-').Trim('-')
    if ($slug.Length -gt 40) { $slug = $slug.Substring(0, 40).Trim('-') }
    if (-not $slug) { $slug = 'note' }
    $lines = @("# $($Title.Trim())", "From: $From", "For: $For")
    if ($CheckBy) { $lines += "Check by: $CheckBy" }
    $lines += "Written: $($now.ToString('yyyy-MM-dd HH:mm'))", '', $Text.Trim(), ''
    $bytes = $BoardUtf8.GetBytes($lines -join "`r`n")
    foreach ($n in 1..99) {
        $path = Join-Path $Board ('todo\{0}-{1}{2}.md' -f $now.ToString('yyyy-MM-dd-HHmm'), $slug, $(if ($n -gt 1) { "-$n" }))
        # CreateNew fails when the file is there: a note is never overwritten.
        try { $f = [IO.File]::Open($path, 'CreateNew', 'Write') } catch [IO.IOException] { if (Test-Path -LiteralPath $path) { continue }; throw }
        try { $f.Write($bytes, 0, $bytes.Length) } finally { $f.Dispose() }
        return $path
    }
}

# Is this note for me? $Me is "Claude 2". With a board shared between PCs the
# note may also say which one: "Claude 2 on LAPTOP".
function Test-NoteForMe([string]$For, [string]$Me, [string]$Pc = $env:COMPUTERNAME) {
    if (-not $For -or $For -match '^\W*(anyone|anybody|any|all|chiunque|tutti|cualquiera|todos|alle|jeder|n''importe qui|tous|qualquer um)\b' -or $For -match '^\W*(\u4EFB\u4F55|\u8C01|\u6240\u6709|\u8AB0\u3067\u3082|\uB204\uAD6C\uB098)') { return $true }
    foreach ($one in $For -split '\s*(?:,|;|/|&|\+|\bor\b|\band\b)\s*') {
        $m = [regex]::Match($one.Trim(), '^(.*?)(?:\s+on\s+(\S+))?$')
        if ($m.Groups[1].Value -eq $Me -and (-not $m.Groups[2].Success -or $m.Groups[2].Value -eq $Pc)) { return $true }
    }
    $false
}
