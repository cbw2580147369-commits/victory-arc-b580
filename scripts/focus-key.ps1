param(
  [string]$Keys = "ESC",
  [int]$Wait = 6,
  [string]$Out = "shot"
)
# Bring the VIctory window to the front for real, then send keys.
# SetForegroundWindow is refused for a process that is not already in front, so
# this presses ALT first (which lifts that rule), then focuses, then taps.
Add-Type -AssemblyName System.Drawing
if (-not ("FF" -as [type])) {
Add-Type @"
using System; using System.Runtime.InteropServices; using System.Drawing;
public class FF {
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, UIntPtr e);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref Point p);
  public static void Tap(byte vk, int ms) { keybd_event(vk,0,0,UIntPtr.Zero); System.Threading.Thread.Sleep(ms); keybd_event(vk,0,2,UIntPtr.Zero); }
  public static bool Grab(IntPtr h) {
    keybd_event(0x12, 0, 0, UIntPtr.Zero);        // ALT down
    System.Threading.Thread.Sleep(60);
    bool ok = SetForegroundWindow(h);
    BringWindowToTop(h);
    keybd_event(0x12, 0, 2, UIntPtr.Zero);        // ALT up
    System.Threading.Thread.Sleep(200);
    return ok || GetForegroundWindow() == h;
  }
}
"@ -ReferencedAssemblies System.Drawing
}
$map = @{
  'ESC'=0x1B; 'TAB'=0x09; 'RETURN'=0x0D; 'BACK'=0x08; 'SPACE'=0x20
  'UP'=0x26; 'DOWN'=0x28; 'LEFT'=0x25; 'RIGHT'=0x27
  'W'=0x57; 'A'=0x41; 'S'=0x53; 'D'=0x44; 'E'=0x45; 'Q'=0x51; 'X'=0x58; 'Y'=0x59; 'F'=0x46; 'H'=0x48; 'P'=0x50
}
$p = Get-Process victory -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $p) { "victory is not running"; exit 1 }
$h = $p.MainWindowHandle
[FF]::ShowWindow($h, 3) | Out-Null
$got = [FF]::Grab($h)
"focused: $got  (foreground == victory: " + ([int64][FF]::GetForegroundWindow() -eq [int64]$h) + ")"

if ($Keys -and $Keys.Trim() -and $Keys -ne 'NONE') {
  foreach ($k in ($Keys -split '[+ ]')) {
    $kk = $k.ToUpper()
    if ($map.ContainsKey($kk)) { [FF]::Tap([byte]$map[$kk], 120); Start-Sleep -Milliseconds 400 } else { "unknown key: $kk" }
  }
}
Start-Sleep -Seconds $Wait

$r = New-Object FF+RECT
[FF]::GetClientRect($h, [ref]$r) | Out-Null
$pt = New-Object System.Drawing.Point 0, 0
[FF]::ClientToScreen($h, [ref]$pt) | Out-Null
$w = $r.R - $r.L; $hh = $r.B - $r.T
$bmp = New-Object System.Drawing.Bitmap $w, $hh
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($pt.X, $pt.Y, 0, 0, $bmp.Size)
$bmp.Save("$Out.png", [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
$p.Refresh()
"keys=$Keys -> $Out.png   title: " + $p.MainWindowTitle
