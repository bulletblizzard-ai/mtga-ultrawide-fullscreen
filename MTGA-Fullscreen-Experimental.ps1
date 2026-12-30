# Event-driven experimental helper. Use only one helper at a time.
# Start Arena directly, then run this script without -Launch (or use -Launch for Steam).
# Ctrl+C stops the helper.
param([switch]$Launch)

$ErrorActionPreference = 'Stop'
$log = Join-Path $PSScriptRoot 'mtga-helper-experimental.log'
function Log($message) { "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')  $message" | Add-Content -LiteralPath $log }

Add-Type -TypeDefinition @'
using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;

public static class MtgaExperimental {
  [StructLayout(LayoutKind.Sequential)] struct RECT { public int L, T, R, B; }
  [StructLayout(LayoutKind.Sequential)] struct MONITORINFO { public int cbSize; public RECT rcMonitor; public RECT rcWork; public int dwFlags; }
  [StructLayout(LayoutKind.Sequential)] struct POINT { public int X, Y; }
  [StructLayout(LayoutKind.Sequential)] struct MSG {
    public IntPtr hwnd; public uint message; public UIntPtr wParam; public IntPtr lParam;
    public uint time; public POINT pt; public uint lPrivate;
  }
  delegate void WinEventProc(IntPtr hook, uint ev, IntPtr hwnd, int objectId, int childId, uint threadId, uint time);

