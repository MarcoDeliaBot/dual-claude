#Requires -Version 5.1
# Runs every script against a fake Claude package: a small Claude.exe that opens
# a window and writes down how it was started. Made for a throwaway machine
# (GitHub Actions): it creates and removes shortcuts named "Claude 2", "Claude 20".
$ErrorActionPreference = 'Stop'
if (-not $env:CI) { throw 'These tests touch real shortcuts. Run them on GitHub Actions.' }

$repo = Split-Path $PSScriptRoot
$scripts = Join-Path $repo 'scripts'
$failed = 0
function Check([string]$What, $Ok) {
    if ($Ok) { Write-Host "ok    $What" } else { Write-Host "FAIL  $What"; $script:failed++ }
}
function WaitFor([scriptblock]$Test, [int]$Seconds = 40) {
    $end = (Get-Date).AddSeconds($Seconds)
    while ((Get-Date) -lt $end) { if (& $Test) { return $true }; Start-Sleep -Milliseconds 300 }
    $false
}

foreach ($f in Get-ChildItem $scripts -Filter *.ps1) {
    $errors = $null
    [void][Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$null, [ref]$errors)
    Check "$($f.Name) parses" ($errors.Count -eq 0)
}

# A home folder with a space and an accented letter.
$root = Join-Path $env:RUNNER_TEMP ('Jos' + [char]0xE9 + ' Test')
$pkgDir = Join-Path $root 'pkg'
$mods = Join-Path $root 'modules\Appx'
$starts = Join-Path $root 'starts'
New-Item -ItemType Directory -Force "$pkgDir\app", "$pkgDir\assets", $mods, $starts, "$root\Local", "$root\Roaming",
    "$root\Desktop", "$root\AppData\Roaming\Microsoft\Windows\Start Menu\Programs" | Out-Null
$env:USERPROFILE = $root
$env:LOCALAPPDATA = "$root\Local"
$env:APPDATA = "$root\Roaming"
$env:FAKE_CLAUDE_LOG = $starts
$env:FAKE_CLAUDE_PKG = $pkgDir
$env:PSModulePath = (Split-Path $mods) + ';' + $env:PSModulePath
$env:FAKE_CLAUDE_VERSION = "$root\version.txt"
Set-Content $env:FAKE_CLAUDE_VERSION '19.1.0.0'
Set-Content "$mods\Appx.psm1" 'function Get-AppxPackage { param($Name) if ($env:FAKE_CLAUDE_PKG) { [pscustomobject]@{ Version = (Get-Content $env:FAKE_CLAUDE_VERSION); InstallLocation = $env:FAKE_CLAUDE_PKG; PackageFamilyName = "$($Name)_test" } } }'

Add-Type -AssemblyName System.Drawing
$bmp = New-Object Drawing.Bitmap(256, 256)
$bmp.Save("$pkgDir\assets\Square44x44Logo.targetsize-256.png")
$bmp.Save("$pkgDir\assets\Square44x44Logo.targetsize-256_altform-unplated.png")
$bmp.Dispose()
Add-Type -OutputType WindowsApplication -OutputAssembly "$pkgDir\app\Claude.exe" -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @'
using System; using System.IO; using System.Windows.Forms;
static class P { [STAThread] static void Main(string[] a) {
    // One file per process: two of them can start at the same moment.
    File.WriteAllText(Path.Combine(Environment.GetEnvironmentVariable("FAKE_CLAUDE_LOG"), Guid.NewGuid() + ".txt"),
        string.Join("|", a) + "|config=" + Environment.GetEnvironmentVariable("CLAUDE_CONFIG_DIR"));
    File.WriteAllText(Path.Combine(Environment.GetEnvironmentVariable("FAKE_CLAUDE_LOG"), Guid.NewGuid() + ".name"),
        "" + Environment.GetEnvironmentVariable("DUAL_CLAUDE_PROFILE") + Environment.GetEnvironmentVariable("CODEX_HOME"));
    Application.Run(new Form { Text = "Claude", Width = 800, Height = 600 });
} }
'@
$exe = "$pkgDir\app\Claude.exe"
function Get-Starts { Get-ChildItem -LiteralPath $starts -Filter *.txt | ForEach-Object { [IO.File]::ReadAllText($_.FullName) } }
function Stop-Fake { Get-Process Claude -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1 }

