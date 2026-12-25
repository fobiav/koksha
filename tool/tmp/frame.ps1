param([string]$Smoke)
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type -IgnoreWarnings -ReferencedAssemblies System.Drawing, System.Windows.Forms -TypeDefinition @'
using System; using System.Text; using System.Collections.Generic; using System.Diagnostics; using System.Drawing; using System.Runtime.InteropServices; using System.Threading;
public static class F {
 public struct R { public int L, T, Rr, B; } public struct P { public int X, Y; }
 [StructLayout(LayoutKind.Sequential)] public struct M { public int dx, dy; public uint data, flags, time; public IntPtr extra; }
 [StructLayout(LayoutKind.Sequential)] public struct I { public uint type; public M m; }
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
 [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out R r);
 [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref P p);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int t, uint f);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern uint SendInput(uint n, I[] i, int s);
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
 [DllImport("user32.dll")] public static extern bool GetCursorPos(out P p);
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern bool SystemParametersInfo(int a, int b, string c, int d);
 [DllImport("user32.dll", EntryPoint="SystemParametersInfoW")] public static extern bool Spi(uint a, uint b, IntPtr c, uint d);
 [DllImport("user32.dll", EntryPoint="SystemParametersInfoW")] public static extern bool SpiGet(uint a, uint b, out int c, uint d);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
 [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
 public static void Effects() { Spi(0x25,1,IntPtr.Zero,3); foreach (uint a in new uint[]{0x103F,0x1025,0x1043,0x1003}) Spi(a,0,(IntPtr)1,3); int f, s; SpiGet(0x26,0,out f,0); SpiGet(0x1024,0,out s,0); Console.WriteLine("OS drag full {0} shadows {1}", f, s); }
 [DllImport("user32.dll")] public static extern bool SetSysColors(int n, int[] a, int[] b);
 [DllImport("user32.dll")] public static extern long GetWindowLongPtrW(IntPtr h, int i);
 [DllImport("user32.dll")] public static extern IntPtr SendMessageTimeoutW(IntPtr h, int m, IntPtr w, IntPtr l, uint f, uint t, out IntPtr r);
 [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h, int a, out R r, int s);
 [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h, int a, out int r, int s);
 [DllImport("winmm.dll")] public static extern uint timeBeginPeriod(uint t);
 delegate bool E(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] static extern bool EnumWindows(E e, IntPtr l);
 [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out int p);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 public static List<long> Seen(int pid) { var l = new List<long>(); EnumWindows((h, x) => { int p; GetWindowThreadProcessId(h, out p); if (p == pid && IsWindowVisible(h)) { var s = new StringBuilder(99); GetClassName(h, s, 99); R r; GetWindowRect(h, out r); if (s.ToString() != "KokshaShadow" && r.Rr-r.L > 200 && r.L > -5000) l.Add((long)h); } return true; }, IntPtr.Zero); return l; }
 [DllImport("user32.dll")] static extern void mouse_event(uint f, int x, int y, uint d, IntPtr e);
 public static void Pull(IntPtr h, int x, int y, int dx, int dy, int sw, int sh, string name) { R a, b; GetWindowRect(h, out a); Move(x, y, sw, sh); Thread.Sleep(200); Mouse(2); Thread.Sleep(50); for (int i = 1; i <= 10; i++) { Move(x+dx*i/10, y+dy*i/10, sw, sh); Thread.Sleep(15); } Thread.Sleep(100); Mouse(4); Thread.Sleep(400); GetWindowRect(h, out b); Console.WriteLine("DRAG {0}: {1},{2} {3}x{4} -> {5},{6} {7}x{8}", name, a.L, a.T, a.Rr-a.L, a.B-a.T, b.L, b.T, b.Rr-b.L, b.B-b.T); }
 public static void Click(int x, int y, int sw, int sh, bool right, int times) { Move(x, y, sw, sh); Thread.Sleep(150); for (int i = 0; i < times; i++) { Mouse(right ? 8u : 2u); Thread.Sleep(30); Mouse(right ? 16u : 4u); Thread.Sleep(60); } Thread.Sleep(600); }
 public static void Windows(int pid) { EnumWindows((h, l) => { int p; GetWindowThreadProcessId(h, out p); if (p == pid && IsWindowVisible(h)) { var s = new StringBuilder(99); GetClassName(h, s, 99); R r; GetWindowRect(h, out r); Console.WriteLine("  win {0} {1} {2},{3} {4}x{5} style {6:x} ex {7:x}", h, s, r.L, r.T, r.Rr-r.L, r.B-r.T, GetWindowLongPtrW(h,-16), GetWindowLongPtrW(h,-20)); } return true; }, IntPtr.Zero); }
 static void Mouse(uint f) { SendInput(1, new[]{ new I{ type=0, m=new M{ flags=f } } }, Marshal.SizeOf(typeof(I))); }
 static void Move(int x, int y, int sw, int sh) { SendInput(1, new[]{ new I{ type=0, m=new M{ dx=(x*65535+sw/2)/(sw-1), dy=(y*65535+sh/2)/(sh-1), flags=0x8001 } } }, Marshal.SizeOf(typeof(I))); }
 public static void Drag(IntPtr h, int sw, int sh, string name, int hold) {
  timeBeginPeriod(1); R a; GetWindowRect(h, out a); int x = (a.L+a.Rr)/2, y = a.T+14; Move(x, y, sw, sh); Thread.Sleep(400);
  P c0; GetCursorPos(out c0); var t = Stopwatch.StartNew(); bool stop = false; double first = -1, firstLag = 0, max = 0, sum = 0; int n = 0; var line = new StringBuilder(); double next = 0;
  double begun = 0;
  var w = new Thread(() => { while (!stop) { R r; GetWindowRect(h, out r); P c; GetCursorPos(out c); double lag = (c.X-c0.X)-(r.L-a.L); double now = t.Elapsed.TotalMilliseconds;
    if (begun > 0) { if (first < 0 && r.L != a.L) { first = now-begun; firstLag = lag; } if (lag > max) max = lag; sum += lag; n++; if (now >= next) { line.Append((int)lag).Append(' '); next = now + 15; } } Thread.Sleep(0); Thread.SpinWait(200); } }); w.Priority = ThreadPriority.AboveNormal; w.Start();
  Mouse(2); Thread.Sleep(hold); begun = t.Elapsed.TotalMilliseconds; next = begun;
  for (int i = 1; i <= 50; i++) { Move(x+i*4, y, sw, sh); while (t.Elapsed.TotalMilliseconds < begun + i*8) Thread.Sleep(1); }
  Thread.Sleep(150); stop = true; w.Join(); Mouse(4); Thread.Sleep(200); R b; GetWindowRect(h, out b);
  Console.WriteLine("DRAG {0,-22} hold {1,3}: moves after {2,5:0} ms and {3,3} px, lag max {4,3} px, mean {5,5:0.0}, went {6} | {7}", name, hold, first, firstLag, max, sum/Math.Max(n,1), b.L-a.L, line);
  SetWindowPos(h, IntPtr.Zero, a.L, a.T, 0, 0, 0x15); Thread.Sleep(700); }
}
'@
[F]::SetProcessDPIAware() | Out-Null
$d = "C:\frame"; mkdir $d -Force | Out-Null; $n = 0
$sw = [Windows.Forms.Screen]::PrimaryScreen.Bounds.Width; $sh = [Windows.Forms.Screen]::PrimaryScreen.Bounds.Height
echo "OS $([Environment]::OSVersion.Version) screen $sw x $sh"
$v = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects"; New-Item $v -Force | Out-Null; Set-ItemProperty $v VisualFXSetting 1 -Type DWord
[F]::Effects()
Get-Process | ? { $_.MainWindowHandle -ne 0 } | % { echo "OS open: $($_.Name)"; if ($_.Name -ne "explorer") { [F]::ShowWindow($_.MainWindowHandle, 0) | Out-Null } }
[F]::ShowWindow([F]::GetConsoleWindow(), 0) | Out-Null
[F]::SystemParametersInfo(20, 0, "", 3) | Out-Null
function Back($c) { [F]::SetSysColors(1, @(1), @($c)) | Out-Null; Start-Sleep 1 }
# The corners of the window with what is around it, enlarged.
function Shot($h, $what) {
  $r = New-Object F+R; [F]::GetWindowRect($h, [ref]$r) | Out-Null
  $s = 26; $z = 5; $p = New-Object Drawing.Bitmap (4*$s*$z + 12), ($s*$z)
  $g = [Drawing.Graphics]::FromImage($p); $g.InterpolationMode = 'NearestNeighbor'; $g.PixelOffsetMode = 'Half'; $g.Clear([Drawing.Color]::Magenta)
  $o = New-Object Drawing.Bitmap $s, $s; $k = 0
  foreach ($at in @(@(($r.L-13), ($r.T-13)), @(($r.Rr-13), ($r.T-13)), @(($r.L-13), ($r.B-13)), @(($r.Rr-13), ($r.B-13)))) {
    $q = [Drawing.Graphics]::FromImage($o); $q.CopyFromScreen($at[0], $at[1], 0, 0, $o.Size); $q.Dispose()
    if ($k -eq 0) { $row = (0..25 | % { '{0:x6}' -f ($o.GetPixel($_, 25).ToArgb() -band 0xffffff) }) -join ' '; echo "  left $row"; $row = (0..25 | % { '{0:x6}' -f ($o.GetPixel(25, $_).ToArgb() -band 0xffffff) }) -join ' '; echo "  top  $row" }
    $g.DrawImage($o, (New-Object Drawing.Rectangle ($k*($s*$z+4)), 0, ($s*$z), ($s*$z))); $k++ }
  $m = New-Object IO.MemoryStream; $p.Save($m, [Drawing.Imaging.ImageFormat]::Png)
  $script:n++; echo "SHOT $script:n $what"; echo ("PNG $script:n " + [Convert]::ToBase64String($m.ToArray()))
}
function Main($name) { (Get-Process $name -ErrorAction SilentlyContinue | ? { $_.MainWindowHandle -ne 0 } | Select-Object -First 1) }
function Check($name) {
  $p = Main $name; if (-not $p) { echo "error: no window of $name"; return }
  $h = $p.MainWindowHandle
  [F]::SetWindowPos($h, [IntPtr]::Zero, 120, 90, 700, 520, 0x14) | Out-Null; Start-Sleep 1
  $r = New-Object F+R; $c = New-Object F+R; $e = New-Object F+R; $on = 0
  [F]::GetWindowRect($h, [ref]$r) | Out-Null; [F]::GetClientRect($h, [ref]$c) | Out-Null
  [F]::DwmGetWindowAttribute($h, 9, [ref]$e, 16) | Out-Null; [F]::DwmGetWindowAttribute($h, 1, [ref]$on, 4) | Out-Null
  echo "$name window $($r.L),$($r.T) $($r.Rr-$r.L)x$($r.B-$r.T) client $($c.Rr)x$($c.B) seen $($e.L),$($e.T) $($e.Rr-$e.L)x$($e.B-$e.T) frame by dwm $on"
  [F]::Windows($p.Id)
  foreach ($b in @(@("gray", 0x808080))) { Back $b[1]
    [F]::SetForegroundWindow($h) | Out-Null; Start-Sleep 1; Shot $h "$name active, $($b[0])"
    $f = New-Object Windows.Forms.Form; $f.StartPosition = 'Manual'; $f.SetBounds(($sw-160), 0, 150, 100); $f.TopMost = $true; $f.Show(); $f.Activate(); [F]::SetForegroundWindow($f.Handle) | Out-Null; [Windows.Forms.Application]::DoEvents(); Start-Sleep 1
    Shot $h "$name inactive, $($b[0]) (front: $([F]::GetForegroundWindow() -eq $f.Handle))"; $f.Close(); [Windows.Forms.Application]::DoEvents() }
  if ($name -eq "koksha") { foreach ($w in @(@("minimized and back", 6, 9), @("maximized and back", 3, 9), @("hidden and back", 0, 5))) {
    [F]::ShowWindow($h, $w[1]) | Out-Null; Start-Sleep 1; [F]::ShowWindow($h, $w[2]) | Out-Null; Start-Sleep 1; Shot $h "$name $($w[0])" } }
  [F]::SetForegroundWindow($h) | Out-Null; Start-Sleep 1
  foreach ($i in 1..3) { [F]::Drag($h, $sw, $sh, "$name", 120) }
  [F]::Drag($h, $sw, $sh, "$name", 10); [F]::Drag($h, $sw, $sh, "$name", 10)
}
function Corner($what, $x, $y, $w, $h) {
  $p = New-Object Drawing.Bitmap $w, $h; $g = [Drawing.Graphics]::FromImage($p); $g.CopyFromScreen($x, $y, 0, 0, $p.Size)
  $m = New-Object IO.MemoryStream; $p.Save($m, [Drawing.Imaging.ImageFormat]::Png); $script:n++; echo "SHOT $script:n $what"; echo ("PNG $script:n " + [Convert]::ToBase64String($m.ToArray())) }
