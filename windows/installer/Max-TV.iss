#ifndef PayloadDir
  #error PayloadDir is required
#endif
#ifndef OutputFolder
  #error OutputFolder is required
#endif
#ifndef ReleaseVersion
  #error ReleaseVersion is required
#endif
#ifndef FileVersion
  #error FileVersion is required
#endif

[Setup]
AppId={{863B4FD3-88FA-4B70-841F-94F352064743}
AppName=Max TV
AppVersion={#ReleaseVersion}
AppPublisher=Max TV contributors
DefaultDirName={localappdata}\Programs\Max TV
DefaultGroupName=Max TV
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
UninstallDisplayIcon={app}\max_tv.exe
UninstallDisplayName=Max TV
SetupIconFile=..\runner\resources\app_icon.ico
VersionInfoVersion={#FileVersion}
VersionInfoTextVersion={#ReleaseVersion}
VersionInfoDescription=Max TV Setup
OutputDir={#OutputFolder}
OutputBaseFilename=Max-TV-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "french"; MessagesFile: "compiler:Languages\French.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#PayloadDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Max TV"; Filename: "{app}\max_tv.exe"; WorkingDir: "{app}"
Name: "{userdesktop}\Max TV"; Filename: "{app}\max_tv.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\max_tv.exe"; Description: "{cm:LaunchProgram,Max TV}"; Flags: postinstall nowait skipifsilent unchecked
