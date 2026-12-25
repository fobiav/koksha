Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class S { [DllImport("shell32.dll", CharSet=CharSet.Unicode)] public static extern void SHChangeNotify(int e, uint f, string a, IntPtr b);
[DllImport("shell32.dll")] public static extern void SHChangeNotify(int e, uint f, IntPtr a, IntPtr b);
[DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, int m, IntPtr w, IntPtr l);
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr LoadImage(IntPtr h, string n, uint t, int x, int y, uint f); }
'@

$here = $PSScriptRoot; $d = "C:\pin"; mkdir $d -Force | Out-Null; Copy-Item "$here\*.ico" $d
$n = 0
function Shot($what) {
  Start-Sleep 3
  $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds
  $p = New-Object Drawing.Bitmap $b.Width, 60
  $g = [Drawing.Graphics]::FromImage($p); $g.CopyFromScreen(0, $b.Height - 60, 0, 0, $p.Size)
  $m = New-Object IO.MemoryStream; $p.Save($m, [Drawing.Imaging.ImageFormat]::Png)
  $script:n++; echo "SHOT $script:n $what"; echo ("PNG $script:n " + [Convert]::ToBase64String($m.ToArray()))
}

$red = [S]::LoadImage([IntPtr]::Zero, "$d\red.ico", 1, 32, 32, 0x10)
function Icon($h) { $w = (Get-Process koksha | ? { $_.MainWindowHandle -ne 0 } | Select-Object -First 1).MainWindowHandle
  echo "window $w, before $([S]::SendMessage($w, 0x7F, [IntPtr]1, [IntPtr]::Zero))"
  [S]::SendMessage($w, 0x80, [IntPtr]1, $h) | Out-Null; [S]::SendMessage($w, 0x80, [IntPtr]0, $h) | Out-Null }
$menu = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs"
$exe = "$env:LOCALAPPDATA\Programs\space.koksha\koksha.exe"
function End { Get-Process koksha -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2 }
foreach ($v in "0.1.21", "0.1.22") {
  curl.exe -sSLo "$d\setup-$v.exe" "https://github.com/fobiav/koksha/releases/download/v$v/koksha-windows-x64-setup.exe"
  Start-Process "$d\setup-$v.exe" -ArgumentList "/S" -Wait; End
  Start-Process $exe; Start-Sleep 12; Shot "$v started"
}
Get-ChildItem $menu | % { "MENU $($_.Name)" }
Icon $red; Shot "window icon red"
Icon ([IntPtr]::Zero); Shot "window icon usual"
[S]::SHChangeNotify(0x08000000, 0x1000, [IntPtr]::Zero, [IntPtr]::Zero); Shot "ASSOCCHANGED"
End; Remove-Item "$menu\Koksha*.lnk"; Start-Sleep 5
Start-Process $exe; Start-Sleep 10; Shot "no link in the menu"
Icon $red; Shot "no link in the menu, window icon red"
End
