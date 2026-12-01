# MTGA-Fullscreen.ps1 v4 - keeps MTG Arena fullscreen on ultrawide monitors.
# Arena forces windowed mode on ultrawide screens after every match/menu change.
# Fix 1: remove the window frame and stretch the window over the whole monitor (borderless).
# Fix 2 (backup): press Alt+Enter.
# No game files are changed. Writes a log next to this script. Stops when Arena closes.
param([switch]$Launch)

$log = Join-Path $PSScriptRoot 'mtga-helper.log'
function Log($m) { "$(Get-Date -Format 'HH:mm:ss')  $m" | Add-Content $log }
"=== start $(Get-Date) ===" | Set-Content $log

Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class MtgaWin {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [StructLayout(LayoutKind.Sequential)] public struct MONITORINFO { public int cbSize; public RECT rcMonitor; public RECT rcWork; public int dwFlags; }
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
  [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int v);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint f);
  [DllImport("user32.dll")] public static extern IntPtr MonitorFromWindow(IntPtr h, uint f);
  [DllImport("user32.dll")] public static extern bool GetMonitorInfo(IntPtr m, ref MONITORINFO mi);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr v);
  public static string RectInfo(IntPtr h) { RECT r; GetWindowRect(h, out r); return (r.R - r.L) + "x" + (r.B - r.T) + " at " + r.L + "," + r.T; }
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  const int GWL_STYLE = -16; const int WS_CAPTION = 0x00C00000; const int WS_THICKFRAME = 0x00040000;
  public static bool HasFrame(IntPtr h) { return (GetWindowLong(h, GWL_STYLE) & WS_CAPTION) == WS_CAPTION; }
  public static bool CoversMonitor(IntPtr h) {
    MONITORINFO mi = new MONITORINFO(); mi.cbSize = Marshal.SizeOf(mi);
    GetMonitorInfo(MonitorFromWindow(h, 2), ref mi); RECT r; GetWindowRect(h, out r);
    return r.L <= mi.rcMonitor.L && r.T <= mi.rcMonitor.T && r.R >= mi.rcMonitor.R && r.B >= mi.rcMonitor.B;
  }
  public static string MakeBorderless(IntPtr h) {
    int s = GetWindowLong(h, GWL_STYLE); s &= ~(WS_CAPTION | WS_THICKFRAME); SetWindowLong(h, GWL_STYLE, s);
    MONITORINFO mi = new MONITORINFO(); mi.cbSize = Marshal.SizeOf(mi); GetMonitorInfo(MonitorFromWindow(h, 2), ref mi);
    int w = mi.rcMonitor.R - mi.rcMonitor.L, hh = mi.rcMonitor.B - mi.rcMonitor.T;
    SetWindowPos(h, IntPtr.Zero, mi.rcMonitor.L, mi.rcMonitor.T, w, hh, 0x0020 | 0x0040 | 0x0004);
    return w + "x" + hh;
  }
  public static void AltEnter() {
    keybd_event(0x12, 0, 0, UIntPtr.Zero); keybd_event(0x0D, 0, 0, UIntPtr.Zero);
    keybd_event(0x0D, 0, 2, UIntPtr.Zero); keybd_event(0x12, 0, 2, UIntPtr.Zero);
  }
}
'@

# Use real pixels (not 125% scaled ones) so the window covers the full 3440x1440.
[void][MtgaWin]::SetProcessDpiAwarenessContext([IntPtr](-4))
Log "DPI aware: real pixels"

if ($Launch) { Start-Process "steam://rungameid/2141910"; Log "launched Arena via Steam" }

$seen = $false; $waitStart = Get-Date; $fixes = 0
while ($true) {
  $p = Get-Process MTGA -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
  if ($p) {
    if (-not $seen) { Log "Arena window found (pid $($p.Id))"; $seen = $true }
    $h = $p.MainWindowHandle
    if (-not [MtgaWin]::IsIconic($h) -and ([MtgaWin]::HasFrame($h) -or -not [MtgaWin]::CoversMonitor($h))) {
      Start-Sleep -Milliseconds 600       # let Arena finish its screen change
      if ([MtgaWin]::HasFrame($h) -or -not [MtgaWin]::CoversMonitor($h)) {
        $before = [MtgaWin]::RectInfo($h)
        for ($try = 1; $try -le 4; $try++) {
          $size = [MtgaWin]::MakeBorderless($h)
          Start-Sleep -Milliseconds 400
          if (-not [MtgaWin]::HasFrame($h) -and [MtgaWin]::CoversMonitor($h)) { break }
        }
        $fixes++
        Log "windowed ($before) -> borderless $size, now $([MtgaWin]::RectInfo($h)) after $try tries (fix #$fixes)"
        Start-Sleep -Milliseconds 800
      }
    }
  } elseif ($seen) { Log "Arena closed - helper stops"; break }
  elseif (((Get-Date) - $waitStart).TotalMinutes -gt 5) { Log "Arena not found in 5 min - helper stops"; break }
  Start-Sleep -Milliseconds 700
}
