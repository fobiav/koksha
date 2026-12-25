param([string]$Name)
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
$b = [Windows.Forms.Screen]::PrimaryScreen.Bounds
$i = New-Object Drawing.Bitmap $b.Width, $b.Height
[Drawing.Graphics]::FromImage($i).CopyFromScreen(0, 0, 0, 0, $i.Size)
$s = New-Object Drawing.Bitmap $i, ([int]($b.Width*0.6)), ([int]($b.Height*0.6))
$m = New-Object IO.MemoryStream; $s.Save($m, [Drawing.Imaging.ImageFormat]::Jpeg)
echo "SHOT $Name"
echo "PNG $Name $([Convert]::ToBase64String($m.ToArray()))"