  [DllImport("user32.dll", SetLastError=true)] static extern IntPtr SetWinEventHook(uint min, uint max, IntPtr module, WinEventProc callback, uint process, uint thread, uint flags);
  [DllImport("user32.dll", SetLastError=true)] static extern bool UnhookWinEvent(IntPtr hook);
  [DllImport("user32.dll", SetLastError=true)] static extern UIntPtr SetTimer(IntPtr hwnd, UIntPtr id, uint interval, IntPtr callback);
  [DllImport("user32.dll", SetLastError=true)] static extern bool KillTimer(IntPtr hwnd, UIntPtr id);
  [DllImport("user32.dll", SetLastError=true)] static extern int GetMessage(out MSG msg, IntPtr hwnd, uint min, uint max);
  [DllImport("user32.dll")] static extern bool TranslateMessage(ref MSG msg);
  [DllImport("user32.dll")] static extern IntPtr DispatchMessage(ref MSG msg);
  [DllImport("user32.dll")] static extern void PostQuitMessage(int exitCode);
  [DllImport("user32.dll", SetLastError=true)] static extern int GetWindowLong(IntPtr hwnd, int index);
  [DllImport("user32.dll", SetLastError=true)] static extern int SetWindowLong(IntPtr hwnd, int index, int value);
  [DllImport("kernel32.dll")] static extern void SetLastError(uint error);
  [DllImport("user32.dll", SetLastError=true)] static extern bool SetWindowPos(IntPtr hwnd, IntPtr after, int x, int y, int width, int height, uint flags);
  [DllImport("user32.dll", SetLastError=true)] static extern IntPtr MonitorFromWindow(IntPtr hwnd, uint flags);
  [DllImport("user32.dll", SetLastError=true)] static extern bool GetMonitorInfo(IntPtr monitor, ref MONITORINFO info);
  [DllImport("user32.dll", SetLastError=true)] static extern bool GetWindowRect(IntPtr hwnd, out RECT rect);
  [DllImport("user32.dll")] static extern bool IsIconic(IntPtr hwnd);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr hwnd);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool SetProcessDpiAwarenessContext(IntPtr context);

  const int GWL_STYLE = -16, WS_CAPTION = 0x00C00000, WS_THICKFRAME = 0x00040000;
  const uint WM_TIMER = 0x0113;
  static readonly uint[] Events = { 0x0017, 0x8002, 0x800B }; // restore, show, location change
  static Process process;
  static IntPtr window;
  static string logPath;
  static string fatalError;
  static long lastAttempt;
  static bool correcting;
  static bool pending;
  static int burst;
  static IntPtr[] hooks;
  static UIntPtr timer;
  static WinEventProc callback; // keeps the delegate alive while the hooks use it
  static long lastFallback;

  static Exception Win32Error(string operation) {
    return new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error(), operation);
  }
  static void Log(string message) {
    File.AppendAllText(logPath, DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss.fff") + "  " + message + Environment.NewLine);
  }
  static int Style(IntPtr hwnd) {
    SetLastError(0);
    int value = GetWindowLong(hwnd, GWL_STYLE);
    if (value == 0 && Marshal.GetLastWin32Error() != 0) throw Win32Error("GetWindowLong");
    return value;
  }
  static void CorrectWindow() {
    if (correcting) return;
    if (window == IntPtr.Zero || IsIconic(window) || !IsWindowVisible(window)) { pending = false; return; }
    int style = Style(window);
    RECT rect;
    if (!GetWindowRect(window, out rect)) throw Win32Error("GetWindowRect");
    IntPtr monitor = MonitorFromWindow(window, 2);
    if (monitor == IntPtr.Zero) throw Win32Error("MonitorFromWindow");
    MONITORINFO info = new MONITORINFO();
    info.cbSize = Marshal.SizeOf(info);
    if (!GetMonitorInfo(monitor, ref info)) throw Win32Error("GetMonitorInfo");
    RECT bounds = info.rcMonitor;
    bool hasFrame = (style & (WS_CAPTION | WS_THICKFRAME)) != 0;
    bool covers = rect.L <= bounds.L && rect.T <= bounds.T && rect.R >= bounds.R && rect.B >= bounds.B;
    if (!hasFrame && covers) { pending = false; return; }
    long now = Stopwatch.GetTimestamp();
    // Allow five quick corrections, then slow down so the helper does not fight Arena.
    double since = lastAttempt == 0 ? double.MaxValue : (now - lastAttempt) * 1000.0 / Stopwatch.Frequency;
    if (since > 1000) burst = 0;
    if (since < (burst < 5 ? 30 : 200)) { pending = true; return; }
    burst++;
    pending = false;
    lastAttempt = now;
    correcting = true;
    try {
      int newStyle = style & ~(WS_CAPTION | WS_THICKFRAME);
      if (newStyle != style) {
        SetLastError(0);
        int previous = SetWindowLong(window, GWL_STYLE, newStyle);
        if (previous == 0 && Marshal.GetLastWin32Error() != 0) throw Win32Error("SetWindowLong");
      }
      if (!SetWindowPos(window, IntPtr.Zero, bounds.L, bounds.T, bounds.R - bounds.L, bounds.B - bounds.T, 0x0004 | 0x0010 | 0x0020))
        throw Win32Error("SetWindowPos");
      Log("Requested borderless " + (bounds.R - bounds.L) + "x" + (bounds.B - bounds.T) +
          " at " + bounds.L + "," + bounds.T + " (previously " + (rect.R - rect.L) + "x" + (rect.B - rect.T) + ")");
    } finally { correcting = false; }
  }
  static void OnEvent(IntPtr hook, uint ev, IntPtr hwnd, int objectId, int childId, uint threadId, uint time) {
    if (hwnd != window || objectId != 0 || childId != 0) return;
    try { CorrectWindow(); }
    catch (Exception ex) { fatalError = ex.ToString(); PostQuitMessage(1); }
  }
  // Start, Pump and Stop must run on the same thread, which owns the hooks and timer.
  public static void Start(int processId, string path) {
    process = Process.GetProcessById(processId);
    logPath = path;
    window = IntPtr.Zero;
    fatalError = null;
    lastAttempt = 0;
    burst = 0;
    pending = false;
    hooks = new IntPtr[Events.Length];
    timer = UIntPtr.Zero;
    callback = OnEvent;
    for (int i = 0; i < Events.Length; i++) {
      hooks[i] = SetWinEventHook(Events[i], Events[i], IntPtr.Zero, callback, (uint)processId, 0, 0);
      if (hooks[i] == IntPtr.Zero) throw Win32Error("SetWinEventHook");
    }
    timer = SetTimer(IntPtr.Zero, UIntPtr.Zero, 15, IntPtr.Zero);
    if (timer == UIntPtr.Zero) throw Win32Error("SetTimer");
    Log("Watching Arena process " + processId + " with window events and a 1-second fallback");
    process.Refresh();
    window = process.MainWindowHandle;
    CorrectWindow();
    lastFallback = Stopwatch.GetTimestamp();
  }
  // Handles messages for about the given time. Returns false when Arena has closed.
  // The timer wakes GetMessage, so this always returns to PowerShell, which can then act on Ctrl+C.
  public static bool Pump(int milliseconds) {
    long started = Stopwatch.GetTimestamp();
    MSG msg;
    int result;
    while ((result = GetMessage(out msg, IntPtr.Zero, 0, 0)) > 0) {
      long now = Stopwatch.GetTimestamp();
      if (msg.message == WM_TIMER && msg.wParam == timer) {
        if ((now - lastFallback) * 1000.0 / Stopwatch.Frequency >= 1000) {
          lastFallback = now;
          process.Refresh();
          if (process.HasExited) { Log("Arena closed - helper stops"); return false; }
          window = process.MainWindowHandle;
          CorrectWindow();
        } else if (pending) {
          CorrectWindow();
        }
      } else {
        TranslateMessage(ref msg);
        DispatchMessage(ref msg);
      }
      if ((now - started) * 1000.0 / Stopwatch.Frequency >= milliseconds) return true;
    }
    if (result == -1) throw Win32Error("GetMessage");
    throw new InvalidOperationException(fatalError ?? "The message loop ended unexpectedly.");
  }
  public static void Stop() {
    if (timer != UIntPtr.Zero) { KillTimer(IntPtr.Zero, timer); timer = UIntPtr.Zero; }
    if (hooks != null) {
      foreach (IntPtr hook in hooks) if (hook != IntPtr.Zero) UnhookWinEvent(hook);
      hooks = null;
    }
    callback = null;
    if (process != null) { process.Dispose(); process = null; }
  }
}
'@

if (-not [MtgaExperimental]::SetProcessDpiAwarenessContext([IntPtr](-4))) {
  Log 'Could not set per-monitor DPI awareness; window sizing may be inaccurate.'
}
Log 'Experimental helper started'
if ($Launch) {
  Start-Process 'steam://rungameid/2141910'
  Log 'Launched Arena via Steam'
}

$deadline = (Get-Date).AddMinutes(5)
do {
  $arena = Get-Process MTGA -ErrorAction SilentlyContinue |
    Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
  if ($arena) { break }
  Start-Sleep -Milliseconds 700
} while ((Get-Date) -lt $deadline)

if (-not $arena) {
  Log 'Arena window not found in five minutes - helper stops'
  throw 'Arena window not found in five minutes. Start Arena before running the helper.'
}

$arenaClosed = $false
try {
  [MtgaExperimental]::Start($arena.Id, $log)
  while ([MtgaExperimental]::Pump(100)) { }
  $arenaClosed = $true
} catch {
  Log "Experimental helper failed: $_"
  throw
} finally {
  [MtgaExperimental]::Stop()
  if (-not $arenaClosed) { Log 'Helper stopped before Arena closed' }
}
