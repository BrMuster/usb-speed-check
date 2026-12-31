# USB Speed Check

<img src="screenshot.png" alt="The USB Speed Check window" width="420">

Shows how fast each USB device plugged into a Windows computer is connected, and tells you when one could go faster.

- Installs for the current user only: no admin password, no internet.
- Remove it any time from Settings > Apps.

## No install needed

1. Open `usb_speed.ps1`, select all (Ctrl+A) and copy (Ctrl+C).
2. Open Windows PowerShell, right-click to paste, and press Enter.

Some work computers block PowerShell; if it is refused, leave it be.

## Build the installer

Needs Windows and [Inno Setup 7](https://jrsoftware.org/isinfo.php) (Python with Pillow only to redraw the art).

```powershell
.\installer\build.ps1
```

This makes `installer\USB Speed Check Setup.exe`.
