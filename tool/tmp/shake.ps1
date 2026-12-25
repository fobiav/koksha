param([string]$Exe)
Add-Type -ReferencedAssemblies System.Drawing,System.Core @"
using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices; using System.Threading; using System.Diagnostics;
public static class Shake {
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L, T, Rr, B; }
  [DllImport("user32")] static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32")] static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int t, uint f);
  [DllImport("user32")] static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32")] static extern bool SetCursorPos(int x, int y);
  [DllImport("user32")] static extern void mouse_event(uint f, int x, int y, uint d, IntPtr e);
  [DllImport("user32")] static extern bool SetProcessDPIAware();
  delegate bool E(IntPtr h, IntPtr p);
  [DllImport("user32")] static extern bool EnumWindows(E e, IntPtr p);
  [DllImport("user32")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32")] static extern bool SystemParametersInfo(uint a, uint b, IntPtr c, uint d);
  static int[] Grab(int x, int y, int w, int h) {
    using (var b = new Bitmap(w, h, PixelFormat.Format32bppRgb)) {
      using (var g = Graphics.FromImage(b)) g.CopyFromScreen(x, y, 0, 0, new Size(w, h));
      var d = b.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadOnly, PixelFormat.Format32bppRgb);
      var a = new int[w * h]; Marshal.Copy(d.Scan0, a, 0, a.Length); b.UnlockBits(d); return a; } }
  static int Diff(int[] a, int[] b) { int n = 0; for (int i = 0; i < a.Length; i++) if (Math.Abs(((a[i] >> 8) & 255) - ((b[i] >> 8) & 255)) > 20) n++; return n; }
  public static string Run(int pid, int width, int height) {
    SystemParametersInfo(37, 1, IntPtr.Zero, 2); SetProcessDPIAware(); IntPtr win = IntPtr.Zero; int best = 0;
    EnumWindows((h, p) => { uint q; GetWindowThreadProcessId(h, out q); R r; if (q == pid && IsWindowVisible(h) && GetWindowRect(h, out r) && (r.Rr - r.L) * (r.B - r.T) > best) { best = (r.Rr - r.L) * (r.B - r.T); win = h; } return true; }, IntPtr.Zero);
    if (win == IntPtr.Zero) return "no window";
    SetWindowPos(win, new IntPtr(-1), 60, 60, width, height, 0); SetForegroundWindow(win); Thread.Sleep(2500);
    R w; GetWindowRect(win, out w);
    int gw = 130, gh = 30, gx = w.L + 10, gy = w.T + 2;
    SetCursorPos(5, 5); Thread.Sleep(500);
    var still = Grab(gx, gy, gw, gh); int ink = 0; foreach (var c in still) if (((c >> 8) & 255) > 110) ink++;
    var diffs = new List<int>(); var kinds = new Dictionary<string,int>(); bool go = true; int widest = 0; int shots = 0;
    var t = new Thread(() => { while (go) { var a = Grab(gx, gy, gw, gh); diffs.Add(Diff(still, a)); shots++;
      int l = -1, r = -1, tp = -1, bt = -1; int n = 0; for (int yy = 0; yy < gh; yy++) for (int xx = 0; xx < gw; xx++) if (((a[yy * gw + xx] >> 8) & 255) > 90) { n++; if (l < 0 || xx < l) l = xx; if (xx > r) r = xx; if (tp < 0) tp = yy; bt = yy; }
      string key = l + "-" + r + " " + tp + "-" + bt + " ink " + n; int have; kinds.TryGetValue(key, out have); kinds[key] = have + 1; } });
    SetCursorPos(w.Rr - 3, w.B - 3); Thread.Sleep(200); mouse_event(2, 0, 0, 0, IntPtr.Zero); Thread.Sleep(200); t.Start();
    int cx = w.Rr - 3, cy = w.B - 3; for (int i = 0; i < 400; i++) { int k = i % 80 < 40 ? 3 : -3; cx += k; cy += k; SetCursorPos(cx, cy); Thread.Sleep(10); if (i % 80 == 40) { R o; GetWindowRect(win, out o); widest = o.Rr - o.L; } }
    R e; GetWindowRect(win, out e); string pic; using (var b = new Bitmap(1024, 768)) { using (var g = Graphics.FromImage(b)) g.CopyFromScreen(0, 0, 0, 0, new Size(1024, 768)); using (var small = new Bitmap(b, new Size(512, 384))) using (var m = new System.IO.MemoryStream()) { small.Save(m, ImageFormat.Jpeg); pic = Convert.ToBase64String(m.ToArray()); } } go = false; t.Join(); mouse_event(4, 0, 0, 0, IntPtr.Zero);
    int bad = 0, max = 0; foreach (var d in diffs) { if (d > 12) bad++; if (d > max) max = d; }
    R mid; GetWindowRect(win, out mid);
    return string.Format("window {0}x{1}, ends {2}x{3}; ink {4}; pictures {5}, not like the still one {6}, worst {7} of {8}; kinds: {9}; widest {10}\nPIC {11}", w.Rr - w.L, w.B - w.T, mid.Rr - mid.L, mid.B - mid.T, ink, shots, bad, max, still.Length, string.Join(" | ", System.Linq.Enumerable.Select(System.Linq.Enumerable.Take(System.Linq.Enumerable.OrderByDescending(kinds, q => q.Value), 14), q => q.Value + "x " + q.Key)), widest, pic);
  }
}
"@
$p = Start-Process $Exe -PassThru
Start-Sleep 12
foreach ($s in (820, 580), (1000, 700)) { [Shake]::Run($p.Id, $s[0], $s[1]) }
$p.Kill()
