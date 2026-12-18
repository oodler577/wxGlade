; ISCC 6.3+ receives PayloadDir, AppVersion and Variant via /D.
; Both distributions keep their own install location and uninstall history.
#if Variant == "compat"
  #define ProductName "wxGlade"
#elif Variant == "upstream"
  #define ProductName "wxGlade (Upstream)"
#else
  #error Unknown wxGlade packaging variant
#endif

#if FileExists(PayloadDir + "\icons\wxglade128.ico")
  #define AppIcon "icons\wxglade128.ico"
#elif FileExists(PayloadDir + "\icons\wxglade.ico")
  #define AppIcon "icons\wxglade.ico"
#endif

[Setup]
AppId=oodler577.wxGlade.{#Variant}
AppName={#ProductName}
AppVersion={#AppVersion}
VersionInfoVersion={#AppVersion}.0
AppPublisher=oodler577
AppPublisherURL=https://github.com/oodler577/wxGlade
AppUpdatesURL=https://github.com/oodler577/wxGlade/releases
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
DefaultDirName={localappdata}\Programs\{#ProductName}
DisableProgramGroupPage=yes
LicenseFile={#PayloadDir}\LICENSE.txt
#ifdef AppIcon
SetupIconFile={#PayloadDir}\{#AppIcon}
#else
  #define AppIcon "wxgladew.exe"
#endif
UninstallDisplayIcon={app}\{#AppIcon}
WizardStyle=modern
Compression=lzma2/fast
SolidCompression=yes
RestartApplications=no

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#PayloadDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{userprograms}\{#ProductName}"; Filename: "{app}\wxgladew.exe"; WorkingDir: "{app}"; IconFilename: "{app}\{#AppIcon}"
Name: "{userdesktop}\{#ProductName}"; Filename: "{app}\wxgladew.exe"; WorkingDir: "{app}"; IconFilename: "{app}\{#AppIcon}"; Tasks: desktopicon

[Run]
Filename: "{app}\wxgladew.exe"; WorkingDir: "{app}"; Description: "{cm:LaunchProgram,{#ProductName}}"; Flags: nowait postinstall skipifsilent
