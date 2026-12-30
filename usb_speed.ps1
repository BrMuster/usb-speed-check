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
    $v = New-Object byte[] 16; $v[0] = $port; $v[4] = 16; $v[8] = 4
    $null = [UsbSpeed]::DeviceIoControl($h, 0x22045C, $v, 16, $v, 16, [ref]$r, [IntPtr]::Zero)
    $id = 'USB\VID_{0:X4}&PID_{1:X4}\*' -f [BitConverter]::ToUInt16($b, 12), [BitConverter]::ToUInt16($b, 14)
    $dev = $all | Where-Object { $_.InstanceId -like $id } | Select-Object -First 1
    if (-not $dev) { continue }
    $name = (Get-PnpDeviceProperty -InstanceId $dev.InstanceId -KeyName 'DEVPKEY_Device_BusReportedDeviceDesc').Data
    if (-not $name) { $name = $dev.FriendlyName }
    if ($v[12] -band 4) { $speed = 'USB 3 SuperSpeed+ (10 Gbps or more)' }
    elseif ($v[12] -band 1) { $speed = 'USB 3 SuperSpeed (5 Gbps)' }
    elseif ($b[23] -eq 2) { $speed = 'USB 2.0 High Speed (480 Mbps)' }
    else { $speed = 'Slow USB (12 Mbps or less), normal for mice and keyboards' }
    if (($v[12] -band 2) -and -not ($v[12] -band 1)) { $speed += ' - this device CAN go faster' }
    [pscustomobject]@{ Device = $name; Speed = $speed; CanGoFaster = $speed -like '*CAN go faster' }
  }
  $h.Close()
}
if ($UsbSpeedRaw) { return $found }   # the app window draws the list itself
if ($found) { $found | Format-Table Device, Speed -AutoSize -Wrap | Out-Host }
else { Write-Host 'No USB devices could be read.' }
$null = Read-Host 'Press Enter to close'
}
