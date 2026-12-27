# Before a release: the built Windows app starts, and it takes the place of the previous release even
# when that one hangs while closing. Run on a Windows without the app of its own:
#   tool/check_windows_start.ps1 <folder with the built app>
param([Parameter(Mandatory)][string]$New)
$ErrorActionPreference = "Stop"

Add-Type 'using System; using System.Runtime.InteropServices; public class Native { [DllImport("ntdll.dll")] public static extern int NtSuspendProcess(IntPtr process); }'
$work = Join-Path ([IO.Path]::GetTempPath()) "koksha-check"
$app = Join-Path $work "app"
$log = Join-Path $env:APPDATA "space.koksha\koksha\koksha.log"

function Fail($what) {
  if (Test-Path $log) { Get-Content $log -Encoding utf8 -Tail 40 }
  Get-Process koksha -ErrorAction SilentlyContinue | Stop-Process -Force
  Write-Host "FAIL: $what"
  exit 1
}
# The interface is on screen: the window is shown only with the first frame.
function Wait-App($what, [int]$besides = 0) {
  foreach ($i in 1..60) {
    Start-Sleep 1
    $p = Get-Process koksha -ErrorAction SilentlyContinue |
      Where-Object { $_.Id -ne $besides -and $_.MainWindowHandle -ne 0 -and $_.Responding } | Select-Object -First 1
    if ($p) {
      Start-Sleep 5
      if ($p.HasExited) { Fail "${what}: started and went away" }
      Write-Host "ok   $what"
      return $p
    }
  }
  Fail "${what}: no window"
}

# Without these the app starts, but noise is not removed.
foreach ($file in "onnxruntime.dll", "msvcp140_1.dll", "licenses\onnxruntime\LICENSE", "licenses\LICENSE-DPDFNET") {
  if (-not (Test-Path (Join-Path $New $file))) { Fail "no $file next to the app" }
}

if (Test-Path $work) { Remove-Item $work -Recurse }
New-Item $work -ItemType Directory | Out-Null
$zip = "koksha-windows-x64-portable.zip"
Invoke-WebRequest "https://github.com/fobiav/koksha/releases/latest/download/$zip" -OutFile "$work\$zip"
Expand-Archive "$work\$zip" $app
New-Item "$work\update" -ItemType Directory | Out-Null
Copy-Item $New "$work\update\new" -Recurse
$New = "$work\update\new"

$old = Start-Process "$app\koksha.exe" -PassThru
Wait-App "the previous release starts" | Out-Null
[Native]::NtSuspendProcess($old.Handle) | Out-Null
Start-Process "$New\koksha.exe" -WorkingDirectory $New -ArgumentList "--apply-update", "`"$app`"", $old.Id
$p = Wait-App "the update goes on when the previous release hangs" $old.Id
$hash = { param($folder) (Get-FileHash "$folder\koksha_core.dll").Hash }
if ((& $hash $app) -ne (& $hash $New)) { Fail "the files are still old" }

[Native]::NtSuspendProcess($p.Handle) | Out-Null
Start-Process "$app\koksha.exe"
$p = Wait-App "a new start does not stumble over a hung copy" $p.Id

$p.CloseMainWindow() | Out-Null
Get-Process koksha -ErrorAction SilentlyContinue | Stop-Process -Force
if (Select-String -Path $log -Pattern "  Crash: " -Quiet) { Fail "a crash in the log" }
Get-Content $log -Encoding utf8 -Tail 10
