Add-Type @'
using System; using System.Runtime.InteropServices; using System.Text; using System.Threading; using System.Diagnostics;
public static class L {
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L_,T,Rr,B; }
  delegate bool E(IntPtr h,IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(E e,IntPtr l);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
  [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetClassNameW(IntPtr h,StringBuilder s,int n);
  [DllImport("user32.dll")] static extern int GetWindowRgnBox(IntPtr h,out R r);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h,out R r);
  [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h,int i);
  [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern IntPtr GetProp(IntPtr h,string s);
  [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h,int a,out int v,int s);
  public static void Life(string exe){ var p=Process.Start(exe); var s=Stopwatch.StartNew(); string last="";
    while(s.ElapsedMilliseconds<9000){ EnumWindows((h,l)=>{ uint q; GetWindowThreadProcessId(h,out q); if(q!=p.Id) return true; var c=new StringBuilder(99); GetClassNameW(h,c,99); if(c.ToString()!="FLUTTER_RUNNER_WIN32_WINDOW") return true;
      int nc; DwmGetWindowAttribute(h,1,out nc,4); R g,r; int rg=GetWindowRgnBox(h,out g); GetWindowRect(h,out r);
      string t="nc "+nc+" region "+rg+" style "+GetWindowLong(h,-16).ToString("x")+" "+(r.Rr-r.L_)+"x"+(r.B-r.T)+" hidden "+GetProp(h,"NativeAPITitleBarHidden")+" frameless "+GetProp(h,"NativeAPIFramelessClient")+" noshadow "+GetProp(h,"NativeAPINoShadow")+" off "+GetProp(h,"NativeAPIDwmNcDisabled");
      if(t!=last){ last=t; Console.WriteLine(s.ElapsedMilliseconds+" "+t);} return true; },IntPtr.Zero); Thread.Sleep(1);} }
}
'@
[L]::Life("$PWD\build\windows\x64\runner\Release\koksha.exe")
Stop-Process -Name koksha -Force
Start-Sleep 1