. "$scripts\ClaudeProfiles.ps1"
Initialize-ClaudeTaskbar
Check 'the fake package is used' ((Get-ClaudePackage).InstallLocation -eq $pkgDir)
Check 'data folder, quoted value' ((Get-UserDataDir 'Claude.exe --user-data-dir="C:\a b\claude-2" -- "x"') -eq 'C:\a b\claude-2')
Check 'data folder, quoted argument' ((Get-UserDataDir 'Claude.exe "--user-data-dir=C:\a b\claude-2" --type=gpu') -eq 'C:\a b\claude-2')
Check 'data folder, no quotes' ((Get-UserDataDir 'Claude.exe --user-data-dir=C:\a\claude-20 --x') -eq 'C:\a\claude-20')
Check 'data folder, none' ($null -eq (Get-UserDataDir 'Claude.exe -- "claude://login/x"'))
foreach ($bad in 'a/b', '50%', 'a"b') {
    $threw = $false; try { Resolve-ClaudeProfile -Name $bad | Out-Null } catch { $threw = $true }
    Check "name $bad is refused" $threw
}
$threw = $false; try { Resolve-ClaudeProfile -DataDir 'D:\' | Out-Null } catch { $threw = $true }
Check 'a drive root is refused' $threw
Push-Location $root
Check 'a relative data folder becomes a full path' ((Resolve-ClaudeProfile -DataDir 'work').DataDir -eq "$root\work")
Pop-Location

New-Item -ItemType Directory -Force "$root\Local\ClaudeSecondary" | Out-Null
Set-Content "$root\Local\ClaudeSecondary\Claude 2.vbs" 'old'
& "$scripts\Install.ps1" -Number 2 -SeparateCode -Frame -Board
Check 'a button pinned with an older version still works' ((Get-Content "$root\Local\ClaudeSecondary\Claude 2.vbs" -Raw) -like '*ClaudeProfiles\app\Start-ClaudeSecondary.ps1*FrameColor*')
& "$scripts\Install.ps1" -Number 20 -NoDesktop
$programs = [Environment]::GetFolderPath('Programs')
Check 'shortcuts created' ((Test-Path "$programs\Claude 2.lnk") -and (Test-Path "$programs\Claude 2 - Login.lnk"))
$board = "$root\ClaudeProfiles\board"
Check 'board folders' (@('todo', 'taken', 'done' | Where-Object { Test-Path -LiteralPath "$board\$_" }).Count -eq 3)
$skills = @("$root\.claude\skills\dual-claude-board\SKILL.md", "$root\.claude-2\skills\dual-claude-board\SKILL.md")
foreach ($f in $skills) {
    $text = [IO.File]::ReadAllText($f)
    Check "board skill: $f" ($text.StartsWith("---") -and $text.Contains("the folder ``$board``") -and -not $text.Contains('{{') -and $text.Contains([string][char]0x767D))
}
Check 'board README has the rules, no header' ([IO.File]::ReadAllText("$board\README.md").StartsWith('# Shared board'))
Check 'board shortcut' ((New-Object -ComObject WScript.Shell).CreateShortcut("$programs\Claude Board.lnk").Arguments -like '*_board.vbs*')
Check 'shortcut of the accounts window' (Test-Path "$programs\Dual Claude.lnk")
Check 'no other PCs in the skill unless asked' (-not [IO.File]::ReadAllText($skills[0]).Contains('Other PCs') -and -not [IO.File]::ReadAllText($skills[0]).Contains('{{'))
Set-Content -LiteralPath "$board\todo\note.md" 'keep me'
& "$scripts\Install.ps1" -Number 2 -SeparateCode -Frame -Board | Out-Null
Check 'installing again keeps the notes' ((Get-Content -LiteralPath "$board\todo\note.md") -eq 'keep me')
Check 'icon created' ((Get-Item "$root\ClaudeProfiles\profile-2.ico").Length -gt 100)

# The board for other AIs, and the extra skills: on, off, left alone.
$other = "$root\.agents\skills\dual-claude-board\SKILL.md"
$wrong = "$root\.claude\skills\wrong-once"; $wrong2 = "$root\.claude-2\skills\wrong-once"; $page = "$root\.claude\skills\reply-as-page"
Check 'nothing for other AIs unless asked' (-not (Test-Path -LiteralPath "$root\.agents") -and -not (Test-Path -LiteralPath $wrong) -and -not (Test-Path -LiteralPath $page))
New-Item -ItemType Directory -Force $page | Out-Null; Set-Content "$page\SKILL.md" 'mine'
& "$scripts\Install.ps1" -Number 2 -SeparateCode -Frame -OtherAIs -WrongOnce -ReplyAsPage | Out-Null
Check 'the board for other AIs' ([IO.File]::ReadAllText($other).Contains('another AI'))
Check 'wrong-once in both folders' ((Test-Path "$wrong\scripts\ledger.py") -and (Test-Path "$wrong2\scripts\ledger.py"))
Check 'reply-as-page in the own folder' (Test-Path "$root\.claude-2\skills\reply-as-page\assets\template.html")
Check 'a skill of the user is not replaced' ((Get-Content "$page\SKILL.md") -eq 'mine')
& "$scripts\Install.ps1" -Number 2 -SeparateCode -Frame | Out-Null
Check 'left out means unchanged' ((Test-Path -LiteralPath $other) -and (Test-Path -LiteralPath $wrong) -and (Test-Path -LiteralPath $skills[0]))
& "$scripts\Install.ps1" -Number 2 -SeparateCode -Frame -OtherAIs:$false -WrongOnce:$false -ReplyAsPage:$false | Out-Null
Check 'turned off for both folders' (-not (Test-Path -LiteralPath $other) -and -not (Test-Path -LiteralPath $wrong) -and -not (Test-Path -LiteralPath $wrong2))
Check 'the board stays' (Test-Path -LiteralPath $skills[0])
Check 'a skill of the user is not removed' ((Get-Content "$page\SKILL.md") -eq 'mine')

# The window, dot-sourced so that its buttons still work here. The runner has Python, so its warning is not tested here.
function Find-In($Form, $Name) { $Form.Controls.Find($Name, $true)[0] }
foreach ($lang in 'en-US', 'it-IT', 'es-MX', 'de-DE', 'fr-CA', 'pt-PT', 'zh-TW', 'ja-JP', 'ko-KR', 'pl-PL') {
    . "$scripts\Setup-Window.ps1" -NoShow -Language $lang; $f = $form
    $f.Show()
    Check "window in $lang" ((Find-In $f 'go').Text.Length -gt 1 -and $f.ClientSize.Width -ge 520 -and (Find-In $f 'frame').Checked -and (Find-In $f 'separate').Checked -and (Find-In $f 'board').Checked -and -not (Find-In $f 'others').Checked)
    $f.Close()
}
. "$scripts\Setup-Window.ps1" -NoShow -Language it; $f = $form
$f.Show()
Check 'the window leaves the skill of the user alone' (-not (Find-In $f 'page').Enabled -and (Find-In $f 'page').Checked)
(Find-In $f 'board').Checked = $false
(Find-In $f 'others').Checked = $true
Check 'other AIs turn the board on' ((Find-In $f 'board').Checked)
(Find-In $f 'wrong').Checked = $true
(Find-In $f 'go').PerformClick()
Write-Host "      $((Find-In $f 'result').Text)"
Check 'the window installs' ((Test-Path -LiteralPath $other) -and (Test-Path -LiteralPath $wrong) -and (Test-Path -LiteralPath $wrong2) -and (Find-In $f 'result').Text.StartsWith('Salvato'))
$now = Get-InstalledProfile 2
Check 'the window keeps frame, folder and name' ($now.Frame -and $now.SeparateCode -and $now.Name -eq 'Claude 2' -and $now.DataDir -eq "$root\ClaudeProfiles\claude-2")
(Find-In $f 'board').Checked = $false
(Find-In $f 'go').PerformClick()
Check 'the window turns the board off, notes stay' (-not (Test-Path -LiteralPath $other) -and -not (Test-Path -LiteralPath $skills[0]) -and -not (Test-Path -LiteralPath $skills[1]) -and -not (Test-Path "$programs\Claude Board.lnk") -and (Test-Path -LiteralPath "$board\todo\note.md"))
$f.Close()
Remove-Item -LiteralPath $page -Recurse -Force
& "$scripts\Install.ps1" -Number 2 -SeparateCode -Frame -OtherAIs -ReplyAsPage | Out-Null

# The rules of the board.
. "$scripts\Board.ps1"
Get-ChildItem "$board\todo", "$board\taken", "$board\done" -File | Remove-Item
$n1 = New-BoardNote -Board $board -Title 'Men? <x> della trattoria' -From 'Marco' -For 'Claude 2' -Text 'uno' -CheckBy 'ChatGPT'
$n2 = New-BoardNote -Board $board -Title 'Men? <x> della trattoria' -From 'Marco' -For 'anyone' -Text 'due'
Check 'two notes with one title do not overwrite each other' ($n1 -ne $n2 -and (Read-BoardNote (Get-Item -LiteralPath $n1)).Text.Contains('uno'))
$read = Read-BoardNote (Get-Item -LiteralPath $n1)
Check 'the note is read back' ($read.Title -eq 'Men? <x> della trattoria' -and $read.For -eq 'Claude 2' -and $read.CheckBy -eq 'ChatGPT' -and $read.State -eq 'todo')
Check 'who a note is for' ((Test-NoteForMe 'Claude 2' 'Claude 2' 'A') -and (Test-NoteForMe 'Claude 2 on A' 'Claude 2' 'A') -and -not (Test-NoteForMe 'Claude 2 on B' 'Claude 2' 'A') -and (Test-NoteForMe 'chiunque' 'Claude 1') -and -not (Test-NoteForMe 'Claude 20' 'Claude 2') -and (Test-NoteForMe 'ChatGPT or Claude 1' 'Claude 1'))
Check 'a note moves once' ((Move-BoardNote $n1 'taken') -and -not (Move-BoardNote $n1 'taken'))
$t1 = "$board\taken\" + (Split-Path $n1 -Leaf)
(Get-Item -LiteralPath $t1).LastWriteTime = (Get-Date).AddHours(-5)
[void]@(Restore-StaleNote $board)
Check 'an old note that was just taken is not given back' ((Test-Path -LiteralPath $t1) -and [IO.File]::ReadAllText($t1).Contains('Taken by: someone'))
[void]@(Restore-StaleNote $board)
Check 'a fresh one stays taken' (Test-Path -LiteralPath $t1)
(Get-Item -LiteralPath $t1).LastWriteTime = (Get-Date).AddHours(-3)
[void]@(Restore-StaleNote $board)
Check 'one left half way is free again' ((Test-Path -LiteralPath $n1) -and -not (Test-Path -LiteralPath $t1) -and [IO.File]::ReadAllText($n1).Contains('Back to todo:'))

# Claude Code is told about the notes; the rest of its settings stays.
$settings = "$root\.claude\settings.json"
$mine = '{"model":"x","hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"node \"C:\\a b\\x.js\"","timeout":30}]}],"Stop":[{"hooks":[{"type":"command","command":"y & z < EACUTE"}]}]},"permissions":{"allow":["Bash(ls)"],"deny":[]}}'.Replace('EACUTE', [string][char]0xE9)
[IO.File]::WriteAllText($settings, $mine)
& "$scripts\Install.ps1" -Number 2 -SeparateCode -Frame -BoardNews | Out-Null
& "$scripts\Install.ps1" -Number 2 -SeparateCode -Frame -BoardNews | Out-Null
$j = [IO.File]::ReadAllText($settings) | ConvertFrom-Json
Check 'the news hook is there once, next to the others' (@($j.hooks.SessionStart).Count -eq 2 -and $j.hooks.SessionStart[0].hooks[0].command -eq 'node "C:\a b\x.js"' -and $j.hooks.Stop[0].hooks[0].command -eq ('y & z < ' + [char]0xE9) -and $j.permissions.allow[0] -eq 'Bash(ls)' -and @($j.permissions.deny).Count -eq 0 -and $j.model -eq 'x')
Check 'and in the own folder of profile 2' ([IO.File]::ReadAllText("$root\.claude-2\settings.json").Contains('Get-BoardNews.ps1'))
$hook = $j.hooks.SessionStart[1].hooks[0].command
$env:DUAL_CLAUDE_PROFILE = 'Claude 2'
$said = (& cmd.exe /c $hook) -join "`n"
Check 'the news for Claude 2' ($said -like '*2 note(s) wait for Claude 2*' -and $said -like '*della trattoria*' -and $said -notlike '*<x>*')
$env:DUAL_CLAUDE_PROFILE = $null
$said = (& cmd.exe /c $hook) -join "`n"
Check 'the news for Claude 1' ($said -like '*1 note(s) wait for Claude 1*')
Write-Host "      $said"
[IO.File]::WriteAllText("$root\.claude-2\settings.json", '{ broken')
& "$scripts\Install.ps1" -Number 2 -SeparateCode -Frame -BoardNews:$false 3>&1 | Out-Null
$j = [IO.File]::ReadAllText($settings) | ConvertFrom-Json
Check 'the hook goes, the others stay' (@($j.hooks.SessionStart).Count -eq 1 -and @($j.hooks.Stop).Count -eq 1)
Check 'settings that are not valid are left alone' ([IO.File]::ReadAllText("$root\.claude-2\settings.json") -eq '{ broken')
Remove-Item -LiteralPath "$root\.claude-2\settings.json"

# A board on a network folder.
$share = "\\localhost\$($root.Substring(0,1))`$" + $root.Substring(2) + '\shared board'
& "$scripts\Install.ps1" -Number 2 -SeparateCode -Frame -BoardDir $share | Out-Null
$text = [IO.File]::ReadAllText($skills[0])
Check 'the board moves to a network folder, with its notes' ((Get-ClaudeBoardDir) -eq $share -and (Test-Path -LiteralPath "$share\todo\$(Split-Path $n1 -Leaf)") -and -not (Test-Path -LiteralPath $n1))
Check 'the skill knows the folder and this PC' ($text.Contains($share) -and $text.Contains("on $env:COMPUTERNAME") -and -not [IO.File]::ReadAllText("$share\README.md").Contains($env:COMPUTERNAME))
$n3 = New-BoardNote -Board $share -Title 'Una sola volta' -From 'x' -For 'anyone' -Text 'z'
$jobs = 1..6 | ForEach-Object { Start-Job -ArgumentList "$scripts\Board.ps1", $n3 -ScriptBlock { param($f, $n) . $f; Move-BoardNote $n 'taken' } }
$won = @($jobs | Wait-Job | Receive-Job | Where-Object { $_ }).Count
Check 'six programs, one takes the note' ($won -eq 1)
$jobs | Remove-Job
& "$scripts\Install.ps1" -Number 2 -SeparateCode -Frame -BoardDir '' | Out-Null
Check 'and back' ((Get-ClaudeBoardDir) -eq $board -and (Test-Path -LiteralPath $n1) -and -not [IO.File]::ReadAllText($skills[0]).Contains('Other PCs'))

# The PC that holds the board is off.
$offFile = Get-ClaudeBoardFile
Set-Content -LiteralPath $offFile -Value '\\192.0.2.1\d\board' -Encoding UTF8
$watch = [Diagnostics.Stopwatch]::StartNew(); powershell.exe -NoProfile -Command 1 | Out-Null; Write-Host "DBG start $($watch.ElapsedMilliseconds)"
$watch.Restart(); $x = powershell.exe -NoProfile -ExecutionPolicy Bypass -Command ". '$scripts\ClaudeProfiles.ps1'; `$s=[Diagnostics.Stopwatch]::StartNew(); . '$scripts\Board.ps1'; `$s.ElapsedMilliseconds; `$b=Get-ClaudeBoardDir; `$b; `$s.ElapsedMilliseconds; Test-BoardReachable `$b; `$s.ElapsedMilliseconds"; Write-Host "DBG $($x -join ' | ') all $($watch.ElapsedMilliseconds)"
$watch = [Diagnostics.Stopwatch]::StartNew()
$said = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$scripts\Get-BoardNews.ps1") -join ''
Check "news with the other PC off: quick and silent ($([int]$watch.Elapsed.TotalSeconds) s)" (-not $said -and $LASTEXITCODE -eq 0 -and $watch.Elapsed.TotalSeconds -lt 12)
$boardOff = $false
. "$scripts\Show-Board.ps1" -NoShow -Language it
Check 'the board window says that the folder is not there' ($boardOff -and $bt.boardOff)
Remove-Item -LiteralPath $offFile

# The board window.
foreach ($lang in 'en-US', 'it-IT', 'es-MX', 'de-DE', 'fr-CA', 'pt-PT', 'zh-TW', 'ja-JP', 'ko-KR') {
    . "$scripts\Show-Board.ps1" -NoShow -Language $lang
    Check "board window in $lang" ($ui.add.Content -and $ui.todoHead.Text -match '2$' -and $ui.takenHead.Text -match '1$')
}
. "$scripts\Show-Board.ps1" -NoShow -Language it
$click = { param($b) $b.RaiseEvent((New-Object Windows.RoutedEventArgs([Windows.Controls.Primitives.ButtonBase]::ClickEvent))) }
$ui.search.Text = 'TRATTORIA'
Check 'the search finds, also with other capitals' ($ui.todoList.Items.Count -eq 2 -and $ui.takenList.Items.Count -eq 0)
$ui.search.Text = ''
& $click $ui.add
$ui.newTitle.Text = 'Dalla finestra'; $ui.newText.Text = "riga`r`naltra"; $ui.newFor.SelectedItem = 'ChatGPT'; $ui.newCheck.SelectedItem = 'Claude 1'
& $click $ui.save
$made = Get-BoardNote $board 'todo' | Where-Object { $_.Title -eq 'Dalla finestra' }
Check 'the window writes a note' ($made.For -eq 'ChatGPT' -and $made.CheckBy -eq 'Claude 1' -and $made.Text.Contains('altra') -and $ui.todoList.Items.Count -eq 3)
$ui.takenList.SelectedIndex = 0
Check 'a click shows the note' ($ui.side.Visibility -eq 'Visible' -and $ui.noteTitle.Text -eq 'Una sola volta' -and $ui.back.Visibility -eq 'Visible')
& $click $ui.back
Check 'the window gives a note back' ($ui.takenList.Items.Count -eq 0 -and $ui.todoList.Items.Count -eq 4)
[void](Move-BoardNote $made.Path 'done')
Update-Board
$ui.doneList.SelectedIndex = 0
& $click $ui.check
Check 'the window asks for a check' ($ui.newTitle.Text -eq 'Check: Dalla finestra' -and $ui.newText.Text.Contains('\done\'))
[IO.File]::AppendAllText("$board\done\$(Split-Path $made.Path -Leaf)", "`r`nChecked by: Claude 1, 2026-12-31 08:00: OK`r`n")
Update-Board
Check 'a checked note shows it' ($ui.doneList.Items[0].Mark -like '*Controllato')
Check 'the window has its icon' ([bool]$window.Icon)
$window.Close()
Get-ChildItem "$board\todo", "$board\taken", "$board\done" -File | Remove-Item
Set-Content -LiteralPath "$board\todo\note.md" 'keep me'

# A second ChatGPT: own data, own CODEX_HOME, no sign-in shortcut.
Copy-Item "$pkgDir\app\Claude.exe" "$pkgDir\app\ChatGPT.exe"
& "$scripts\Install.ps1" -App ChatGPT -Number 2 -NoDesktop | Out-Null
$gpt = "$root\ClaudeProfiles\chatgpt-2"
Check 'ChatGPT 2 installed next to Claude 2' ((Test-Path "$programs\ChatGPT 2.lnk") -and -not (Test-Path "$programs\ChatGPT 2 - Login.lnk") -and (Get-InstalledProfile 2).Name -eq 'Claude 2' -and (Get-InstalledProfile 2 ChatGPT).DataDir -eq $gpt)
Start-Process "$programs\ChatGPT 2.lnk"
Check 'ChatGPT 2 starts with its own data' (WaitFor { @(Get-ChildItem -LiteralPath $starts -Filter *.name | Where-Object { [IO.File]::ReadAllText($_.FullName) -eq "$gpt\codex" }).Count -eq 1 })
Check 'ChatGPT 2 is running' (WaitFor { Get-ClaudeProfileProcess $gpt })
Get-Process ChatGPT -ErrorAction SilentlyContinue | Stop-Process -Force
& "$scripts\Uninstall.ps1" -App ChatGPT -Number 2 -RemoveProfile | Out-Null
Check 'ChatGPT 2 removed, Claude 2 kept' (-not (Test-Path "$programs\ChatGPT 2.lnk") -and -not (Test-Path -LiteralPath $gpt) -and (Test-Path "$programs\Claude 2.lnk") -and (Test-Path -LiteralPath $skills[0]))

# Opened again after an update, not after the person closed it.
& "$scripts\Install.ps1" -Number 30 -NoDesktop -KeepOpen | Out-Null
$d30 = "$root\ClaudeProfiles\claude-30"
Start-Process "$programs\Claude 30.lnk"
Check 'profile 30 starts' (WaitFor { Get-ClaudeProfileProcess $d30 })
Start-Sleep 8
Remove-Item $env:FAKE_CLAUDE_VERSION
Get-ClaudeProfileProcess $d30 | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Sleep 8
Check 'nothing happens while the update runs' (-not (Get-ClaudeProfileProcess $d30))
Set-Content $env:FAKE_CLAUDE_VERSION '19.2.0.0'
Check 'opened again after the update' (WaitFor { Get-ClaudeProfileProcess $d30 } 60)
Start-Sleep 8
Get-ClaudeProfileProcess $d30 | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Sleep 25
Check 'closed by the person: stays closed' (-not (Get-ClaudeProfileProcess $d30))
& "$scripts\Uninstall.ps1" -Number 30 -RemoveProfile | Out-Null

# Claude Code chats from account 1 to 2, which has its own .claude folder.
$c1 = "$root\Local\Claude-Data\Claude_test\claude-code-sessions\acc-1\org-1"; $c2 = "$root\ClaudeProfiles\claude-2\claude-code-sessions\acc-2\org-2"
New-Item -ItemType Directory -Force $c1, $c2, "$root\.claude\projects\p1" | Out-Null
[IO.File]::WriteAllText("$c1\local_a.json", '{"sessionId":"local_a","cliSessionId":"cli-a","cwd":"C:\\org-1\\x","accountUuid":"acc-1","title":"Ciao","alwaysAllowedReasons":["y"],"remoteMcpServersConfig":[{"k":"secret"}],"gitAnchors":[{"b":1}]}')
[IO.File]::WriteAllText("$c1\local_old.json", '{"sessionId":"local_old","cliSessionId":"cli-old"}'); (Get-Item "$c1\local_old.json").LastWriteTime = (Get-Date).AddDays(-60)
Set-Content "$root\.claude\projects\p1\cli-a.jsonl" 'talk'
$count = @(& "$scripts\Copy-ClaudeCodeChats.ps1" -From 1 -To 2)[-1]
$chat = [IO.File]::ReadAllText("$c2\local_a.json")
Check 'the chat is copied, with its conversation' ($count -eq 1 -and $chat.Contains('"Ciao"') -and $chat.Contains('"acc-2"') -and $chat.Contains('C:\\org-1\\x') -and (Test-Path "$root\.claude-2\projects\p1\cli-a.jsonl"))
Check 'without permissions and connectors' (-not $chat.Contains('secret') -and -not $chat.Contains('alwaysAllowedReasons') -and $chat.Contains('"gitAnchors":[{"b":1}]'))
Check 'nothing twice, nothing moved' (@(& "$scripts\Copy-ClaudeCodeChats.ps1" -From 1 -To 2)[-1] -eq 0 -and (Test-Path "$c1\local_a.json"))

# Plugins, through the Claude Code that the app brings: here a stand-in for it.
$cc = "$root\Local\Claude-Data\Claude_test\claude-code\1.0\x"; New-Item -ItemType Directory -Force $cc | Out-Null
Add-Type -OutputType ConsoleApplication -OutputAssembly "$cc\claude.exe" -TypeDefinition @'
using System; using System.IO;
static class C { static int Main(string[] a) {
    string dir = Path.Combine(Environment.GetEnvironmentVariable("CLAUDE_CONFIG_DIR"), "plugins"); Directory.CreateDirectory(dir);
    string f = Path.Combine(dir, "installed_plugins.json"), s = File.Exists(f) ? File.ReadAllText(f) : "";
    Console.Error.WriteLine("progress");
    if (a[1] == "install") File.WriteAllText(f, s + "\"" + a[2] + "\"");
    if (a[1] == "uninstall") File.WriteAllText(f, s.Replace("\"" + a[2] + "\"", ""));
    return 0; } }
'@
& "$scripts\Install.ps1" -Number 2 -SeparateCode -Frame -BackgroundPills -WrongOnce | Out-Null
Check 'plugins installed in both folders' ((Test-ClaudePlugin "$root\.claude" 'background-pills') -and (Test-ClaudePlugin "$root\.claude-2" 'background-pills') -and (Test-ClaudePlugin "$root\.claude" 'wrong-once') -and -not (Test-Path -LiteralPath $wrong))
& "$scripts\Install.ps1" -Number 2 -SeparateCode -Frame -BackgroundPills:$false -WrongOnce:$false | Out-Null
Check 'plugins removed again' (-not (Test-ClaudePlugin "$root\.claude" 'background-pills') -and -not (Test-ClaudePlugin "$root\.claude-2" 'wrong-once'))
[IO.File]::WriteAllText("$root\.claude\plugins\installed_plugins.json", '"background-pills@background-pills"')
& "$scripts\Install.ps1" -Number 2 -SeparateCode -Frame -BackgroundPills:$false | Out-Null
Check 'a plugin of the user stays' ((Test-ClaudePlugin "$root\.claude" 'background-pills') -and (Get-ClaudeExtraState "$root\.claude" 'background-pills') -eq 'user')
Remove-Item "$root\.claude\plugins", "$root\.claude-2\plugins" -Recurse -Force

# The accounts window, from the installed copy: open, remove.
. "$root\ClaudeProfiles\app\Setup-Window.ps1" -NoShow -Language en; $f = $form
$f.Show()
$sel = Find-In $f 'list'
$sel.SelectedIndex = 1
Check 'an account that is not installed has no buttons' (-not (Find-In $f 'open').Visible -and (Find-In $f 'go').Text -eq 'Install')
(Find-In $f 'keep').Checked = $true
(Find-In $f 'go').PerformClick()
Check 'the installed copy adds Claude 3' ((Get-InstalledProfile 3).KeepOpen -and (Find-In $f 'open').Visible -and (Find-In $f 'result').Text.StartsWith('Done'))
(Find-In $f 'remove').PerformClick()
Check 'one click does not remove' ([bool](Get-InstalledProfile 3))
(Find-In $f 'remove').PerformClick()
Check 'the second click removes, the data stays' (-not (Get-InstalledProfile 3) -and (Test-Path -LiteralPath "$root\ClaudeProfiles\claude-3") -and (Get-InstalledProfile 2) -and -not (Find-In $f 'open').Visible)
$sel.SelectedIndex = 8
Check 'ChatGPT 2 is in the list' ($sel.Text -eq 'ChatGPT 2' -and -not (Find-In $f 'separate').Enabled)
$f.Close()
Remove-Item -LiteralPath "$root\ClaudeProfiles\claude-3" -Recurse -Force

# Setup.cmd passes its options on. The empty input answers its final pause.
'' | & "$repo\Setup.cmd" -Number 21 -Name "Claude Work" -NoDesktop
Check 'Setup.cmd works' ((Test-Path "$programs\Claude Work.lnk") -and (Test-Path -LiteralPath "$root\ClaudeProfiles\claude-21"))
& "$scripts\Uninstall.ps1" -Number 21 -Name "Claude Work" -RemoveProfile

# Open both profiles through their real shortcuts.
$d2 = "$root\ClaudeProfiles\claude-2"; $d20 = "$root\ClaudeProfiles\claude-20"
Start-Process "$programs\Claude 20.lnk"
Start-Process "$programs\Claude 2.lnk"
Check 'both profiles start' (WaitFor { (Get-ClaudeProfileProcess $d2) -and (Get-ClaudeProfileProcess $d20) })
Check 'profile 2 does not match profile 20' (@(Get-ClaudeProfileProcess $d2).Count -eq 1)
Check 'separate Claude Code folder for 2' (WaitFor { @(Get-Starts | Where-Object { $_ -like "*claude-2|*" -and $_ -like "*config=$root\.claude-2" }).Count -eq 1 })
Check 'shared Claude Code folder for 20' (WaitFor { @(Get-Starts | Where-Object { $_ -like "*claude-20|config=" }).Count -eq 1 })
Check 'each profile knows its name' (WaitFor {
    $names = @(Get-ChildItem -LiteralPath $starts -Filter *.name | ForEach-Object { [IO.File]::ReadAllText($_.FullName) })
    $names -contains 'Claude 2' -and $names -contains 'Claude 20' })
function Get-AppId($Dir) {
    $ids = [uint32[]]@(Get-ClaudeProfileProcess $Dir | ForEach-Object { $_.ProcessId })
    foreach ($h in [ClaudeTaskbar]::WindowsOf($ids)) { [ClaudeTaskbar]::GetStr($h, 5) }
}
Check 'taskbar ID of 2' (WaitFor { (Get-AppId $d2) -eq 'ClaudeProfiles.Claude2' })
Check 'taskbar ID of 20' (WaitFor { (Get-AppId $d20) -eq 'ClaudeProfiles.Claude20' })

# The frame: around profile 2 only, on top of its window, following it.
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices; using System.Text; using System.Collections.Generic;
public static class W {
    public struct R { public int L, T, Ri, B; }
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
    [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int hh, bool p);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr h, uint c);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    delegate bool P(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(P p, IntPtr l);
    public static IntPtr[] Frames() { var a = new List<IntPtr>(); EnumWindows(delegate(IntPtr h, IntPtr l) {
        var s = new StringBuilder(99); GetWindowText(h, s, 99); if (s.ToString() == "Dual Claude frame" && IsWindowVisible(h)) a.Add(h); return true; }, IntPtr.Zero); return a.ToArray(); }
    public static int Width(IntPtr h) { R r; GetWindowRect(h, out r); return r.Ri - r.L; }
    public static int Height(IntPtr h) { R r; GetWindowRect(h, out r); return r.B - r.T; }
    public static int Top(IntPtr h) { R r; GetWindowRect(h, out r); return r.T; }
    public static int Left(IntPtr h) { R r; GetWindowRect(h, out r); return r.L; }
}
'@
Check 'one frame, for profile 2 only' (WaitFor { [W]::Frames().Count -eq 1 })
Start-Sleep 2
$win = [ClaudeTaskbar]::WindowsOf([uint32[]]@(Get-ClaudeProfileProcess $d2 | ForEach-Object { $_.ProcessId }))[0]
$frame = @([W]::Frames())[0]
Check 'the frame belongs to the window' ($frame -and [W]::GetWindow($frame, 4) -eq $win)
[void][W]::MoveWindow($win, 120, 80, 640, 480, $true)
Check 'the frame follows the window' (WaitFor { [Math]::Abs([W]::Width($frame) - 640) -le 20 -and [Math]::Abs([W]::Left($frame) - 120) -le 12 } 5)
# Nothing else may cover it: move the window of profile 20 away.
$win20 = [ClaudeTaskbar]::WindowsOf([uint32[]]@(Get-ClaudeProfileProcess $d20 | ForEach-Object { $_.ProcessId }))[0]
[void][W]::ShowWindow($win20, 6)
# What is really on the screen: colour on the edges and on the tab, the app inside.
Start-Sleep 1
$fl = [W]::Left($frame); $ft = [W]::Top($frame); $fw = [W]::Width($frame); $fh = [W]::Height($frame)
$shot = New-Object Drawing.Bitmap($fw, $fh)
$gfx = [Drawing.Graphics]::FromImage($shot); $gfx.CopyFromScreen($fl, $ft, 0, 0, $shot.Size); $gfx.Dispose()
function Test-Blue($X, $Y) { $c = $shot.GetPixel($X, $Y); $c.R -eq 0x57 -and $c.G -eq 0x77 -and $c.B -eq 0xD9 }
$mid = [int]($fh / 2)
$sides = [ordered]@{ left = @(1, $mid); right = @(($fw - 2), $mid); top = @(60, 1); bottom = @(60, ($fh - 2)) }
Write-Host ('      ' + (($sides.Keys | ForEach-Object { "$_ $($shot.GetPixel($sides[$_][0], $sides[$_][1]).Name)" }) -join ', ') + ", frame at $fl,$ft")
Check 'the frame is blue on all four sides' ((Test-Blue 1 $mid) -and (Test-Blue ($fw - 2) $mid) -and (Test-Blue 60 1) -and (Test-Blue 60 ($fh - 2)))
Check 'the app shows inside the frame' (-not (Test-Blue 6 $mid) -and -not (Test-Blue ([int]($fw / 2)) $mid))
$row = 0..($fw - 1) | ForEach-Object { $shot.GetPixel($_, 10) }
$blue = @($row | Where-Object { $_.R -eq 0x57 -and $_.G -eq 0x77 -and $_.B -eq 0xD9 }).Count
$white = @($row[([int]($fw / 2) - 25)..([int]($fw / 2) + 25)] | Where-Object { $_.R -gt 200 -and $_.G -gt 200 -and $_.B -gt 200 }).Count
Write-Host "      frame ${fw}x${fh}; row 10: $blue blue, $white light in the middle"
Check 'the tab shows the name' ($blue -gt 15 -and $white -ge 3)
$shot.Dispose()
[void][W]::ShowWindow($win, 0)
Check 'the frame hides with the window' (WaitFor { [W]::Frames().Count -eq 0 } 5)
[void][W]::ShowWindow($win, 5)
Check 'the frame comes back' (WaitFor { [W]::Frames().Count -eq 1 } 5)
Start-Process "$programs\Claude 2.lnk"
Start-Sleep 6
Check 'opening the profile again adds no second frame' ([W]::Frames().Count -eq 1)
# The stand-in has no single-instance lock: close the copy that was just opened.
Get-ClaudeProfileProcess $d2 | Sort-Object CreationDate | Select-Object -Skip 1 | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }

# Sign-in forwarder: an old link is ignored, a new one goes to the newest listener only.
$installed = "$root\ClaudeProfiles\app\Watch-ClaudeLogin.ps1"
function Start-Watch($Dir) {
    Start-Process powershell.exe -PassThru -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$installed`" -DataDir `"$Dir`" -Minutes 3"
}
$log = "$env:TEMP\claude-secondary-login.log"
Start-Process $exe -ArgumentList '--', '"claude://login/old?code=1"'
Start-Sleep 2
$w1 = Start-Watch $d20
[void](WaitFor { (Test-Path $log) -and (Select-String -Path $log -SimpleMatch 'claude-20)' -Quiet) })
$w2 = Start-Watch $d2
Check 'the older listener stops' ($w1.WaitForExit(40000))
Start-Sleep 5
Start-Process $exe -ArgumentList '--', '"claude://login/google-auth?code=SECRET"'
Check 'the link reaches profile 2' (WaitFor { @(Get-Starts | Where-Object { $_ -like '*claude-2|*google-auth?code=SECRET*' }).Count -eq 1 })
Start-Sleep 4
Check 'it is forwarded once' (@(Get-Starts | Where-Object { $_ -like '*user-data-dir*google-auth*' }).Count -eq 1)
Check 'the old link is not forwarded' (@(Get-Starts | Where-Object { $_ -like '*user-data-dir*login/old*' }).Count -eq 0)
Check 'the code is not in the log' (-not (Select-String -Path $log -SimpleMatch 'SECRET' -Quiet))
if (-not $w2.HasExited) { Stop-Process -Id $w2.Id -Force }

# Uninstall.
& "$scripts\Uninstall.ps1" -Number 2 -RemoveProfile
Check 'a running profile is not deleted' (Test-Path -LiteralPath $d2)
Stop-Fake
Check 'the frame closes with the profile' (WaitFor { [W]::Frames().Count -eq 0 } 5)
& "$scripts\Uninstall.ps1" -Number 2 -RemoveProfile
Check 'a closed profile is deleted' (-not (Test-Path -LiteralPath $d2))
Check 'board skill: own copy removed, shared one kept' (-not (Test-Path -LiteralPath $skills[1]) -and (Test-Path -LiteralPath $skills[0]))
Check 'profile 20 is still there' ((Test-Path -LiteralPath $d20) -and (Test-Path "$programs\Claude 20.lnk"))
foreach ($keep in $root, "$root\Local\Claude-Data\claude_1", "$root\Roaming\Claude") {
    New-Item -ItemType Directory -Force -Path $keep | Out-Null
    try { & "$scripts\Uninstall.ps1" -Number 9 -DataDir $keep -RemoveProfile } catch { Write-Host "      $($_.Exception.Message)" }
    Check "never deleted: $keep" (Test-Path -LiteralPath $keep)
}

# Copy a version 1 profile.
New-Item -ItemType Directory -Force "$root\Local\Claude-Second" | Out-Null
Set-Content "$root\Local\Claude-Second\Cookies" 'x'
& "$scripts\Move-ClaudeProfile.ps1" -From Claude-Second -Number 2
Check 'version 1 profile copied' ((Test-Path -LiteralPath "$d2\Cookies") -and (Test-Path "$root\Local\Claude-Second\Cookies"))

# When the exe is refused, the alias is used.
$aliasDir = "$root\Local\Microsoft\WindowsApps"
New-Item -ItemType Directory -Force $aliasDir | Out-Null
Move-Item -LiteralPath $exe "$aliasDir\claude-desktop.exe"
Start-ClaudeApp '--alias-test'
Check 'the alias is used when the exe fails' (WaitFor { @(Get-Starts | Where-Object { $_ -like '--alias-test*' }).Count -eq 1 })
Get-Process claude-desktop -ErrorAction SilentlyContinue | Stop-Process -Force

& "$scripts\Uninstall.ps1" -Number 20 -RemoveProfile
Check 'board skill and shortcut removed with the last profile' (-not (Test-Path -LiteralPath $skills[0]) -and -not (Test-Path "$programs\Claude Board.lnk"))
Check 'extra skills removed with the last profile' (-not (Test-Path -LiteralPath $other) -and -not (Test-Path -LiteralPath $wrong) -and -not (Test-Path -LiteralPath $page))
Check 'the news hook is gone' (-not [IO.File]::ReadAllText($settings).Contains('Get-BoardNews'))
Check 'the notes are never deleted' (Test-Path -LiteralPath "$board\todo\note.md")
Check 'nothing left' (-not (Test-Path "$root\Local\ClaudeSecondary") -and -not (Test-Path -LiteralPath "$root\ClaudeProfiles\app"))

Write-Host ''
if ($failed) { Write-Host "$failed failed"; exit 1 }
Write-Host 'All passed'
