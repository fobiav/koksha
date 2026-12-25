Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices; using System.Threading;
public static class H {
 public delegate IntPtr P(int c, IntPtr w, IntPtr l);
 [StructLayout(LayoutKind.Sequential)] public struct M { public int x,y; public uint d,f,t; public IntPtr e; }
 [StructLayout(LayoutKind.Sequential)] public struct I { public int type; public int pad; public int dx,dy; public uint d,f,t; public IntPtr e; }
 [StructLayout(LayoutKind.Sequential)] public struct PT { public int x,y; }
 [DllImport("user32.dll")] static extern IntPtr SetWindowsHookExW(int i, P p, IntPtr m, uint t);
 [DllImport("user32.dll")] static extern IntPtr CallNextHookEx(IntPtr h,int c,IntPtr w,IntPtr l);
 [DllImport("user32.dll")] static extern int GetMessageW(IntPtr m, IntPtr h, uint a, uint b);
 [DllImport("user32.dll")] static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] static extern bool GetCursorPos(out PT p);
 [DllImport("user32.dll")] static extern uint SendInput(uint n, I[] i, int s);
 [DllImport("user32.dll")] static extern int GetSystemMetrics(int i);
 static P keep;
 static IntPtr On(int c, IntPtr w, IntPtr l) { var m=(M)Marshal.PtrToStructure(l,typeof(M)); Console.WriteLine("HOOK msg "+w+" at "+m.x+","+m.y+" flags "+m.f); return CallNextHookEx(IntPtr.Zero,c,w,l); }
 static void Loop() { keep=On; Console.WriteLine("HOOK set "+SetWindowsHookExW(14,keep,IntPtr.Zero,0)); var b=Marshal.AllocHGlobal(64); while(GetMessageW(b,IntPtr.Zero,0,0)>0){} }
 static void Send(int x,int y){ var i=new I[1]; i[0].dx=(int)((x*65536L+GetSystemMetrics(78)-1)/GetSystemMetrics(78)); i[0].dy=(int)((y*65536L+GetSystemMetrics(79)-1)/GetSystemMetrics(79)); i[0].f=0xC001; SendInput(1,i,Marshal.SizeOf(typeof(I))); PT p; GetCursorPos(out p); Console.WriteLine("SENT "+x+","+y+" cursor right after "+p.x+","+p.y); }
 public static void Run(){ var t=new Thread(Loop); t.IsBackground=true; t.Start(); Thread.Sleep(500);
  for(int k=1;k<6;k++){ Send(100*k,50*k); Thread.Sleep(200);} 
  for(int k=1;k<6;k++){ Console.WriteLine("PUT "+(70*k)+","+(60*k)); SetCursorPos(70*k,60*k); Thread.Sleep(200);} }
}
'@
[H]::Run()
