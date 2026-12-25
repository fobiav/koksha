Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class S { [DllImport("shell32.dll", CharSet=CharSet.Unicode)] public static extern void SHChangeNotify(int e, uint f, string a, IntPtr b);
[DllImport("shell32.dll")] public static extern void SHChangeNotify(int e, uint f, IntPtr a, IntPtr b); }
'@
$here = $PSScriptRoot; $d = "C:\pin"; mkdir $d -Force | Out-Null
$csc = "C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $csc /nologo /target:winexe "/win32icon:$here\old.ico" "/out:$d\pinned.exe" "$here\app.cs"
& $csc /nologo /target:winexe "/win32icon:$here\blue.ico" "/out:$d\blue.exe" "$here\app.cs"
Copy-Item "$here\*.ico" $d
$n = 0
function Shot($what) {
  Start-Sleep 2
  $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds
  $p = New-Object Drawing.Bitmap $b.Width, 60
  $g = [Drawing.Graphics]::FromImage($p); $g.CopyFromScreen(0, $b.Height - 60, 0, 0, $p.Size)
  $m = New-Object IO.MemoryStream; $p.Save($m, [Drawing.Imaging.ImageFormat]::Png)
  $script:n++; echo "SHOT $script:n $what"; echo ("PNG $script:n " + [Convert]::ToBase64String($m.ToArray()))
}
function Lnk($path, $icon) { $s = (New-Object -ComObject WScript.Shell).CreateShortcut($path); $s.TargetPath = "$d\pinned.exe"; if ($icon) { $s.IconLocation = $icon }; $s.Save() }
echo "OS $([Environment]::OSVersion.Version) explorer: $((Get-Process explorer -ErrorAction SilentlyContinue).Count)"
function Tell($what) { Set-Content "$d\do.txt" $what -Encoding ascii; Start-Sleep 1 }
function End { Get-Process pinned -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1 }
$menu = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Pinned.lnk"; Lnk $menu $null; Start-Sleep 3
Start-Process "$d\pinned.exe"; Shot "menu link, no id: old exe, blue window"
Tell "red 32 16"; Shot "no id, red"
End; Copy-Item "$d\blue.exe" "$d\pinned.exe" -Force
Start-Process "$d\pinned.exe"; Shot "no id, blue exe"
End; Start-Process "$d\pinned.exe" -ArgumentList "Koksha.App"; Shot "id, blue 32"
Tell "blue 24 16"; Shot "id, blue 24"
Tell "blue 24 24"; Shot "id, blue 24 24"
Tell "red 32 16"; Shot "id, red"
Tell "blue 32 16"; Shot "id, blue again"
Tell "new"; Shot "id, second window"
End
@"
<?xml version="1.0" encoding="utf-8"?>
<LayoutModificationTemplate xmlns="http://schemas.microsoft.com/Start/2014/LayoutModification" xmlns:defaultlayout="http://schemas.microsoft.com/Start/2014/FullDefaultLayout" xmlns:start="http://schemas.microsoft.com/Start/2014/StartLayout" xmlns:taskbar="http://schemas.microsoft.com/Start/2014/TaskbarLayout" Version="1">
<CustomTaskbarLayoutCollection PinListPlacement="Replace"><defaultlayout:TaskbarLayout><taskbar:TaskbarPinList>
<taskbar:DesktopApp DesktopApplicationLinkPath="$menu" />
</taskbar:TaskbarPinList></defaultlayout:TaskbarLayout></CustomTaskbarLayoutCollection></LayoutModificationTemplate>
"@ | Set-Content "$d\layout.xml" -Encoding utf8
$k = "HKCU:\Software\Policies\Microsoft\Windows\Explorer"; New-Item $k -Force | Out-Null
Set-ItemProperty $k StartLayoutFile "$d\layout.xml" -Type ExpandString; Set-ItemProperty $k LockedStartLayout 1 -Type DWord
Get-Process explorer -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 8
if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer; Start-Sleep 10 }
$bar = "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar"
Get-ChildItem $bar | % { "PINNED $($_.Name)" }
Shot "pinned, not started"
Start-Process "$d\pinned.exe"; Shot "pinned, no id"
End; Start-Process "$d\pinned.exe" -ArgumentList "Koksha.App"; Shot "pinned without id, started with id"
Tell "red 32 16"; Shot "same, red"
End
