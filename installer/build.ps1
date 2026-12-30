# Rebuilds "USB Speed Check.exe" and then "USB Speed Check Setup.exe". Add -Test for the throwaway copy.
param([switch]$Test)
$ErrorActionPreference = 'Stop'
$files = Join-Path $PSScriptRoot 'files'
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'   # comes with Windows
$iscc = Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 7\ISCC.exe'

& $csc /nologo /target:winexe "/win32icon:$files\usbspeed.ico" "/out:$files\USB Speed Check.exe" "$PSScriptRoot\launcher.cs"
if ($LASTEXITCODE) { throw 'Launcher did not compile.' }

$extra = @(if ($Test) { '/DTEST' })
& $iscc /Q @extra (Join-Path $PSScriptRoot 'UsbSpeedCheck.iss')
if ($LASTEXITCODE) { throw 'Setup did not compile.' }
'Built.'
