#Requires -Version 5.1
<#
.SYNOPSIS
    Shared functions for the extra Claude desktop profiles. Dot-source this file.

.DESCRIPTION
    Profile 1 is the normal Claude app. Profile N (2, 3, ...) is the same app
    started with --user-data-dir. By default its data folder is
    %USERPROFILE%\ClaudeProfiles\claude-N, outside AppData: the MSIX package
    redirects the files that the app writes in AppData to its private
    LocalCache folder, and extensions then fail to install.

    Windows groups taskbar buttons by AppUserModelID. The windows of profile N
    get their own ID (ClaudeProfiles.ClaudeN) and icon, so profile N has its
    own taskbar button and icon colour. The icon file must be outside AppData
    too: for the windows of the packaged Claude app, the taskbar shows a blank
    icon when the file is in AppData (tested on Windows 11).
#>

# The two apps. ChatGPT is the desktop app that also holds Codex.
$ProfileApps = @{
    Claude  = @{ Package = 'Claude'; Exe = 'app\Claude.exe'; Alias = 'claude-desktop.exe'; Folder = 'claude' }
    ChatGPT = @{ Package = 'OpenAI.Codex'; Exe = 'app\ChatGPT.exe'; Alias = 'chatgpt-desktop.exe'; Folder = 'chatgpt' }
}

function Get-ClaudePackage([string]$App = 'Claude') {
    $pkg = Get-AppxPackage -Name $ProfileApps[$App].Package | Sort-Object { [version]$_.Version } -Descending | Select-Object -First 1
    if (-not $pkg) {
        throw "$App desktop (Microsoft Store / MSIX build) is not installed for this Windows user."
    }
    $pkg
}

# Starts Claude with the given arguments. Some systems refuse to start the exe
# inside WindowsApps ("Access is denied"): then use the alias that the app ships.
function Start-ClaudeApp {
    param([string[]]$Arguments, [string]$App = 'Claude')
    # The install path contains the version number, so it is resolved every time.
    $exe = Join-Path (Get-ClaudePackage $App).InstallLocation $ProfileApps[$App].Exe
    try { Start-Process -FilePath $exe -ArgumentList $Arguments -ErrorAction Stop }
    catch {
        $alias = Join-Path $env:LOCALAPPDATA "Microsoft\WindowsApps\$($ProfileApps[$App].Alias)"
        if (-not (Test-Path -LiteralPath $alias)) { throw }
        Start-Process -FilePath $alias -ArgumentList $Arguments -ErrorAction Stop
    }
}

