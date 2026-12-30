& {
# Shows the speed of each USB device plugged into this computer. It only reads, it changes nothing.
Write-Host 'Checking your USB devices, this takes a few seconds...'
if (-not ('UsbSpeed' -as [type])) {
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices; using Microsoft.Win32.SafeHandles;
public static class UsbSpeed {
  [DllImport("kernel32.dll", CharSet=CharSet.Unicode)] public static extern SafeFileHandle CreateFile(string n, uint a, uint s, IntPtr sa, uint c, uint f, IntPtr t);
  [DllImport("kernel32.dll")] public static extern bool DeviceIoControl(SafeFileHandle h, uint code, byte[] i, int il, byte[] o, int ol, out int r, IntPtr ov);
}
'@
}
$all = Get-PnpDevice -PresentOnly | Where-Object { $_.InstanceId -like 'USB*' }
$found = foreach ($hub in $all) {
  $path = '\\?\' + $hub.InstanceId.Replace('\', '#') + '#{f18a0e88-c30c-11d0-8815-00a0c906bed8}'
  $h = [UsbSpeed]::CreateFile($path, 0x40000000, 2, [IntPtr]::Zero, 3, 0, [IntPtr]::Zero)
  if ($h.IsInvalid) { continue }
  foreach ($port in 1..32) {
    $b = New-Object byte[] 512; $b[0] = $port; $r = 0
    if (-not [UsbSpeed]::DeviceIoControl($h, 0x220448, $b, 512, $b, 512, [ref]$r, [IntPtr]::Zero)) { continue }
    if ([BitConverter]::ToInt32($b, 31) -ne 1 -or $b[24] -ne 0) { continue }
    $p = New-Object byte[] 600; $p[0] = $port
    $known = [UsbSpeed]::DeviceIoControl($h, 0x220458, $p, 600, $p, 600, [ref]$r, [IntPtr]::Zero)
    # skip parts built into the computer (webcam, Bluetooth): their port is not one you can plug into
    if ($known -and $hub.InstanceId -like 'USB\ROOT_HUB*' -and -not ($p[8] -band 1)) { continue }
    $v = New-Object byte[] 16; $v[0] = $port; $v[4] = 16; $v[8] = 4
    $null = [UsbSpeed]::DeviceIoControl($h, 0x22045C, $v, 16, $v, 16, [ref]$r, [IntPtr]::Zero)
    $id = 'USB\VID_{0:X4}&PID_{1:X4}\*' -f [BitConverter]::ToUInt16($b, 12), [BitConverter]::ToUInt16($b, 14)
    $dev = $all | Where-Object { $_.InstanceId -like $id } | Select-Object -First 1
    if (-not $dev) { continue }
    $name = (Get-PnpDeviceProperty -InstanceId $dev.InstanceId -KeyName 'DEVPKEY_Device_BusReportedDeviceDesc').Data
    if (-not $name) { $name = $dev.FriendlyName }
    if ($v[12] -band 4) { $now = 10000; $speed = 'USB 3 SuperSpeed+ (10 Gbps or more)' }
    elseif ($v[12] -band 1) { $now = 5000; $speed = 'USB 3 SuperSpeed (5 Gbps)' }
    elseif ($b[23] -eq 2) { $now = 480; $speed = 'USB 2.0 High Speed (480 Mbps)' }
    else { $now = 12; $speed = 'Slow USB (12 Mbps or less), normal for mice and keyboards' }
    $max = if ($v[12] -band 8) { 10000 } elseif ($v[12] -band 2) { [Math]::Max(5000, $now) } else { $now }
    if ($max -gt $now) { $speed += ' - this device CAN go faster' }
    # a USB 3 socket has a partner port for its fast wires
    $portUsb3 = if ($known) { $now -ge 5000 -or [BitConverter]::ToUInt16($p, 14) -ne 0 } else { $null }
    [pscustomobject]@{ Device = $name; Speed = $speed; CanGoFaster = $max -gt $now; Now = $now; Max = $max; PortUsb3 = $portUsb3; IsDrive = $dev.Service -in 'USBSTOR', 'UASPStor' }
  }
  $h.Close()
}
if ($UsbSpeedRaw) { return $found }   # the app window draws the list itself
if ($found) { $found | Format-Table Device, Speed -AutoSize -Wrap | Out-Host }
else { Write-Host 'No USB devices could be read.' }
$null = Read-Host 'Press Enter to close'
}
