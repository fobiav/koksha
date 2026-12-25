$ErrorActionPreference = "Stop"
Add-Type -ReferencedAssemblies System.Drawing,System.Windows.Forms @'
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices; using System.Threading; using System.Diagnostics; using System.Text; using System.Collections.Generic;
public static class F {
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L,T,Rr,B; }
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out R r);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x,int y,int w,int hh,uint f);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,int x,int y,uint d,IntPtr e);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h,int i);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr GetProp(IntPtr h,string s);
  [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h,int a,out int v,int s);
  [DllImport("user32.dll")] public static extern int GetWindowRgnBox(IntPtr h, out R r);
  public static void Click(int x,int y){ SetCursorPos(x,y); Thread.Sleep(30); mouse_event(2,0,0,0,IntPtr.Zero); mouse_event(4,0,0,0,IntPtr.Zero); }
  static Bitmap Grab(int x,int y,int w,int h){ var b=new Bitmap(w,h,PixelFormat.Format24bppRgb); using(var g=Graphics.FromImage(b)) g.CopyFromScreen(x,y,0,0,new Size(w,h)); return b; }
  static int Bright(Bitmap b,int y){ int n=0; for(int x=10;x<b.Width-10;x+=7){ var c=b.GetPixel(x,y); if(c.R+c.G+c.B>420) n++; } return n*100/((b.Width-20)/7); }
  public static string Info(IntPtr h){ R r,c,g; GetWindowRect(h,out r); GetClientRect(h,out c); int nc; DwmGetWindowAttribute(h,1,out nc,4); int rg=GetWindowRgnBox(h,out g);
    return "rect "+(r.Rr-r.L)+"x"+(r.B-r.T)+" client "+c.Rr+"x"+c.B+" ncrendering "+nc+" style "+GetWindowLong(h,-16).ToString("x")+" region "+rg+" frameless "+GetProp(h,"NativeAPIFramelessClient")+" dwmoff "+GetProp(h,"NativeAPIDwmNcDisabled")+" hidden "+GetProp(h,"NativeAPITitleBarHidden"); }
  public static int Watch(IntPtr h,string file,int ms,int limit){ R r; GetWindowRect(h,out r); int worst=0,frames=0; var sw=Stopwatch.StartNew();
    while(sw.ElapsedMilliseconds<ms){ using(var b=Grab(r.L,r.T,r.Rr-r.L,60)){ frames++; int v=Math.Max(Bright(b,4),Bright(b,12)); if(v>worst){ worst=v; if(v>limit) using(var full=Grab(r.L-10,r.T-10,r.Rr-r.L+20,r.B-r.T+20)) { b.Save(file+"-top.png"); full.Save(file+".png"); } } } }
    Console.WriteLine("   worst "+worst+"% bright of "+frames+" frames"); return worst; }
}
'@
[F]::SetProcessDPIAware() | Out-Null
$zip="$env:TEMP\k.zip"; $app="$env:TEMP\k"
$ProgressPreference="SilentlyContinue"
Invoke-WebRequest "https://github.com/fobiav/koksha/releases/latest/download/koksha-windows-x64-portable.zip" -OutFile $zip
Expand-Archive $zip $app
Start-Process "$app\koksha.exe"
$h=[IntPtr]::Zero
foreach($i in 1..40){ Start-Sleep 1; $p=Get-Process koksha -ErrorAction SilentlyContinue | ? { $_.MainWindowHandle -ne 0 } | select -First 1; if($p){$h=$p.MainWindowHandle; break} }
Start-Sleep 5
Start-Process notepad; Start-Sleep 2
$n=(Get-Process notepad | select -First 1).MainWindowHandle
[F]::SetWindowPos($h,[IntPtr]::Zero,20,20,800,600,0x10) | Out-Null
[F]::SetWindowPos($n,[IntPtr]::Zero,850,300,160,300,0x10) | Out-Null
Start-Sleep 1
Write-Host ([F]::Info($h))
function Toggle($name){
  Write-Host "== $name"; Write-Host ([F]::Info($h))
  foreach($i in 1..6){
    [F]::Click(930,500); [F]::Watch($h,"$env:TEMP\$name-off$i",350,40) | Out-Null
    [F]::Click(300,100); [F]::Watch($h,"$env:TEMP\$name-on$i",350,40) | Out-Null
  }
  Write-Host ([F]::GetForegroundWindow() -eq $h)
}
Toggle "plain"
[F]::ShowWindow($h,6) | Out-Null; Start-Sleep 1; [F]::ShowWindow($h,9) | Out-Null; [F]::Watch($h,"$env:TEMP\restore",600,40) | Out-Null; Start-Sleep 1
Toggle "minimized"
[F]::ShowWindow($h,3) | Out-Null; Start-Sleep 1; [F]::ShowWindow($h,9) | Out-Null; [F]::Watch($h,"$env:TEMP\unmax",600,40) | Out-Null; Start-Sleep 1
Toggle "maximized"
Get-ChildItem $env:TEMP -Filter *.png | select -First 12 | % { $_.Name }
$x = Get-ChildItem $env:TEMP -Filter *.png | ? { $_.Name -notlike "*top*" } | select -First 1
if(-not $x){ Add-Type -AssemblyName System.Drawing; $b=New-Object Drawing.Bitmap 1024,768; [Drawing.Graphics]::FromImage($b).CopyFromScreen(0,0,0,0,$b.Size); $b.Save("$env:TEMP\z.png"); $x=Get-Item "$env:TEMP\z.png" }
$b=[Drawing.Image]::FromFile($x.FullName); $s=New-Object Drawing.Bitmap $b,([int]($b.Width*0.7)),([int]($b.Height*0.7)); $m=New-Object IO.MemoryStream; $s.Save($m,[Drawing.Imaging.ImageFormat]::Jpeg)
Write-Host "IMG $($x.Name)"; $t=[Convert]::ToBase64String($m.ToArray()); for($i=0;$i -lt $t.Length;$i+=2000){ Write-Host ("B64 "+$t.Substring($i,[Math]::Min(2000,$t.Length-$i))) }