# Value of --user-data-dir in a command line, or $null. The exact value matters:
# a plain text search for "claude-2" would also find "claude-20".
function Get-UserDataDir([string]$CommandLine) {
    $m = [regex]::Match($CommandLine, '"--user-data-dir=([^"]*)"|--user-data-dir=(?:"([^"]*)"|([^\s"]+))')
    if (-not $m.Success) { return $null }
    ($m.Groups[1].Value + $m.Groups[2].Value + $m.Groups[3].Value).TrimEnd('\')
}

# The running Claude processes that use this data folder.
function Get-ClaudeProfileProcess([string]$DataDir) {
    Get-CimInstance Win32_Process -Filter "Name='Claude.exe' OR Name='ChatGPT.exe'" | Where-Object {
        $_.CommandLine -and [string]::Equals((Get-UserDataDir $_.CommandLine), $DataDir.TrimEnd('\'), [StringComparison]::OrdinalIgnoreCase)
    }
}

# Folder for the icons, outside AppData (see the description above).
function Get-ClaudeIconDir { Join-Path $env:USERPROFILE 'ClaudeProfiles' }

# Folder of the installed scripts. Outside AppData: when Install.ps1 is started
# from inside the Claude app, Windows puts AppData files in a private copy that
# the shortcuts do not see. Until version 2.3 it was the old folder.
function Get-ClaudeInstallDir { Join-Path $env:USERPROFILE 'ClaudeProfiles\app' }
function Get-ClaudeOldInstallDir { Join-Path $env:LOCALAPPDATA 'ClaudeSecondary' }

# The shared board, and the Claude Code skill that explains it to a profile.
# The person can put it somewhere else, for example in a folder that several PCs see.
function Get-ClaudeBoardFile { Join-Path $env:USERPROFILE 'ClaudeProfiles\board-folder.txt' }
function Get-ClaudeBoardDir {
    $file = Get-ClaudeBoardFile
    if (Test-Path -LiteralPath $file) {
        $dir = "$(Get-Content -LiteralPath $file -Encoding UTF8 -TotalCount 1)".Trim()
        if ($dir) { return $dir }
    }
    Join-Path $env:USERPROFILE 'ClaudeProfiles\board'
}

# Adds or removes the board news in the hooks of Claude Code. Everything else in
# settings.json stays; a file that cannot be read is left alone.
function Set-ClaudeBoardHook([string]$ConfigDir, [bool]$On) {
    $file = Join-Path $ConfigDir 'settings.json'
    $mark = 'Get-BoardNews.ps1'
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $text = if (Test-Path -LiteralPath $file) { [IO.File]::ReadAllText($file, $utf8) } else { '' }
    if (-not $On -and -not $text.Contains($mark)) { return }
    try { $settings = if ($text.Trim()) { $text | ConvertFrom-Json } else { New-Object psobject } } catch { $settings = $null }
    if ($settings -isnot [pscustomobject]) { Write-Warning "Not changed, because it is not valid JSON: $file"; return }
    $before = if ($settings.PSObject.Properties['hooks']) { $settings.hooks } else { New-Object psobject }
    $groups = @()
    if ($before.PSObject.Properties['SessionStart']) { $groups = @($before.SessionStart | Where-Object { ($_ | ConvertTo-Json -Depth 20 -Compress) -notlike "*$mark*" }) }
    if ($On) {
        $command = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "{0}"' -f (Join-Path (Get-ClaudeInstallDir) $mark).Replace('\', '/')
        $groups += [pscustomobject]@{ matcher = 'startup|resume|clear'; hooks = @([pscustomobject]@{ type = 'command'; command = $command; timeout = 20 }) }
    }
    if ($groups.Count) { $before | Add-Member -NotePropertyName SessionStart -NotePropertyValue $groups -Force }
    else { $before.PSObject.Properties.Remove('SessionStart') }
    if (@($before.PSObject.Properties).Count) { $settings | Add-Member -NotePropertyName hooks -NotePropertyValue $before -Force }
    else { $settings.PSObject.Properties.Remove('hooks') }
    # Windows PowerShell 5.1 would write some lists as { value, Count }.
    Remove-TypeData System.Array -ErrorAction SilentlyContinue
    $new = $settings | ConvertTo-Json -Depth 100
    [void]($new | ConvertFrom-Json)
    New-Item -ItemType Directory -Force -Path $ConfigDir | Out-Null
    # Written next to it first: Claude Code never sees half a file.
    [IO.File]::WriteAllText("$file.new", $new, $utf8)
    if (Test-Path -LiteralPath $file) { [IO.File]::Replace("$file.new", $file, [NullString]::Value) } else { [IO.File]::Move("$file.new", $file) }
}
function Get-ClaudeBoardSkillDir([string]$ConfigDir) { Join-Path $ConfigDir 'skills\dual-claude-board' }
# The skills folder that Codex, Cursor and other AIs read. Claude does not use it.
function Get-OtherAIsDir { Join-Path $env:USERPROFILE '.agents' }

# Plugins of Claude Code. The desktop app brings its own Claude Code, which can
# install them: no terminal and no other program are needed (but Git is).
$ClaudePlugins = @{
    'background-pills' = 'MarcoDeliaBot/claude-code-background-pills'
    'wrong-once'       = 'MarcoDeliaBot/wrong-once'
}
function Get-ClaudeCodeExe {
    $dirs = @(Get-ClaudeMainDataDir) + @(2..9 | ForEach-Object { $p = Get-InstalledProfile $_; if ($p) { $p.DataDir } })
    $exe = foreach ($d in $dirs | Where-Object { $_ }) { Get-ChildItem -Path (Join-Path $d 'claude-code') -Filter claude.exe -Recurse -Depth 3 -File -ErrorAction SilentlyContinue }
    $exe = $exe | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($exe) { return $exe.FullName }
    $cmd = Get-Command claude -CommandType Application -ErrorAction SilentlyContinue | Where-Object { $_.Source -notlike '*\WindowsApps\*' } | Select-Object -First 1
    if ($cmd) { $cmd.Source }
}
function Get-PluginMarker([string]$ConfigDir, [string]$Name) { Join-Path $ConfigDir "plugins\$Name.installed-by-dual-claude" }
function Test-ClaudePlugin([string]$ConfigDir, [string]$Name) {
    $file = Join-Path $ConfigDir 'plugins\installed_plugins.json'
    (Test-Path -LiteralPath $file) -and [IO.File]::ReadAllText($file).Contains("`"$Name@")
}
# $true when it is as asked. A plugin that the user installed is never touched.
function Set-ClaudePlugin([string]$ConfigDir, [string]$Name, [bool]$On) {
    $marker = Get-PluginMarker $ConfigDir $Name
    $there = Test-ClaudePlugin $ConfigDir $Name
    if ($On -eq $there) { return $true }
    if (-not $On -and -not (Test-Path -LiteralPath $marker)) { return $true }
    $exe = Get-ClaudeCodeExe
    if (-not $exe) { return $false }
    $before = $env:CLAUDE_CONFIG_DIR
    # It writes its progress to the error stream, which would stop this script.
    $ErrorActionPreference = 'SilentlyContinue'
    try {
        $env:CLAUDE_CONFIG_DIR = $ConfigDir
        if ($On) {
            & $exe plugin marketplace add $ClaudePlugins[$Name] 2>&1 | Out-Null
            & $exe plugin install "$Name@$Name" 2>&1 | Out-Null
        }
        else {
            & $exe plugin uninstall "$Name@$Name" 2>&1 | Out-Null
            & $exe plugin marketplace remove $Name 2>&1 | Out-Null
        }
    }
    finally { $env:CLAUDE_CONFIG_DIR = $before }
    $ok = (Test-ClaudePlugin $ConfigDir $Name) -eq $On
    if ($ok -and $On) { Set-Content -LiteralPath $marker -Value 'https://github.com/MarcoDeliaBot/dual-claude' }
    elseif ($ok -and (Test-Path -LiteralPath $marker)) { Remove-Item -LiteralPath $marker -Force }
    $ok
}

# The optional skills in the extras folder. A marker file tells the copies made
# here from a copy the user installed: that one is never replaced or removed.
$ClaudeExtras = 'wrong-once', 'reply-as-page', 'background-pills'
$ExtraMarker = '.installed-by-dual-claude'
function Get-ClaudeExtraState([string]$ConfigDir, [string]$Name) {
    $dir = Join-Path $ConfigDir "skills\$Name"
    if (Test-Path -LiteralPath (Join-Path $dir $ExtraMarker)) { return 'ours' }
    if ((Test-Path -LiteralPath (Get-PluginMarker $ConfigDir $Name)) -and (Test-ClaudePlugin $ConfigDir $Name)) { return 'ours' }
    if (Test-Path -LiteralPath $dir) { return 'user' }
    if (Test-ClaudePlugin $ConfigDir $Name) { return 'user' }
    'none'
}
function Remove-ClaudeExtra([string]$ConfigDir, [string]$Name) {
    if ((Get-ClaudeExtraState $ConfigDir $Name) -ne 'ours') { return }
    if ($ClaudePlugins.ContainsKey($Name)) { [void](Set-ClaudePlugin $ConfigDir $Name $false) }
    $dir = Join-Path $ConfigDir "skills\$Name"
    if (-not (Test-Path -LiteralPath (Join-Path $dir $ExtraMarker))) { return }
    Remove-Item -LiteralPath $dir -Recurse -Force
    Write-Host "Removed: $dir"
}

# The python.exe that Windows ships only opens the Store, and prints no version.
function Test-Python {
    foreach ($cmd in 'python', 'python3') {
        if (-not (Get-Command $cmd -CommandType Application -ErrorAction SilentlyContinue)) { continue }
        $ErrorActionPreference = 'SilentlyContinue'
        $m = [regex]::Match("$(& $cmd --version 2>&1)", 'Python (\d+)\.(\d+)')
        if ($m.Success -and [version]"$($m.Groups[1].Value).$($m.Groups[2].Value)" -ge [version]'3.9') { return $true }
    }
    $false
}

# What is installed for profile N, read back from its launcher, or $null.
function Get-InstalledProfile([int]$Number, [string]$App = 'Claude') {
    $dir = Get-ClaudeInstallDir
    if (-not (Test-Path -LiteralPath $dir)) { return }
    foreach ($file in Get-ChildItem -LiteralPath $dir -Filter '*.vbs') {
        if ($file.BaseName.EndsWith(' - Login') -or $file.BaseName.StartsWith('_')) { continue }
        $text = [IO.File]::ReadAllText($file.FullName).Replace('""', '"')
        if (-not $text.Contains("-AppId `"ClaudeProfiles.$App$Number`"")) { continue }
        $m = [regex]::Match($text, '-DataDir "([^"]+)"')
        $desktop = [Environment]::GetFolderPath('Desktop')
        return [pscustomobject]@{
            Name         = $file.BaseName
            DataDir      = $m.Groups[1].Value
            Frame        = $text.Contains(' -FrameColor ')
            SeparateCode = $text.Contains(' -ConfigDir ')
            KeepOpen     = $text.Contains(' -KeepOpen')
            NoDesktop    = -not ($desktop -and (Test-Path -LiteralPath (Join-Path $desktop "$($file.BaseName).lnk")))
        }
    }
}

# Where the main Claude app keeps its data. It has moved over time.
function Get-ClaudeMainDataDir {
    $family = (Get-ClaudePackage).PackageFamilyName
    foreach ($dir in "$env:LOCALAPPDATA\Claude-Data\$family", "$env:LOCALAPPDATA\Packages\$family\LocalCache\Roaming\Claude", "$env:APPDATA\Claude") {
        if (Test-Path -LiteralPath (Join-Path $dir 'claude-code-sessions')) { return $dir }
    }
}

function Resolve-ClaudeProfile {
    param([int]$Number = 2, [string]$Name, [string]$DataDir, [string]$ProfileName, [string]$App = 'Claude')
    if ($Number -lt 2) { throw "Number 1 is your main $App app. Use 2 or higher." }
    if (-not $Name) { $Name = "$App $Number" }
    # The name becomes a file name, and Windows Script Host expands %...%.
    if ($Name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or $Name.Contains('%')) {
        throw "The name '$Name' contains a character that is not allowed: \ / : * ? `" < > | %"
    }
    if (-not $DataDir) {
        if ($ProfileName) { $DataDir = Join-Path $env:LOCALAPPDATA $ProfileName }
        else { $DataDir = Join-Path $env:USERPROFILE "ClaudeProfiles\$($ProfileApps[$App].Folder)-$Number" }
    }
    # The shortcuts run from another folder, so a relative path must become a full one.
    $DataDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($DataDir)
    if ($DataDir.TrimEnd('\') -eq [IO.Path]::GetPathRoot($DataDir).TrimEnd('\')) { throw 'The data folder cannot be the root of a drive.' }
    [pscustomobject]@{
        Number  = $Number
        Name    = $Name
        DataDir = $DataDir.TrimEnd('\')
        App     = $App
        AppId   = "ClaudeProfiles.$App$Number"
        Icon    = Join-Path (Get-ClaudeIconDir) $(if ($App -eq 'Claude') { "profile-$Number.ico" } else { "chatgpt-$Number.ico" })
    }
}

function Test-InAppData([string]$Path) {
    foreach ($root in $env:LOCALAPPDATA, $env:APPDATA) {
        if ($Path.StartsWith($root.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    $false
}

# Compiled only when it is needed: the app must start even if this fails.
function Initialize-ClaudeTaskbar {
if ('ClaudeTaskbar' -as [type]) { return }
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class ClaudeTaskbar {
    [StructLayout(LayoutKind.Sequential, Pack = 4)]
    public struct PROPERTYKEY { public Guid fmtid; public uint pid; public PROPERTYKEY(Guid g, uint p) { fmtid = g; pid = p; } }

    [StructLayout(LayoutKind.Explicit, Size = 24)]
    public struct PROPVARIANT { [FieldOffset(0)] public ushort vt; [FieldOffset(8)] public IntPtr p; }

    [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IPropertyStore {
        [PreserveSig] int GetCount(out uint c);
        [PreserveSig] int GetAt(uint i, out PROPERTYKEY k);
        [PreserveSig] int GetValue(ref PROPERTYKEY k, out PROPVARIANT v);
        [PreserveSig] int SetValue(ref PROPERTYKEY k, ref PROPVARIANT v);
        [PreserveSig] int Commit();
    }

    [DllImport("shell32.dll")]
    static extern int SHGetPropertyStoreForWindow(IntPtr hwnd, ref Guid riid, [MarshalAs(UnmanagedType.Interface)] out IPropertyStore ps);

    public delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern int GetWindowTextLength(IntPtr h);
    [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int cmd);
    [DllImport("ole32.dll")] static extern int PropVariantClear(ref PROPVARIANT pv);

    static readonly Guid FMT = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3");

    static void SetStr(IPropertyStore ps, uint pid, string s) {
        PROPERTYKEY k = new PROPERTYKEY(FMT, pid);
        PROPVARIANT v = new PROPVARIANT();
        v.vt = 31; v.p = Marshal.StringToCoTaskMemUni(s);
        int hr = ps.SetValue(ref k, ref v);
        PropVariantClear(ref v);
        if (hr != 0) Marshal.ThrowExceptionForHR(hr);
    }

    public static string GetStr(IntPtr h, uint pid) {
        IPropertyStore ps; Guid iid = typeof(IPropertyStore).GUID;
        if (SHGetPropertyStoreForWindow(h, ref iid, out ps) != 0) return null;
        try {
            PROPERTYKEY k = new PROPERTYKEY(FMT, pid); PROPVARIANT v;
            if (ps.GetValue(ref k, out v) != 0) return null;
            string s = (v.vt == 31) ? Marshal.PtrToStringUni(v.p) : null;
            PropVariantClear(ref v);
            return s;
        } finally { Marshal.ReleaseComObject(ps); }
    }

    public static List<IntPtr> WindowsOf(uint[] pids) {
        List<IntPtr> list = new List<IntPtr>();
        EnumWindows(delegate(IntPtr h, IntPtr l) {
            uint pid; GetWindowThreadProcessId(h, out pid);
            if (Array.IndexOf(pids, pid) >= 0 && IsWindowVisible(h) && GetWindowTextLength(h) > 0) list.Add(h);
            return true;
        }, IntPtr.Zero);
        return list;
    }

    public static void ApplyToWindow(IntPtr h, string aumid, string relaunchCmd, string name, string icon, bool refresh) {
        IPropertyStore ps; Guid iid = typeof(IPropertyStore).GUID;
        int hr = SHGetPropertyStoreForWindow(h, ref iid, out ps);
        if (hr != 0) Marshal.ThrowExceptionForHR(hr);
        // Already done and still the same: do not make the window flicker.
        if (GetStr(h, 5) == aumid && GetStr(h, 2) == relaunchCmd && GetStr(h, 3) == icon && GetStr(h, 4) == name) {
            Marshal.ReleaseComObject(ps);
            return;
        }
        try {
            SetStr(ps, 2, relaunchCmd);
            SetStr(ps, 4, name);
            SetStr(ps, 3, icon);
            SetStr(ps, 5, aumid);
            ps.Commit();
        } finally { Marshal.ReleaseComObject(ps); }
        if (refresh) { ShowWindow(h, 0); System.Threading.Thread.Sleep(200); ShowWindow(h, 8); }
    }
}
'@
}

# Gives the windows of the instance that uses $DataDir their own taskbar button.
# Windows forgets this when the window closes, so the launcher runs it at every start.
function Set-ClaudeWindowAppId {
    param([string]$DataDir, [string]$AppId, [string]$Name, [string]$Icon,
          [string]$Relaunch, [int]$WaitSec = 0, [switch]$Refresh)
    Initialize-ClaudeTaskbar
    $deadline = (Get-Date).AddSeconds($WaitSec)
    do {
        $ids = @(Get-ClaudeProfileProcess $DataDir |
            ForEach-Object { [uint32]$_.ProcessId })
        $windows = @()
        if ($ids.Count -gt 0) { $windows = @([ClaudeTaskbar]::WindowsOf([uint32[]]$ids)) }
        if ($windows.Count -gt 0) { break }
        Start-Sleep -Milliseconds 500
    } while ((Get-Date) -lt $deadline)
    foreach ($h in $windows) {
        [ClaudeTaskbar]::ApplyToWindow($h, $AppId, $Relaunch, $Name, "$Icon,0", [bool]$Refresh)
    }
    $windows.Count
}

# Icon colour of profile N: 2 blue, 3 green, 4 purple, 5 and more grey.
function Get-ProfileColorMatrix([int]$Number) {
    $m = New-Object System.Drawing.Imaging.ColorMatrix
    switch ($Number) {
        2 { $m.Matrix00 = 0; $m.Matrix22 = 0; $m.Matrix20 = 1; $m.Matrix02 = 1 }
        3 { $m.Matrix00 = 0; $m.Matrix11 = 0; $m.Matrix10 = 1; $m.Matrix01 = 1 }
        4 { $m.Matrix00 = 0; $m.Matrix11 = 0; $m.Matrix22 = 0; $m.Matrix10 = 1; $m.Matrix21 = 1; $m.Matrix02 = 1 }
        default {
            $m.Matrix00 = 0.3;  $m.Matrix01 = 0.3;  $m.Matrix02 = 0.3
            $m.Matrix10 = 0.59; $m.Matrix11 = 0.59; $m.Matrix12 = 0.59
            $m.Matrix20 = 0.11; $m.Matrix21 = 0.11; $m.Matrix22 = 0.11
        }
    }
    $m
}

# The same colours for the frame: Claude's orange after the matrix above.
function Get-ProfileColor([int]$Number) {
    switch ($Number) { 2 { '#5777D9' } 3 { '#77D957' } 4 { '#7757D9' } default { '#919191' } }
}

# The package folder name contains the version and is deleted on every Claude
# update, so an icon that points into it turns blank. Build a copy that stays.
# Every frame is a PNG (supported since Windows Vista).
function New-ClaudeProfileIcon {
    param([string]$AssetsDir, [string]$Path, [int]$Number, [string]$App = 'Claude')
    Add-Type -AssemblyName System.Drawing
    $attr = New-Object System.Drawing.Imaging.ImageAttributes
    $attr.SetColorMatrix((Get-ProfileColorMatrix $Number))
    # ChatGPT's logo has no colour to change: the white one goes on a coloured disc.
    $suffix = if ($App -eq 'Claude') { '' } else { '_altform-unplated' }
    $big = Join-Path $AssetsDir "Square44x44Logo.targetsize-256$suffix.png"
    if (-not (Test-Path $big)) { throw "No icon images found in $AssetsDir" }
    $images = foreach ($size in 16, 24, 32, 48, 64, 256) {
        # Use the image made for this size when the package has it.
        $file = Join-Path $AssetsDir "Square44x44Logo.targetsize-$size$suffix.png"
        if (-not (Test-Path $file)) { $file = $big }
        $src = New-Object System.Drawing.Bitmap($file)
        $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $box = New-Object System.Drawing.Rectangle(0, 0, $size, $size)
        if ($App -eq 'Claude') { $g.DrawImage($src, $box, 0, 0, $src.Width, $src.Height, [System.Drawing.GraphicsUnit]::Pixel, $attr) }
        else {
            $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
            $brush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml((Get-ProfileColor $Number)))
            $g.FillEllipse($brush, 0, 0, $size - 1, $size - 1); $brush.Dispose()
            $pad = [int]($size * 0.14)
            $g.DrawImage($src, $pad, $pad, $size - 2 * $pad, $size - 2 * $pad)
        }
        $g.Dispose(); $src.Dispose()
        $ms = New-Object IO.MemoryStream
        $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
        $bmp.Dispose()
        @{ Size = $size; Bytes = $ms.ToArray() }
    }
    $images = @($images)

    $out = New-Object IO.MemoryStream
    $w = New-Object IO.BinaryWriter($out)
    $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$images.Count)
    $offset = 6 + 16 * $images.Count
    foreach ($i in $images) {
        $dim = if ($i.Size -ge 256) { 0 } else { $i.Size }
        $w.Write([byte]$dim); $w.Write([byte]$dim); $w.Write([byte]0); $w.Write([byte]0)
        $w.Write([uint16]1); $w.Write([uint16]32)
        $w.Write([uint32]$i.Bytes.Length); $w.Write([uint32]$offset)
        $offset += $i.Bytes.Length
    }
    foreach ($i in $images) { $w.Write($i.Bytes) }
    $w.Flush()
    [IO.File]::WriteAllBytes($Path, $out.ToArray())
}
