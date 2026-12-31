; Inno Setup script for the Windows installer. Build it with:
;   ISCC.exe windows\acceleratedweka.iss
; The output is windows\dist\acceleratedWEKA-Setup.exe.

#define AppName "acceleratedWEKA"
; The version of acceleratedWEKA, which is also the release tag. The WEKA
; version is separate: see WEKA_VERSION in provision.sh.
#define AppVersion "0.1.0"
#define WekaCommand "-d acceleratedWEKA -u root"

[Setup]
AppId={{6D0B8C39-5B0E-4C0C-9C64-0B7B5E1D7A52}
AppName={#AppName}
AppVersion={#AppVersion}
; The version in the properties of the .exe file, which is 0.0.0.0 by default.
VersionInfoVersion={#AppVersion}
AppPublisher=University of Waikato
AppPublisherURL=https://github.com/Waikato/acceleratedWEKA
; WSL distributions belong to one user, so this is a per-user install.
; install.ps1 asks for administrator rights only to turn on WSL.
PrivilegesRequired=lowest
DefaultDirName={localappdata}\Programs\{#AppName}
DisableDirPage=yes
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64os
ArchitecturesInstallIn64BitMode=x64os
MinVersion=10.0.22000
LicenseFile=..\LICENSE
OutputDir=dist
OutputBaseFilename={#AppName}-Setup
WizardStyle=modern

[Files]
Source: "install.ps1"; DestDir: "{app}"
Source: "uninstall.ps1"; DestDir: "{app}"
Source: "provision.sh"; DestDir: "{app}"
Source: "weka-run.sh"; DestDir: "{app}"
Source: "weka.cmd"; DestDir: "{app}"

[Icons]
; wslg.exe starts Linux GUI programs without a console window. It has no --exec option.
Name: "{autoprograms}\{#AppName}\{#AppName}"; Filename: "{commonpf64}\WSL\wslg.exe"; Parameters: "{#WekaCommand} --cd ""{%USERPROFILE}"" -- /opt/accelweka/bin/weka"
Name: "{autoprograms}\{#AppName}\{#AppName} command prompt"; Filename: "{cmd}"; Parameters: "/k set ""PATH={app};%PATH%"""; WorkingDir: "{%USERPROFILE}"

[Run]
Filename: "{commonpf64}\WSL\wslg.exe"; Parameters: "{#WekaCommand} --cd ""{%USERPROFILE}"" -- /opt/accelweka/bin/weka"; Description: "Start {#AppName}"; Flags: postinstall nowait skipifsilent; Check: EnvironmentReady

[Messages]
ReadyLabel2b=Setup will create a separate Linux environment for acceleratedWEKA and download several GB into it. This can take a while.
ConfirmUninstall=Remove %1 and its Linux environment? Files saved inside that environment will be deleted. Files in your Windows folders are kept.

[Code]
var
  Ready: Boolean;

function EnvironmentReady: Boolean;
begin
  Result := Ready;
end;

{ Runs install.ps1 in a visible window, so that its progress can be seen. }
function RunInstallScript(Script, Step: String; var Error: String): Integer;
var
  ErrorFile: String;
  Text: AnsiString;
begin
  ErrorFile := ExpandConstant('{tmp}\error.txt');
  DeleteFile(ErrorFile);
  if not Exec(ExpandConstant('{sysnative}\WindowsPowerShell\v1.0\powershell.exe'),
    '-NoProfile -ExecutionPolicy Bypass -File "' + Script + '" -Step ' + Step +
    ' -ErrorFile "' + ErrorFile + '"', '', SW_SHOWNORMAL, ewWaitUntilTerminated, Result) then
    Result := 1;
  Error := 'The setup script stopped unexpectedly.';
  if LoadStringFromFile(ErrorFile, Text) then
    Error := String(Text);
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Error: String;
begin
  Result := '';
  ExtractTemporaryFile('install.ps1');
  case RunInstallScript(ExpandConstant('{tmp}\install.ps1'), 'Prerequisites', Error) of
    0: ;
    3010:
      begin
        { Open Setup again after the restart. }
        RegWriteStringValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\RunOnce',
          '{#AppName}Setup', '"' + ExpandConstant('{srcexe}') + '"');
        NeedsRestart := True;
        Result := 'Windows must restart to finish turning on WSL. Setup will open again after you sign in.';
      end;
  else
    Result := Error;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Error: String;
begin
  if CurStep <> ssPostInstall then
    Exit;
  WizardForm.StatusLabel.Caption := 'Installing acceleratedWEKA. Progress is shown in the other window.';
  repeat
    Ready := RunInstallScript(ExpandConstant('{app}\install.ps1'), 'Environment', Error) = 0;
  until Ready or (SuppressibleMsgBox(Error, mbError, MB_RETRYCANCEL, IDCANCEL) <> IDRETRY);
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if (CurPageID = wpFinished) and not Ready then
  begin
    WizardForm.FinishedHeadingLabel.Caption := 'acceleratedWEKA is not ready to use';
    WizardForm.FinishedLabel.Caption := 'The Linux environment could not be installed. Run Setup again to retry, or uninstall acceleratedWEKA from Windows Settings.';
  end;
end;

function GetCustomSetupExitCode: Integer;
begin
  if Ready then
    Result := 0
  else
    Result := 1;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Code: Integer;
begin
  if CurUninstallStep <> usUninstall then
    Exit;
  if not Exec(ExpandConstant('{sysnative}\WindowsPowerShell\v1.0\powershell.exe'),
    '-NoProfile -ExecutionPolicy Bypass -File "' + ExpandConstant('{app}\uninstall.ps1') + '"',
    '', SW_HIDE, ewWaitUntilTerminated, Code) or (Code <> 0) then
    SuppressibleMsgBox('The Linux environment could not be removed. To remove it yourself, run: wsl --unregister acceleratedWEKA',
      mbError, MB_OK, IDOK);
end;
