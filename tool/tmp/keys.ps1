param([string]$Exe,[string]$Out)
$ErrorActionPreference='Continue'
Add-Type -ReferencedAssemblies System.Drawing,System.Windows.Forms @'
using System;using System.Runtime.InteropServices;using System.Threading;using System.Text;using System.Diagnostics;
public static class K{
 [StructLayout(LayoutKind.Sequential)] struct KI{public ushort vk,scan;public uint flags,time;public IntPtr extra;public int p1,p2;}
 [StructLayout(LayoutKind.Sequential)] struct IN{public uint type;public KI k;}
 [StructLayout(LayoutKind.Sequential)] public struct R{public int l,t,r,b;}
 [StructLayout(LayoutKind.Sequential)] struct G{public int cb;public uint flags;public IntPtr a,f,c,m,s,ca;public R r;}
 [DllImport("user32.dll",SetLastError=true)] static extern uint SendInput(uint n,IN[] i,int cb);
 [DllImport("user32.dll")] static extern bool GetGUIThreadInfo(uint t,ref G g);
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out R r);
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,int x,int y,uint d,IntPtr e);
 [DllImport("user32.dll")] static extern uint MapVirtualKey(uint c,uint t);
 [DllImport("user32.dll")] public static extern IntPtr GetKeyboardLayout(uint t);
 public static void Key(ushort vk,bool up){var i=new IN[1];i[0].type=1;i[0].k.vk=vk;i[0].k.scan=(ushort)MapVirtualKey(vk,0);i[0].k.flags=up?2u:0u;uint n=SendInput(1,i,Marshal.SizeOf(typeof(IN)));if(n!=1)Console.WriteLine("SendInput failed "+Marshal.GetLastWin32Error());Thread.Sleep(40);}
 public static void Tap(ushort vk){Key(vk,false);Key(vk,true);}
 public static uint T(IntPtr h){uint p;return GetWindowThreadProcessId(h,out p);}
 public static string Mode(IntPtr h){var g=new G();g.cb=Marshal.SizeOf(typeof(G));GetGUIThreadInfo(T(h),ref g);return "flags=0x"+g.flags.ToString("x")+((g.flags&4)!=0?" MENU MODE":"")+" layout="+GetKeyboardLayout(T(h)).ToString("x");}
 public static void Click(int x,int y){SetCursorPos(x,y);Thread.Sleep(80);mouse_event(2,0,0,0,IntPtr.Zero);Thread.Sleep(60);mouse_event(4,0,0,0,IntPtr.Zero);Thread.Sleep(300);}
}
'@
function Shot($n){ $b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$m=New-Object System.Drawing.Bitmap $b.Width,$b.Height;$g=[System.Drawing.Graphics]::FromImage($m);$g.CopyFromScreen(0,0,0,0,$m.Size);$m.Save("$Out\$n.png") }
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
$l=New-WinUserLanguageList en-US;$l.Add('ru-RU');Set-WinUserLanguageList $l -Force
Start-Sleep 5
$p=Start-Process $Exe -PassThru
Start-Sleep 20
$p.Refresh();$h=$p.MainWindowHandle
[K]::SetForegroundWindow($h)|Out-Null
$r=New-Object K+R;[K]::GetWindowRect($h,[ref]$r)|Out-Null
"window $h $($r.l),$($r.t) $($r.r),$($r.b) foreground $([K]::GetForegroundWindow())"
Shot 'start'
$x=($r.l+$r.r)/2
foreach($f in @($env:AT -split ' ')){ [K]::Click($x,$r.t+[int]$f) }
"typed ab: ";[K]::Tap(0x41);[K]::Tap(0x42);[K]::Mode($h)
# Shift+Alt, both orders of pressing and releasing.
$S=0xA0;$A=0xA4
$ways=[ordered]@{'alt shift, shift up first'=@($A,$S,$S,$A);'alt shift, alt up first'=@($A,$S,$A,$S);'shift alt, alt up first'=@($S,$A,$A,$S);'shift alt, shift up first'=@($S,$A,$S,$A);'alt alone'=@($A,$A)}
$i=0
foreach($w in $ways.Keys){
 $k=$ways[$w];$half=$k.Count/2
 for($n=0;$n -lt $k.Count;$n++){[K]::Key($k[$n],$n -ge $half)}
 Start-Sleep -Milliseconds 300
 "$w : $([K]::Mode($h))"
 [K]::Tap(0x43);[K]::Tap(0x44);Start-Sleep -Milliseconds 300
 "   after two letters: $([K]::Mode($h))"
 Shot "way$i";$i++
 [K]::Tap(0x1B);Start-Sleep -Milliseconds 200
}
[K]::Key($A,$false);[K]::Tap(0x20);[K]::Key($A,$true);Start-Sleep -Milliseconds 400
"alt space (a menu is right here): $([K]::Mode($h))"
[K]::Tap(0x1B)
Stop-Process -Id $p.Id -Force
