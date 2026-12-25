using System; using System.Drawing; using System.Windows.Forms; using System.IO; using System.Runtime.InteropServices;
class A : Form {
  [DllImport("user32.dll")] static extern IntPtr SendMessage(IntPtr h, int m, IntPtr w, IntPtr l);
  Icon red; string dir = AppDomain.CurrentDomain.BaseDirectory;
  A() { Text = "Pinned"; Width = 300; Height = 200; ShowIcon = true;
    // No own icon: the one of the class, as in a usual window.
    var t = new Timer(); t.Interval = 300; t.Tick += (s, e) => {
      if (File.Exists(dir + "red.txt")) { File.Delete(dir + "red.txt"); red = new Icon(dir + "red.ico", 32, 32); SendMessage(Handle, 0x80, (IntPtr)1, red.Handle); SendMessage(Handle, 0x80, (IntPtr)0, red.Handle); }
      if (File.Exists(dir + "usual.txt")) { File.Delete(dir + "usual.txt"); SendMessage(Handle, 0x80, (IntPtr)1, IntPtr.Zero); SendMessage(Handle, 0x80, (IntPtr)0, IntPtr.Zero); }
    }; t.Start(); }
  [STAThread] static void Main() { Application.Run(new A { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath) }); }
}
