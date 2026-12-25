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
$v = "0.1.21"
curl.exe -sSLo "$d\setup.exe" "https://github.com/fobiav/koksha/releases/download/v$v/koksha-windows-x64-setup.exe"
Start-Process "$d\setup.exe" -ArgumentList "/S" -Wait; End
Start-Process $exe; Start-Sleep 12; Shot "$v started"
$old = Get-Process koksha | Select-Object -First 1
$new = "$env:TEMP\upd\update\new"; mkdir "$env:TEMP\upd\update" -Force | Out-Null; Copy-Item "$here\..\..\build\windows\x64\runner\Release" $new -Recurse
Start-Process "$new\koksha.exe" -WorkingDirectory $new -ArgumentList "--apply-update", "`"$(Split-Path $exe)`"", $old.Id
$old.CloseMainWindow() | Out-Null; Start-Sleep 25; Shot "updated"
Icon $red; Shot "window icon red"
Icon ([IntPtr]::Zero); Shot "window icon usual"
End

$menu = "$menu\Koksha.lnk"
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
Start-Process $exe; Start-Sleep 12; Shot "pinned, the app started"
End
