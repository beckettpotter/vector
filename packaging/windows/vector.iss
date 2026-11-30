; Windows installer for Vector (Inno Setup 6). The release workflow runs:
;   iscc /DAppVersion=2.1.0 /DSourceDir=<flutter build folder> packaging\windows\vector.iss
; It installs for the current user only, so no administrator password is needed.

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\..\app\build\windows\x64\runner\Release"
#endif

[Setup]
AppId={{6F3C2E8A-5B1D-4C7E-9A42-0D8B7E1F3A65}
AppName=Vector
AppVersion={#AppVersion}
AppPublisher=Vector rocketry club project
DefaultDirName={localappdata}\Programs\Vector
DefaultGroupName=Vector
PrivilegesRequired=lowest
OutputBaseFilename=Vector-{#AppVersion}-windows-setup
OutputDir=..\..\dist
Compression=lzma2
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\vector.exe
WizardStyle=modern

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{group}\Vector"; Filename: "{app}\vector.exe"
Name: "{userdesktop}\Vector"; Filename: "{app}\vector.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Put a Vector icon on the desktop"; Flags: unchecked

[Run]
Filename: "{app}\vector.exe"; Description: "Start Vector now"; Flags: nowait postinstall skipifsilent
