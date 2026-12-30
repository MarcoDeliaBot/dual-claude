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
Set-Content "$mods\Appx.psm1" 'function Get-AppxPackage { param($Name) if ($env:FAKE_CLAUDE_PKG) { [pscustomobject]@{ Version = "19.1.0.0"; InstallLocation = $env:FAKE_CLAUDE_PKG; PackageFamilyName = "Claude_test" } } }'

Add-Type -AssemblyName System.Drawing
$bmp = New-Object Drawing.Bitmap(256, 256)
$bmp.Save("$pkgDir\assets\Square44x44Logo.targetsize-256.png")
$bmp.Dispose()
Add-Type -OutputType WindowsApplication -OutputAssembly "$pkgDir\app\Claude.exe" -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @'
using System; using System.IO; using System.Windows.Forms;
static class P { [STAThread] static void Main(string[] a) {
    // One file per process: two of them can start at the same moment.
    File.WriteAllText(Path.Combine(Environment.GetEnvironmentVariable("FAKE_CLAUDE_LOG"), Guid.NewGuid() + ".txt"),
        string.Join("|", a) + "|config=" + Environment.GetEnvironmentVariable("CLAUDE_CONFIG_DIR"));
    File.WriteAllText(Path.Combine(Environment.GetEnvironmentVariable("FAKE_CLAUDE_LOG"), Guid.NewGuid() + ".name"),
        "" + Environment.GetEnvironmentVariable("DUAL_CLAUDE_PROFILE"));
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
Check 'board shortcut' ((New-Object -ComObject WScript.Shell).CreateShortcut("$programs\Claude Board.lnk").TargetPath -eq $board)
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

# The window. The runner has Python, so its warning is not tested here.
$shots = Join-Path $env:RUNNER_TEMP 'shots'; New-Item -ItemType Directory -Force $shots | Out-Null
function Save-Window($Form, $Name) {
    [Windows.Forms.Application]::DoEvents()
    $b = New-Object Drawing.Bitmap($Form.Width, $Form.Height)
    $Form.DrawToBitmap($b, (New-Object Drawing.Rectangle(0, 0, $Form.Width, $Form.Height)))
    $b.Save("$shots\$Name.png"); $b.Dispose()
}
function Find-In($Form, $Name) { $Form.Controls.Find($Name, $true)[0] }
foreach ($lang in 'en-US', 'it-IT', 'es-MX', 'de-DE', 'fr-CA', 'pt-PT', 'zh-TW', 'ja-JP', 'ko-KR', 'pl-PL') {
    $f = & "$scripts\Setup-Window.ps1" -NoShow -Language $lang
    $f.Show(); Save-Window $f $lang
    Check "window in $lang" ((Find-In $f 'go').Text.Length -gt 1 -and (Find-In $f 'frame').Checked -and (Find-In $f 'separate').Checked -and (Find-In $f 'board').Checked -and -not (Find-In $f 'others').Checked)
    $f.Close()
}
$f = & "$scripts\Setup-Window.ps1" -NoShow -Language it
$f.Show()
Check 'the window leaves the skill of the user alone' (-not (Find-In $f 'page').Enabled -and (Find-In $f 'page').Checked)
(Find-In $f 'board').Checked = $false
(Find-In $f 'others').Checked = $true
Check 'other AIs turn the board on' ((Find-In $f 'board').Checked)
(Find-In $f 'wrong').Checked = $true
(Find-In $f 'go').PerformClick()
Save-Window $f 'result'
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
Check 'the notes are never deleted' (Test-Path -LiteralPath "$board\todo\note.md")
Check 'nothing left' (-not (Test-Path "$root\Local\ClaudeSecondary") -and -not (Test-Path -LiteralPath "$root\ClaudeProfiles\app"))

Write-Host ''
if ($failed) { Write-Host "$failed failed"; exit 1 }
Write-Host 'All passed'
