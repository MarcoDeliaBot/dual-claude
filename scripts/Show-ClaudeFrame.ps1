#Requires -Version 5.1
<#
.SYNOPSIS
    Draws a coloured frame, with the profile name on a small tab, around the
    windows of an extra Claude profile.

.DESCRIPTION
    Start-ClaudeSecondary.ps1 runs this when the profile was installed with
    -Frame. The frame is a separate hollow window that lets every click
    through: nothing inside the app changes. It stops when the profile is
    closed, and only one runs per profile.

    The FrameWindow class is adapted from claude-desktop-multi-account by
    skippzz (https://github.com/skippzz/claude-desktop-multi-account), under
    this license:

    MIT License

    Copyright (c) 2026 skippzz

    Permission is hereby granted, free of charge, to any person obtaining a copy
    of this software and associated documentation files (the "Software"), to deal
    in the Software without restriction, including without limitation the rights
    to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
    copies of the Software, and to permit persons to whom the Software is
    furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in all
    copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
    AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
    LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
    OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
    SOFTWARE.

.PARAMETER DataDir
    Data folder of the profile.

.PARAMETER Color
    Frame colour, #RRGGBB.

.PARAMETER Label
    Text on the tab.

.PARAMETER Thickness
    Pixels at 100% display scaling.
#>
param(
    [Parameter(Mandatory = $true)][string]$DataDir,
    [string]$Color = '#919191',
    [string]$Label,
    [ValidateRange(1, 12)][int]$Thickness = 3
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ClaudeProfiles.ps1')
$DataDir = $DataDir.TrimEnd('\')

# One frame per profile. A mutex name cannot contain a backslash.
$created = $false
$mutex = New-Object System.Threading.Mutex($true, ('Local\DualClaudeFrame-' + $DataDir.ToLowerInvariant().Replace('\', '/')), [ref]$created)
if (-not $created) { return }

Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Windows.Forms;

namespace DualClaude {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int L, T, R, B; }

    [StructLayout(LayoutKind.Sequential)]
    public struct MONITORINFO { public int cb; public RECT rcMonitor; public RECT rcWork; public uint flags; }

    static class Native {
        public delegate bool EnumProc(IntPtr hwnd, IntPtr lParam);
        public delegate void WinEventProc(IntPtr hook, uint ev, IntPtr hwnd, int idObject, int idChild, uint thread, uint time);
        [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr lParam);
        [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
        [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr hwnd);
        [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
        [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hwnd);
        [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr hwnd);
        [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr hwnd, uint cmd);
        [DllImport("user32.dll", EntryPoint = "GetWindowLongW")] public static extern int GetWindowLong(IntPtr hwnd, int index);
        [DllImport("user32.dll", EntryPoint = "SetWindowLongPtrW")] public static extern IntPtr SetWindowLongPtr(IntPtr hwnd, int index, IntPtr value);
        [DllImport("user32.dll", EntryPoint = "SetWindowLongW")] public static extern int SetWindowLong(IntPtr hwnd, int index, int value);
        [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hwnd, out RECT r);
        [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hwnd, int cmd);
        [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hwnd, IntPtr after, int x, int y, int w, int h, uint flags);
        [DllImport("user32.dll")] public static extern bool SetLayeredWindowAttributes(IntPtr hwnd, uint key, byte alpha, uint flags);
        [DllImport("user32.dll")] public static extern IntPtr MonitorFromWindow(IntPtr hwnd, uint flags);
        [DllImport("user32.dll")] public static extern bool GetMonitorInfo(IntPtr monitor, ref MONITORINFO info);
        [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr hwnd);
        [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
        [DllImport("user32.dll")] public static extern IntPtr SetWinEventHook(uint min, uint max, IntPtr mod, WinEventProc proc, uint pid, uint thread, uint flags);
        [DllImport("user32.dll")] public static extern bool UnhookWinEvent(IntPtr hook);
        [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr hwnd, int attr, out RECT value, int size);
    }

    // A border drawn around one Claude window. It is a separate window that Windows keeps directly
    // above the one it frames (it is "owned" by it), is hollow in the middle and lets every click
    // through, so the app underneath behaves exactly as before.
    class FrameWindow : Form {
        public readonly IntPtr Target;
        readonly int thickness;
        readonly string tab;
        Rectangle tabRect;
        Size shapedFor;
        bool shapedZoomed;
        Point placedAt = new Point(int.MinValue, 0);
        bool showing;

        public FrameWindow(IntPtr target, Color color, int thickness, string tab) {
            Text = "Dual Claude frame"; Target = target; this.thickness = thickness; this.tab = tab;
            // ShowInTaskbar stays on: turning it off makes WinForms give the form a hidden owner of its
            // own. The tool-window style below keeps it off the taskbar instead.
            FormBorderStyle = FormBorderStyle.None; StartPosition = FormStartPosition.Manual;
            BackColor = color;
            ForeColor = color.GetBrightness() > 0.62 ? Color.FromArgb(24, 24, 27) : Color.White;
            SetStyle(ControlStyles.ResizeRedraw | ControlStyles.OptimizedDoubleBuffer, true);
        }

        protected override bool ShowWithoutActivation { get { return true; } }

        protected override CreateParams CreateParams {
            get {
                CreateParams cp = base.CreateParams;
                cp.Style = unchecked((int)0x80000000);                 // WS_POPUP
                cp.ExStyle |= 0x80000 | 0x20 | 0x08000000 | 0x80;      // LAYERED, TRANSPARENT (click-through), NOACTIVATE, TOOLWINDOW
                cp.ExStyle &= ~0x40000;                                // not APPWINDOW
                cp.Parent = Target;                                    // owner: stay just above the framed window
                return cp;
            }
        }

        protected override void OnHandleCreated(EventArgs e) {
            base.OnHandleCreated(e);
            Native.SetLayeredWindowAttributes(Handle, 0, 255, 2);
        }

        // Makes the framed window this one's owner, so Windows keeps the frame directly above it
        // and nowhere else. WinForms clears the owner while it creates the form, so this is set
        // (and re-checked) afterwards.
        void Attach() {
            if (Native.GetWindow(Handle, 4) == Target) return;
            if (IntPtr.Size == 8) Native.SetWindowLongPtr(Handle, -8, Target); else Native.SetWindowLong(Handle, -8, Target.ToInt32());
            showing = false;   // place it again, now above its owner
        }

        void Hide2() { if (showing) { Native.ShowWindow(Handle, 0); showing = false; } }

        // Moves the frame onto the window it belongs to. False once that window is gone.
        public bool Sync() {
            if (IsDisposed || !Native.IsWindow(Target)) return false;
            Attach();
            if (!Native.IsWindowVisible(Target) || Native.IsIconic(Target)) { Hide2(); return true; }
            RECT r;
            // the visible bounds: GetWindowRect also counts the invisible resize margin
            if (Native.DwmGetWindowAttribute(Target, 9, out r, 16) != 0) Native.GetWindowRect(Target, out r);
            if (Native.IsZoomed(Target)) {
                // a maximized window hangs a few pixels over the screen edge
                var mi = new MONITORINFO(); mi.cb = Marshal.SizeOf(typeof(MONITORINFO));
                if (Native.GetMonitorInfo(Native.MonitorFromWindow(Target, 2), ref mi)) {
                    r.L = Math.Max(r.L, mi.rcWork.L); r.T = Math.Max(r.T, mi.rcWork.T);
                    r.R = Math.Min(r.R, mi.rcWork.R); r.B = Math.Min(r.B, mi.rcWork.B);
                }
            }
            int w = r.R - r.L, h = r.B - r.T;
            if (w < 50 || h < 50) { Hide2(); return true; }

            var size = new Size(w, h);
            bool zoomed = Native.IsZoomed(Target);
            bool resized = size != shapedFor || zoomed != shapedZoomed;
            if (resized) { Shape(size); shapedFor = size; shapedZoomed = zoomed; }
            if (!showing || resized || placedAt != new Point(r.L, r.T)) {
                // NOACTIVATE | NOZORDER | NOOWNERZORDER | SHOWWINDOW
                Native.SetWindowPos(Handle, IntPtr.Zero, r.L, r.T, w, h, 0x10 | 0x4 | 0x200 | 0x40);
                placedAt = new Point(r.L, r.T); showing = true;
            }
            // Keep the frame directly above its window in the stacking order, so it never shows
            // through another window that covers this one.
            IntPtr above = Native.GetWindow(Target, 3);   // GW_HWNDPREV
            if (above != Handle) {
                // NOMOVE | NOSIZE | NOACTIVATE | NOOWNERZORDER
                Native.SetWindowPos(Handle, above == IntPtr.Zero ? IntPtr.Zero : above, 0, 0, 0, 0, 0x2 | 0x1 | 0x10 | 0x200);
            }
            return true;
        }

        void Shape(Size size) {
            double scale = 1;
            try { uint dpi = Native.GetDpiForWindow(Target); if (dpi > 0) scale = dpi / 96.0; } catch (EntryPointNotFoundException) { }
            int t = Math.Max(1, (int)Math.Round(thickness * scale));
            // Windows 11 rounds the corners of a window that is not maximized.
            int radius = Environment.OSVersion.Version.Build >= 22000 && !Native.IsZoomed(Target) ? (int)Math.Round(8 * scale) : 0;
            var region = new Region(Rounded(new Rectangle(0, 0, size.Width, size.Height), radius));
            region.Exclude(Rounded(new Rectangle(t, t, size.Width - 2 * t, size.Height - 2 * t), Math.Max(0, radius - t)));
            tabRect = Rectangle.Empty;
            if (!string.IsNullOrEmpty(tab)) {
                int th = (int)Math.Round(15 * scale);
                using (Font f = TabFont(th))
                using (Graphics g = CreateGraphics()) {
                    int tw = (int)Math.Ceiling(g.MeasureString(tab, f).Width) + (int)Math.Round(10 * scale);
                    tabRect = new Rectangle((size.Width - tw) / 2, t, tw, th);
                }
                region.Union(tabRect);
            }
            Region = region;
            Invalidate();
        }

        static System.Drawing.Drawing2D.GraphicsPath Rounded(Rectangle r, int radius) {
            var path = new System.Drawing.Drawing2D.GraphicsPath();
            if (radius < 1) { path.AddRectangle(r); return path; }
            int d = 2 * radius;
            path.AddArc(r.X, r.Y, d, d, 180, 90);
            path.AddArc(r.Right - d, r.Y, d, d, 270, 90);
            path.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
            path.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
            path.CloseFigure();
            return path;
        }

        static Font TabFont(int tabHeight) {
            return new Font("Segoe UI", tabHeight * 0.74f, FontStyle.Bold, GraphicsUnit.Pixel);
        }

        protected override void OnPaint(PaintEventArgs e) {
            if (tabRect.IsEmpty) return;
            e.Graphics.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAlias;
            using (Font f = TabFont(tabRect.Height))
            using (var brush = new SolidBrush(ForeColor))
            using (var fmt = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center }) {
                var box = new RectangleF(tabRect.X, tabRect.Y - tabRect.Height * 0.08f, tabRect.Width, tabRect.Height);
                e.Graphics.DrawString(tab, f, brush, box, fmt);
            }
        }
    }

    public static class Frames {
        static readonly Dictionary<IntPtr, FrameWindow> frames = new Dictionary<IntPtr, FrameWindow>();
        static Native.WinEventProc onEvent;   // kept in a field so it is not collected while hooked

        // The app's real windows: visible, without an owner, resizable and of a normal size.
        static bool Frameable(IntPtr h) {
            if (!Native.IsWindowVisible(h) || Native.GetWindow(h, 4) != IntPtr.Zero) return false;
            if ((Native.GetWindowLong(h, -16) & 0x40000) == 0) return false;   // WS_THICKFRAME
            RECT r; Native.GetWindowRect(h, out r);
            return Native.IsIconic(h) || (r.R - r.L >= 400 && r.B - r.T >= 300);
        }

        // Returns when the process ends. This thread must keep handling messages:
        // a frame shares its input queue with the Claude window it belongs to.
        public static void Run(int pid, Color color, int thickness, string label) {
            try { Native.SetThreadDpiAwarenessContext(new IntPtr(-4)); } catch (EntryPointNotFoundException) { }
            Process process;
            try { process = Process.GetProcessById(pid); } catch (ArgumentException) { return; }

            EventHandler scan = delegate {
                if (process.HasExited) { Application.ExitThread(); return; }
                Native.EnumWindows(delegate(IntPtr h, IntPtr l) {
                    uint p; Native.GetWindowThreadProcessId(h, out p);
                    if (p == pid && !frames.ContainsKey(h) && Frameable(h)) {
                        var f = new FrameWindow(h, color, thickness, label);
                        IntPtr created = f.Handle;   // creates the window without showing it
                        frames[h] = f;
                    }
                    return true;
                }, IntPtr.Zero);
                foreach (IntPtr h in new List<IntPtr>(frames.Keys))
                    if (!frames[h].Sync()) { frames[h].Dispose(); frames.Remove(h); }
            };
            // Follow moves, resizes, show and hide as they happen; the timer catches the rest.
            onEvent = delegate(IntPtr hook, uint ev, IntPtr hwnd, int idObject, int idChild, uint thread, uint time) {
                FrameWindow f;
                if (idObject == 0 && frames.TryGetValue(hwnd, out f)) f.Sync();
            };
            IntPtr moved = Native.SetWinEventHook(0x800B, 0x800B, IntPtr.Zero, onEvent, (uint)pid, 0, 0);
            IntPtr shown = Native.SetWinEventHook(0x8002, 0x8003, IntPtr.Zero, onEvent, (uint)pid, 0, 0);
            var timer = new Timer { Interval = 500 };
            timer.Tick += scan;
            timer.Start();
            Application.Run();
            timer.Dispose();
            Native.UnhookWinEvent(moved); Native.UnhookWinEvent(shown);
            foreach (FrameWindow f in frames.Values) f.Dispose();
            frames.Clear();
        }
    }
}
'@

$rgb = [System.Drawing.ColorTranslator]::FromHtml($Color)
# After a Claude update the app restarts by itself: wait a little for it.
$deadline = (Get-Date).AddSeconds(60)
while ((Get-Date) -lt $deadline) {
    $main = Get-ClaudeProfileProcess $DataDir | Where-Object { $_.CommandLine -notmatch '--type=' } | Select-Object -First 1
    if ($main) {
        [DualClaude.Frames]::Run([int]$main.ProcessId, $rgb, $Thickness, $Label)
        $deadline = (Get-Date).AddSeconds(30)
    }
    Start-Sleep -Seconds 1
}
$mutex.ReleaseMutex()
