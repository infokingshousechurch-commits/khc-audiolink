; KHC AudioLink - Windows installer (Inno Setup 6, free software). GPL-3.0-or-later.
; Copyright (C) 2026 King's House Church. Based on SonoBus's release/wininstaller.iss.
; Built by .github/workflows/khc-windows.yml:  iscc /DKHCVERSION=1.0.0 /DSRC=<staging dir> khc-audiolink.iss

#ifndef KHCVERSION
  #define KHCVERSION "1.0.0"
#endif
#ifndef SRC
  #define SRC "stage"
#endif

[Setup]
AppId={{113E673E-CA54-4593-9333-6B49531EB468}
AppName=KHC AudioLink
AppVersion={#KHCVERSION}
AppVerName=KHC AudioLink {#KHCVERSION} - King's House Church
AppPublisher=King's House Church
AppComments=Based on SonoBus by Sonosaurus LLC. Free software (GNU GPL v3 or later).
MinVersion=10.0
WizardStyle=modern
DefaultDirName={autopf}\KHC AudioLink
DefaultGroupName=KHC AudioLink
UninstallDisplayIcon={app}\KHC AudioLink.exe
Compression=lzma2
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputBaseFilename=KHC_AudioLink-{#KHCVERSION}-Windows-Setup
LicenseFile={#SRC}\LICENSE.txt
InfoBeforeFile={#SRC}\READ ME FIRST.txt
SetupIconFile={#SRC}\khc.ico
WizardImageFile={#SRC}\wizard.bmp
WizardSmallImageFile={#SRC}\wizard_small.bmp
SetupLogging=yes
DisableWelcomePage=no

[Files]
Source: "{#SRC}\KHC AudioLink.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SRC}\VST3\KHC AudioLink.vst3\*"; DestDir: "{commoncf64}\VST3\KHC AudioLink.vst3"; Flags: ignoreversion recursesubdirs createallsubdirs skipifsourcedoesntexist
Source: "{#SRC}\READ ME FIRST.txt"; DestDir: "{app}"; Flags: isreadme
Source: "{#SRC}\LICENSE.txt"; DestDir: "{app}"
Source: "{#SRC}\licences\*"; DestDir: "{app}\licences"; Flags: recursesubdirs createallsubdirs

[Icons]
Name: "{group}\KHC AudioLink"; Filename: "{app}\KHC AudioLink.exe"
Name: "{group}\Read me first"; Filename: "{app}\READ ME FIRST.txt"
Name: "{group}\Uninstall KHC AudioLink"; Filename: "{uninstallexe}"
Name: "{autodesktop}\KHC AudioLink"; Filename: "{app}\KHC AudioLink.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Create a desktop icon"; Flags: unchecked

[Run]
Filename: "{app}\KHC AudioLink.exe"; Description: "Start KHC AudioLink"; Flags: nowait postinstall skipifsilent