function Report($p) { [F]::Windows($p.Id) }
Back 0x909090
$env:KOKSHA_PHASES = $d
foreach ($hidden in @($false, $true)) {
  Remove-Item "$d\*.txt" -ErrorAction SilentlyContinue
  if ($hidden) { $env:KOKSHA_HIDDEN = "1"; $p = Start-Process $Smoke -ArgumentList "--hidden" -PassThru } else { $p = Start-Process $Smoke -PassThru }
  $was = ""; $until = (Get-Date).AddSeconds(150); $other = $null
  while (-not $p.HasExited -and (Get-Date) -lt $until) {
    Start-Sleep -Milliseconds 200; [Windows.Forms.Application]::DoEvents()
    $now = Get-Content "$d\phase.txt" -Raw -ErrorAction SilentlyContinue
    if (-not $now -or $now -eq $was) { continue }
    $was = $now; echo "OS -- $now"; Start-Sleep -Milliseconds 900
    if ($now -eq "behind") { $other = New-Object Windows.Forms.Form; $other.StartPosition = 'Manual'; $other.SetBounds(0, 0, 500, 400); $other.Show(); [F]::SetForegroundWindow($other.Handle) | Out-Null; continue }
    if ($now -like "popup*") { Corner $now ($sw - 400) ($sh - 190) 400 140; continue }
    if ($now -eq "full screen" -or $now -eq "maximized") { Corner "$now, right top" ($sw - 200) 0 200 60; continue }
    if ($now -eq "drag") { $h = $p.MainWindowHandle; if ($h -eq 0) { $h = [IntPtr]([F]::Seen($p.Id)[0]) }
      [F]::SetForegroundWindow($h) | Out-Null; [F]::SetWindowPos($h, [IntPtr]::Zero, 60, 60, 800, 560, 0x14) | Out-Null; Start-Sleep 1
      foreach ($i in 1..3) { [F]::Drag($h, $sw, $sh, "koksha", 120) }; [F]::Drag($h, $sw, $sh, "koksha", 10)
      [F]::Pull($h, 865, 300, 60, 0, $sw, $sh, "right edge from outside"); [F]::Pull($h, 54, 54, 20, 30, $sw, $sh, "left top corner from outside"); [F]::Pull($h, 400, ((New-Object F+R) | % { $r = $_; [F]::GetWindowRect($h, [ref]$r) | Out-Null; $r.B + 5 }), 0, 40, $sw, $sh, "bottom edge from outside")
      [F]::SetWindowPos($h, [IntPtr]::Zero, 60, 60, 800, 560, 0x14) | Out-Null; Start-Sleep 1; $c = New-Object F+R; [F]::GetClientRect($h, [ref]$c) | Out-Null; $o = New-Object F+P; [F]::ClientToScreen($h, [ref]$o) | Out-Null; echo "DRAG content $($o.X),$($o.Y) $($c.Rr)x$($c.B)"
      $re = $o.X + $c.Rr; $be = $o.Y + $c.B
      [F]::Pull($h, ($re + 2), 300, 60, 0, $sw, $sh, "right edge, 2 px outside the content"); [F]::Pull($h, 400, ($be + 2), 0, 30, $sw, $sh, "bottom edge, 2 px outside the content"); [F]::Pull($h, 400, ($o.Y + 1), 0, 20, $sw, $sh, "top edge, 1 px inside the content")
      $r = New-Object F+R; [F]::GetWindowRect($h, [ref]$r) | Out-Null
      [F]::Click(($r.L + 300), ($r.T + 15), $sw, $sh, $true, 1); echo "DRAG after the right click:"; [F]::Windows($p.Id); Corner "menu of the title" $r.L $r.T 700 400; [Windows.Forms.SendKeys]::SendWait("{ESC}"); Start-Sleep 1
      [F]::Click(($r.L + 300), ($r.T + 15), $sw, $sh, $false, 2); $z = New-Object F+R; [F]::GetWindowRect($h, [ref]$z) | Out-Null; echo "DRAG double click: $($z.L),$($z.T) $($z.Rr-$z.L)x$($z.B-$z.T)"; Corner "double click" ($sw - 200) 0 200 60
      [F]::Click(($r.L + 300), 15, $sw, $sh, $false, 2); [F]::GetWindowRect($h, [ref]$z) | Out-Null; echo "DRAG and again: $($z.L),$($z.T) $($z.Rr-$z.L)x$($z.B-$z.T)"
      Start-Sleep 1; continue }
    if ($now -eq "end") { continue }
    Report $p
    foreach ($h in [F]::Seen($p.Id)) { Shot ([IntPtr]$h) "$now" }
  }
  if ($other) { $other.Close() }
  Get-Content "$d\log.txt" -ErrorAction SilentlyContinue | % { "OS log $_" }
  if (-not $p.HasExited) { $p.Kill() }
}
