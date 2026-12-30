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

function Get-ClaudePackage {
    $pkg = Get-AppxPackage -Name Claude | Sort-Object { [version]$_.Version } -Descending | Select-Object -First 1
    if (-not $pkg) {
        throw 'Claude desktop (Microsoft Store / MSIX build) is not installed for this Windows user.'
    }
    $pkg
}

# Starts Claude with the given arguments. Some systems refuse to start the exe
# inside WindowsApps ("Access is denied"): then use the alias that the app ships.
function Start-ClaudeApp {
    param([string[]]$Arguments)
    # The install path contains the version number, so it is resolved every time.
    $exe = Join-Path (Get-ClaudePackage).InstallLocation 'app\Claude.exe'
    try { Start-Process -FilePath $exe -ArgumentList $Arguments -ErrorAction Stop }
    catch {
        $alias = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\claude-desktop.exe'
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
    Get-CimInstance Win32_Process -Filter "Name='Claude.exe'" | Where-Object {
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
function Get-ClaudeBoardDir { Join-Path $env:USERPROFILE 'ClaudeProfiles\board' }
function Get-ClaudeBoardSkillDir([string]$ConfigDir) { Join-Path $ConfigDir 'skills\dual-claude-board' }
# The skills folder that Codex, Cursor and other AIs read. Claude does not use it.
function Get-OtherAIsDir { Join-Path $env:USERPROFILE '.agents' }

# The optional skills in the extras folder. A marker file tells the copies made
# here from a copy the user installed: that one is never replaced or removed.
$ClaudeExtras = 'wrong-once', 'reply-as-page'
$ExtraMarker = '.installed-by-dual-claude'
function Get-ClaudeExtraState([string]$ConfigDir, [string]$Name) {
    $dir = Join-Path $ConfigDir "skills\$Name"
    if (Test-Path -LiteralPath (Join-Path $dir $ExtraMarker)) { return 'ours' }
    if (Test-Path -LiteralPath $dir) { return 'user' }
    $plugins = Join-Path $ConfigDir 'plugins\installed_plugins.json'
    if ((Test-Path -LiteralPath $plugins) -and [IO.File]::ReadAllText($plugins).Contains("`"$Name@")) { return 'user' }
    'none'
}
function Remove-ClaudeExtra([string]$ConfigDir, [string]$Name) {
    if ((Get-ClaudeExtraState $ConfigDir $Name) -ne 'ours') { return }
    $dir = Join-Path $ConfigDir "skills\$Name"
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
function Get-InstalledProfile([int]$Number) {
    $dir = Get-ClaudeInstallDir
    if (-not (Test-Path -LiteralPath $dir)) { return }
    foreach ($file in Get-ChildItem -LiteralPath $dir -Filter '*.vbs') {
        if ($file.BaseName.EndsWith(' - Login')) { continue }
        $text = [IO.File]::ReadAllText($file.FullName).Replace('""', '"')
        if (-not $text.Contains("-AppId `"ClaudeProfiles.Claude$Number`"")) { continue }
        $m = [regex]::Match($text, '-DataDir "([^"]+)"')
        $desktop = [Environment]::GetFolderPath('Desktop')
        return [pscustomobject]@{
            Name         = $file.BaseName
            DataDir      = $m.Groups[1].Value
            Frame        = $text.Contains(' -FrameColor ')
            SeparateCode = $text.Contains(' -ConfigDir ')
            NoDesktop    = -not ($desktop -and (Test-Path -LiteralPath (Join-Path $desktop "$($file.BaseName).lnk")))
        }
    }
}

function Resolve-ClaudeProfile {
    param([int]$Number = 2, [string]$Name, [string]$DataDir, [string]$ProfileName)
    if ($Number -lt 2) { throw 'Number 1 is your main Claude app. Use 2 or higher.' }
    if (-not $Name) { $Name = "Claude $Number" }
    # The name becomes a file name, and Windows Script Host expands %...%.
    if ($Name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or $Name.Contains('%')) {
        throw "The name '$Name' contains a character that is not allowed: \ / : * ? `" < > | %"
    }
    if (-not $DataDir) {
        if ($ProfileName) { $DataDir = Join-Path $env:LOCALAPPDATA $ProfileName }
        else { $DataDir = Join-Path $env:USERPROFILE "ClaudeProfiles\claude-$Number" }
    }
    # The shortcuts run from another folder, so a relative path must become a full one.
    $DataDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($DataDir)
    if ($DataDir.TrimEnd('\') -eq [IO.Path]::GetPathRoot($DataDir).TrimEnd('\')) { throw 'The data folder cannot be the root of a drive.' }
    [pscustomobject]@{
        Number  = $Number
        Name    = $Name
        DataDir = $DataDir.TrimEnd('\')
        AppId   = "ClaudeProfiles.Claude$Number"
        Icon    = Join-Path (Get-ClaudeIconDir) "profile-$Number.ico"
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
    param([string]$AssetsDir, [string]$Path, [int]$Number)
    Add-Type -AssemblyName System.Drawing
    $attr = New-Object System.Drawing.Imaging.ImageAttributes
    $attr.SetColorMatrix((Get-ProfileColorMatrix $Number))
    $big = Join-Path $AssetsDir 'Square44x44Logo.targetsize-256.png'
    if (-not (Test-Path $big)) { throw "No icon images found in $AssetsDir" }
    $images = foreach ($size in 16, 24, 32, 48, 64, 256) {
        # Use the image made for this size when the package has it.
        $file = Join-Path $AssetsDir "Square44x44Logo.targetsize-$size.png"
        if (-not (Test-Path $file)) { $file = $big }
        $src = New-Object System.Drawing.Bitmap($file)
        $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $g.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 0, $size, $size)),
            0, 0, $src.Width, $src.Height, [System.Drawing.GraphicsUnit]::Pixel, $attr)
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
