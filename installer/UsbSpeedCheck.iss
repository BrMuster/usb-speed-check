; Builds "USB Speed Check Setup.exe" with Inno Setup 7. Run .\build.ps1
; Installs for the current user only (no admin password). /DTEST builds a throwaway test copy.

#define App "{app}\USB Speed Check.exe"
#define Version GetVersionNumbersString("files\USB Speed Check.exe")
#ifdef TEST
  #define Name "USB Speed Check Test"
#else
  #define Name "USB Speed Check"
#endif

[Setup]
AppId={#Name}
AppName={#Name}
AppVersion={#Version}
AppVerName={#Name}
AppPublisher=BrMuster
VersionInfoVersion={#Version}
#ifndef TEST
AppMutex=UsbSpeedCheckApp
#endif
DefaultDirName={autopf}\{#Name}
PrivilegesRequired=lowest
DisableDirPage=yes
DisableProgramGroupPage=yes
WizardStyle=modern
DisableWelcomePage=no
WizardImageFile=wizard_side.png
WizardSmallImageFile=wizard_small.png
SetupIconFile=files\usbspeed.ico
UninstallDisplayIcon={app}\usbspeed.ico
OutputDir=.
OutputBaseFilename={#Name} Setup
Compression=lzma2
SolidCompression=yes

[Messages]
WelcomeLabel2=This will install [name/ver] on your computer.%n%nMade by BrMuster.%nIt shows how fast your USB devices are connected. It only reads, and changes nothing.

[Tasks]
Name: desktopicon; Description: "Put a shortcut on the desktop"

[Files]
Source: "files\*"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\usb_speed.ps1"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#Name}"; Filename: "{#App}"; IconFilename: "{app}\usbspeed.ico"; AppUserModelID: "UsbSpeedCheck"
Name: "{autodesktop}\{#Name}"; Filename: "{#App}"; IconFilename: "{app}\usbspeed.ico"; AppUserModelID: "UsbSpeedCheck"; Tasks: desktopicon

[Run]
Filename: "{#App}"; Description: "Open {#Name} now"; Flags: postinstall nowait skipifsilent

[UninstallDelete]
Type: files; Name: "{localappdata}\UsbSpeedCheck\error.log"
Type: dirifempty; Name: "{localappdata}\UsbSpeedCheck"
