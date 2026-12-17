# MouseFix - sol tikta olusan istemsiz cift tiklamayi (switch bounce) engeller.
# Bir onceki birakmadan THRESHOLD ms icinde gelen yeni sol tiki yutar.
# Normal bilincli cift tiklama ~100-250 ms arayla oldugu icin etkilenmez.
# Log: ayni klasorde MouseFix.log
param([int]$Threshold = 80)

$code = @"
using System;
using System.IO;
using System.Text;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Windows.Forms;

public static class ClickFilter {
    const int WH_MOUSE_LL = 14, WM_LBUTTONDOWN = 0x201, WM_LBUTTONUP = 0x202;
    delegate IntPtr HookProc(int nCode, IntPtr wParam, IntPtr lParam);

    [StructLayout(LayoutKind.Sequential)]
    struct MSLLHOOKSTRUCT { public int x, y; public uint mouseData, flags, time; public IntPtr extra; }

    [DllImport("user32.dll", SetLastError = true)] static extern IntPtr SetWindowsHookEx(int id, HookProc fn, IntPtr hMod, uint tid);
    [DllImport("user32.dll")] static extern IntPtr CallNextHookEx(IntPtr h, int n, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern bool UnhookWindowsHookEx(IntPtr h);
    [DllImport("kernel32.dll")] static extern IntPtr GetModuleHandle(string name);

    static HookProc proc = Callback;   // GC'ye karsi referans tut
    static IntPtr hook;
    static uint lastUp;
    static bool swallowUp;
    public static uint Threshold = 80;
    public static string LogPath;
    static int blocked, clicks;
    static DateTime started;
    static NotifyIcon tray;
    static StringBuilder pending = new StringBuilder();   // hook icinde diske yazma yok, timer yaziyor

    static void Log(string line) {
        pending.Append(DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss.fff")).Append("  ").Append(line).Append("\r\n");
    }

    static void Flush() {
        if (pending.Length == 0) return;
        try { File.AppendAllText(LogPath, pending.ToString(), Encoding.UTF8); pending.Clear(); } catch { }
    }

    static void UpdateTray() {
        if (tray == null) return;
        string t = "MouseFix - tik: " + clicks + ", engellenen: " + blocked;
        tray.Text = t.Length > 63 ? t.Substring(0, 63) : t;
    }

    static IntPtr Callback(int n, IntPtr w, IntPtr l) {
        if (n >= 0) {
            var s = (MSLLHOOKSTRUCT)Marshal.PtrToStructure(l, typeof(MSLLHOOKSTRUCT));
            if ((s.flags & 1) == 0) {               // yazilimla uretilen tiklara dokunma
                int msg = (int)w;
                if (msg == WM_LBUTTONDOWN) {
                    uint gap = unchecked(s.time - lastUp);
                    if (lastUp != 0 && gap < Threshold) {
                        swallowUp = true;
                        blocked++;
                        Log("ENGELLENDI  aralik=" + gap + " ms  konum=(" + s.x + "," + s.y + ")  toplam engellenen=" + blocked);
                        UpdateTray();
                        return (IntPtr)1;            // sahte basmayi yut
                    }
                    clicks++;
                    // esige yakin ama gecen tiklar: esik ayari icin faydali
                    if (lastUp != 0 && gap < Threshold + 70)
                        Log("GECTI       aralik=" + gap + " ms  (esige yakin, gercek cift tik olabilir)");
                    UpdateTray();
                } else if (msg == WM_LBUTTONUP) {
                    lastUp = s.time;
                    if (swallowUp) { swallowUp = false; return (IntPtr)1; }  // eslesen birakmayi da yut
                }
            }
        }
        return CallNextHookEx(hook, n, w, l);
    }

    static void Summary(string reason) {
        var dur = DateTime.Now - started;
        double pct = clicks > 0 ? 100.0 * blocked / (clicks + blocked) : 0;
        Log("OZET (" + reason + ")  sure=" + (int)dur.TotalHours + "s " + dur.Minutes + "dk  gecerli tik=" + clicks +
            "  engellenen=" + blocked + "  oran=%" + pct.ToString("0.0"));
    }

    public static void Run() {
        started = DateTime.Now;
        hook = SetWindowsHookEx(WH_MOUSE_LL, proc, GetModuleHandle(null), 0);
        if (hook == IntPtr.Zero) { MessageBox.Show("Mouse hook kurulamadi."); return; }
        Log("BASLADI     esik=" + Threshold + " ms");
        Flush();

        var flushTimer = new Timer { Interval = 2000 };
        flushTimer.Tick += (a, b) => Flush();
        flushTimer.Start();

        var hourly = new Timer { Interval = 3600000 };   // saatlik ara ozet
        hourly.Tick += (a, b) => Summary("saatlik");
        hourly.Start();

        var menu = new ContextMenuStrip();
        menu.Items.Add("Ozet yaz", null, (a, b) => { Summary("istek"); Flush(); });
        menu.Items.Add("Logu ac", null, (a, b) => { Flush(); try { System.Diagnostics.Process.Start("notepad.exe", "\"" + LogPath + "\""); } catch { } });
        menu.Items.Add("Cikis", null, (a, b) => { tray.Visible = false; Application.Exit(); });
        tray = new NotifyIcon { Icon = SystemIcons.Shield, ContextMenuStrip = menu, Visible = true };
        UpdateTray();

        Application.ApplicationExit += (a, b) => { Summary("cikis"); Flush(); };
        Microsoft.Win32.SystemEvents.SessionEnding += (a, b) => { Summary("oturum kapaniyor"); Flush(); };

        Application.Run();
        UnhookWindowsHookEx(hook);
    }
}
"@

$mutex = New-Object System.Threading.Mutex($false, "Global\MouseFixSingleInstance")
if (-not $mutex.WaitOne(0)) { exit }   # zaten calisiyor

Add-Type -TypeDefinition $code -ReferencedAssemblies System.Windows.Forms, System.Drawing
[ClickFilter]::Threshold = [uint32]$Threshold
[ClickFilter]::LogPath = Join-Path $PSScriptRoot 'MouseFix.log'
[ClickFilter]::Run()
