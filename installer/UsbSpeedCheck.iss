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
AppPublisherURL=https://github.com/BrMuster
AppSupportURL=https://github.com/BrMuster/usb-speed-check#readme
AppUpdatesURL=https://github.com/BrMuster/usb-speed-check/releases/latest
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
WelcomeLabel2=This will install [name/ver] on your computer.%n%nIt shows how fast your USB devices are connected.

[Tasks]
Name: desktopicon; Description: "Put a shortcut on the desktop"

[Files]
Source: "files\*"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\usb_speed.ps1"; DestDir: "{app}"; Flags: ignoreversion
; frames of the USB progress bar, only used while setup runs
Source: "anim\*.bmp"; Flags: dontcopy

[Icons]
Name: "{autoprograms}\{#Name}"; Filename: "{#App}"; IconFilename: "{app}\usbspeed.ico"; AppUserModelID: "UsbSpeedCheck"
Name: "{autodesktop}\{#Name}"; Filename: "{#App}"; IconFilename: "{app}\usbspeed.ico"; AppUserModelID: "UsbSpeedCheck"; Tasks: desktopicon

[Run]
Filename: "{#App}"; Description: "Open {#Name} now"; Flags: postinstall nowait skipifsilent

[UninstallDelete]
Type: files; Name: "{localappdata}\UsbSpeedCheck\error.log"
Type: dirifempty; Name: "{localappdata}\UsbSpeedCheck"

[Code]
// The files copy in a blink, so Windows' green bar is hidden and a 3 second USB symbol fills up instead.
var
  Picture: TBitmapImage;

procedure ShowFrame(I: Integer);
begin
  Picture.Bitmap.LoadFromFile(ExpandConstant('{tmp}\usb') + Format('%.2d', [I]) + '.bmp');
  WizardForm.Refresh;
end;

// set up before the install page is ever shown, so the old bar never appears
procedure InitializeWizard;
begin
#ifndef TEST
  if WizardSilent then exit;
#endif
  ExtractTemporaryFiles('*.bmp');
  WizardForm.ProgressGauge.Visible := False;
  WizardForm.FilenameLabel.Visible := False;
  WizardForm.StatusLabel.Visible := False;

  Picture := TBitmapImage.Create(WizardForm);
  Picture.Parent := WizardForm.InstallingPage;
  Picture.Stretch := True;
  Picture.Width := ScaleX(312);
  Picture.Height := ScaleY(130);
  Picture.Left := (WizardForm.InstallingPage.Width - Picture.Width) div 2;
  Picture.Top := WizardForm.ProgressGauge.Top;
  ShowFrame(0);
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  I: Integer;
begin
#ifndef TEST
  if WizardSilent then exit;
#endif
  if CurStep = ssPostInstall then
  begin
    WizardForm.StatusLabel.Caption := 'Plugging things in...';
    WizardForm.StatusLabel.Visible := True;
    for I := 0 to 45 do
    begin
      if I = 45 then WizardForm.StatusLabel.Caption := 'All set!';
      ShowFrame(I);
      Sleep(65);
    end;
    Sleep(350);
  end;
end;
