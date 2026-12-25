$ErrorActionPreference = "Stop"
Add-Type -ReferencedAssemblies System.Drawing,System.Windows.Forms @'
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices; using System.Threading; using System.Diagnostics; using System.Windows.Forms; using System.IO;
public class W : Form {
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L,T,Rr,B; }
  [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h,int a,ref int v,int s);
  [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h,int a,out int v,int s);
  [DllImport("dwmapi.dll")] static extern int DwmExtendFrameIntoClientArea(IntPtr h,ref R m);
  [DllImport("uxtheme.dll",CharSet=CharSet.Unicode)] static extern int SetWindowTheme(IntPtr h,string a,string b);
  [DllImport("user32.dll")] static extern int GetWindowRgnBox(IntPtr h,out R r);
  [DllImport("user32.dll")] static extern int SetWindowRgn(IntPtr h,IntPtr r,bool d);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h,IntPtr a,int x,int y,int w,int hh,uint f);
  [DllImport("user32.dll")] static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] static extern void mouse_event(uint f,int x,int y,uint d,IntPtr e);
  [DllImport("user32.dll")] static extern IntPtr DefWindowProc(IntPtr h,int m,IntPtr w,IntPtr l);
  public bool Full, EatActivate, Minus, EatPaint, EatUah;
  public W(){ FormBorderStyle=FormBorderStyle.Sizable; BackColor=Color.FromArgb(20,30,40); StartPosition=FormStartPosition.Manual; Location=new Point(40,40); Size=new Size(500,400); Text="tiny"; }
  protected override void WndProc(ref Message m){
    if(m.Msg==0x83 && Full && m.WParam!=IntPtr.Zero){ m.Result=IntPtr.Zero; return; }
    if(m.Msg==0x85 && EatPaint){ m.Result=IntPtr.Zero; return; }
    if((m.Msg==0xAE||m.Msg==0xAF) && EatUah){ m.Result=IntPtr.Zero; return; }
    if(m.Msg==0x86 && EatActivate){ m.Result=(IntPtr)1; return; }
    if(m.Msg==0x86 && Minus){ m.Result=DefWindowProc(m.HWnd,m.Msg,m.WParam,(IntPtr)(-1)); return; }
    if(m.Msg==0x31F) Console.WriteLine("   nc changed "+m.WParam);
    base.WndProc(ref m);
  }
  public string Info(){ int nc; DwmGetWindowAttribute(Handle,1,out nc,4); R g; return "nc "+nc+" region "+GetWindowRgnBox(Handle,out g); }
  static void Pump(int ms){ var s=Stopwatch.StartNew(); while(s.ElapsedMilliseconds<ms){ Application.DoEvents(); Thread.Sleep(2);} }
  static void Click(int x,int y){ SetCursorPos(x,y); mouse_event(2,0,0,0,IntPtr.Zero); mouse_event(4,0,0,0,IntPtr.Zero); }
  int Bright(){ var b=new Bitmap(500,40,PixelFormat.Format24bppRgb); using(var g=Graphics.FromImage(b)) g.CopyFromScreen(40,40,0,0,b.Size); int n=0; for(int x=10;x<490;x+=6){ var c=b.GetPixel(x,10); if(c.R+c.G+c.B>420) n++; } b.Dispose(); return n*100/80; }
  public void Policy(int p){ DwmSetWindowAttribute(Handle,2,ref p,4); }
  public void Margin(int t){ var m=new R{L=0,T=0,Rr=t,B=0}; DwmExtendFrameIntoClientArea(Handle,ref m); }
  public void Changed(){ SetWindowPos(Handle,IntPtr.Zero,0,0,0,0,0x37); }
  public void NoTheme(){ SetWindowTheme(Handle,"",""); }
  public void NoRgn(){ SetWindowRgn(Handle,IntPtr.Zero,false); }
  static string Save(string name){ var b=new Bitmap(700,260); using(var g=Graphics.FromImage(b)) g.CopyFromScreen(20,20,0,0,b.Size); var m=new MemoryStream(); b.Save(m,ImageFormat.Jpeg); return Convert.ToBase64String(m.ToArray()); }
  public static void Run(string name, Action<W> set, Action<W> after){
    var w=new W(); set(w); w.Show(); Pump(400); Console.WriteLine("== "+name); Console.WriteLine("  shown "+w.Info()); after(w); Pump(400); Console.WriteLine("  set "+w.Info());
    var o=new Form{StartPosition=FormStartPosition.Manual,Location=new Point(600,350),Size=new Size(200,200)}; o.Show(); Pump(200);
    int worst=0; for(int i=0;i<4;i++){ Click(700,480); for(int k=0;k<10;k++){ Pump(20); worst=Math.Max(worst,w.Bright()); } Click(200,200); for(int k=0;k<10;k++){ Pump(20); worst=Math.Max(worst,w.Bright()); } }
    w.Text="other"; Pump(100); worst=Math.Max(worst,w.Bright());
    Console.WriteLine("  worst "+worst+"%  "+w.Info());
    var t=Save(name); Console.WriteLine("IMG "+name); for(int i=0;i<t.Length;i+=2000) Console.WriteLine("B64 "+t.Substring(i,Math.Min(2000,t.Length-i)));
    w.Close(); o.Close(); Pump(200);
  }
  public static void All(){
    Run("plain", w=>{}, w=>{});
    Run("full-enabled-margin", w=>{}, w=>{ w.Policy(2); w.Margin(1); w.Full=true; w.EatPaint=w.EatUah=w.Minus=true; w.Changed(); });
    Run("full-style-margin-nothing-eaten", w=>{}, w=>{ w.Policy(0); w.Margin(1); w.Full=true; w.Changed(); });
    Run("full-enabled-margin-nothing-eaten", w=>{}, w=>{ w.Policy(2); w.Margin(1); w.Full=true; w.Changed(); });
    Run("full-from-start", w=>{ w.Full=true; w.EatPaint=w.EatUah=w.Minus=true; }, w=>{ w.Policy(2); w.Margin(1); w.Changed(); });
    Run("disabled-minus", w=>{}, w=>{ w.Policy(1); w.Full=true; w.EatPaint=w.EatUah=w.Minus=true; w.Changed(); });
    Run("disabled-eat", w=>{}, w=>{ w.Policy(1); w.Full=true; w.EatPaint=w.EatUah=w.EatActivate=true; w.Changed(); });
    Run("disabled-notheme", w=>{}, w=>{ w.Policy(1); w.Full=true; w.EatPaint=w.EatUah=w.Minus=true; w.NoTheme(); w.Changed(); });
    Run("disabled-then-enabled", w=>{}, w=>{ w.Policy(1); w.Full=true; w.EatPaint=w.EatUah=w.Minus=true; w.Changed(); Pump(300); Console.WriteLine("  off "+w.Info()); w.Policy(2); w.Margin(1); w.NoRgn(); w.Changed(); });
  }
}
'@
[W]::All()
