using System; using System.Drawing; using System.Windows.Forms; using System.IO; using System.Runtime.InteropServices;
class A : Form {
  [DllImport("user32.dll")] static extern IntPtr SendMessage(IntPtr h, int m, IntPtr w, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr LoadImage(IntPtr h, string n, uint t, int x, int y, uint f);
  [DllImport("shell32.dll", CharSet=CharSet.Unicode)] static extern int SetCurrentProcessExplicitAppUserModelID(string id);
  string dir = AppDomain.CurrentDomain.BaseDirectory;
  void Set(string f, int big, int small) { SendMessage(Handle, 0x80, (IntPtr)1, LoadImage(IntPtr.Zero, dir + f + ".ico", 1, big, big, 0x10)); SendMessage(Handle, 0x80, (IntPtr)0, LoadImage(IntPtr.Zero, dir + f + ".ico", 1, small, small, 0x10)); }
  A() { Text = "Test"; Width = 300; Height = 200;
    Shown += (s, e) => Set("blue", 32, 16);
    var t = new Timer(); t.Interval = 300; t.Tick += (s, e) => {
      var f = dir + "do.txt"; if (!File.Exists(f)) return; string c; try { c = File.ReadAllText(f); File.Delete(f); } catch { return; }
      var p = c.Trim().Split(' '); if (p[0] == "new") { var w = new Form { Text = "Second", Width = 200, Height = 100 }; w.Show(); } else Set(p[0], int.Parse(p[1]), int.Parse(p[2]));
    }; t.Start(); }
  [STAThread] static void Main(string[] a) { if (a.Length > 0) SetCurrentProcessExplicitAppUserModelID(a[0]); Application.Run(new A()); }
}
