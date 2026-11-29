param(
  [string]$Keys = "RETURN",
  [int]$Wait = 4,
  [string]$Out = "shot"
)
# Send keys to the VIctory window as raw key events (keybd_event), which bypass
# the IME that swallows SendKeys, then photograph the client area.
Add-Type -AssemblyName System.Drawing
if (-not ("KS" -as [type])) {
Add-Type @"
using System; using System.Runtime.InteropServices;
public class KS {
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref System.Drawing.Point p);
  public static void Tap(byte vk) { keybd_event(vk, 0, 0, UIntPtr.Zero); System.Threading.Thread.Sleep(60); keybd_event(vk, 0, 2, UIntPtr.Zero); }
  public static void Hold(byte vk, int ms) { keybd_event(vk, 0, 0, UIntPtr.Zero); System.Threading.Thread.Sleep(ms); keybd_event(vk, 0, 2, UIntPtr.Zero); }
}
"@ -ReferencedAssemblies System.Drawing
}
$map = @{
  'RETURN'=0x0D; 'SPACE'=0x20; 'ESC'=0x1B; 'TAB'=0x09; 'BACK'=0x08
  'UP'=0x26; 'DOWN'=0x28; 'LEFT'=0x25; 'RIGHT'=0x27
  'W'=0x57; 'A'=0x41; 'S'=0x53; 'D'=0x44; 'E'=0x45; 'Q'=0x51; 'X'=0x58; 'P'=0x50
  'SHIFT'=0x10; 'CTRL'=0x11
}
$p = Get-Process victory -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $p) { "victory is not running"; exit 1 }
[KS]::ShowWindow($p.MainWindowHandle, 3) | Out-Null
[KS]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 500
foreach ($k in ($Keys -split '[+ ]')) {
  $k = $k.ToUpper()
  if ($map.ContainsKey($k)) { [KS]::Tap([byte]$map[$k]); Start-Sleep -Milliseconds 250 } else { "unknown key: $k" }
}
Start-Sleep -Seconds $Wait
$r = New-Object KS+RECT
[KS]::GetClientRect($p.MainWindowHandle, [ref]$r) | Out-Null
$pt = New-Object System.Drawing.Point 0, 0
[KS]::ClientToScreen($p.MainWindowHandle, [ref]$pt) | Out-Null
$w = $r.R - $r.L; $h = $r.B - $r.T
$bmp = New-Object System.Drawing.Bitmap $w, $h
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($pt.X, $pt.Y, 0, 0, $bmp.Size)
$file = "$Out.png"
$bmp.Save($file, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
"keys=" + $Keys + " -> " + $file