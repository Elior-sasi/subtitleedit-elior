#ifndef Payload
  #define Payload "..\..\..\..\subtitleedit\publish\compact"
#endif
#ifndef BuildId
  #define BuildId "0"
#endif
[Setup]
AppId={{A2DD9D28-36CF-4277-B6E1-AC25F3999B61}
AppName=SubKit
AppVersion=5.4.0.3
AppVerName=SubKit — Elior build {#BuildId}
AppPublisher=Elior Sasi / Subtitle Edit contributors
DefaultDirName={localappdata}\Programs\SubtitleEditElior
DefaultGroupName=SubKit
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=output
OutputBaseFilename=SubtitleEdit-Elior-5.4.0-rc3-Setup
Compression=lzma2/fast
SolidCompression=yes
WizardStyle=modern
WizardSizePercent=120
ChangesAssociations=yes
CloseApplications=yes
RestartApplications=no
SetupIconFile=file-icons\SubKit.ico
UninstallDisplayIcon={app}\file-icons\SubKit.ico
DisableProgramGroupPage=yes

[Languages]
Name: "hebrew"; MessagesFile: "compiler:Languages\Hebrew.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Files]
Source: "{#Payload}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs; Excludes: "Settings*.json,*.srt,*.ass,*.ssa,*.vtt,*.ostproject,*.sework.json,*.dpapi,custom-installed.json,\CloudMfa\*"
Source: "file-icons\*.ico"; DestDir: "{app}\file-icons"; Flags: ignoreversion

[Icons]
Name: "{group}\SubKit"; Filename: "{app}\SubtitleEdit.exe"; WorkingDir: "{app}"; IconFilename: "{app}\file-icons\SubKit.ico"; AppUserModelID: "Elior.SubtitleEdit.Hebrew"
Name: "{userdesktop}\SubKit"; Filename: "{app}\SubtitleEdit.exe"; WorkingDir: "{app}"; IconFilename: "{app}\file-icons\SubKit.ico"; AppUserModelID: "Elior.SubtitleEdit.Hebrew"; Check: ShouldCreateDesktopShortcut

[Tasks]
Name: "desktopicon"; Description: "צור קיצור דרך בשולחן העבודה"; Flags: unchecked

[Registry]
Root: HKCU; Subkey: "Software\RegisteredApplications"; ValueType: string; ValueName: "SubtitleEditElior"; ValueData: "Software\SubtitleEditElior\Capabilities"; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\SubtitleEditElior\Capabilities"; ValueType: string; ValueName: "ApplicationName"; ValueData: "SubKit"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\SubtitleEditElior\Capabilities\FileAssociations"; ValueType: string; ValueName: ".srt"; ValueData: "Elior.SubtitleEdit.SRT"
Root: HKCU; Subkey: "Software\SubtitleEditElior\Capabilities\FileAssociations"; ValueType: string; ValueName: ".ass"; ValueData: "Elior.SubtitleEdit.ASS"
Root: HKCU; Subkey: "Software\SubtitleEditElior\Capabilities\FileAssociations"; ValueType: string; ValueName: ".ssa"; ValueData: "Elior.SubtitleEdit.SSA"
Root: HKCU; Subkey: "Software\SubtitleEditElior\Capabilities\FileAssociations"; ValueType: string; ValueName: ".vtt"; ValueData: "Elior.SubtitleEdit.VTT"
; Keep the legacy ProgID working for existing protected Windows UserChoice selections.
; Preserve protected UserChoice and third-party defaults.
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.Subtitle"; ValueType: string; ValueData: "Subtitle file — Elior"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.Subtitle"; ValueType: string; ValueName: "AppUserModelID"; ValueData: "Elior.SubtitleEdit.Hebrew"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.Subtitle\DefaultIcon"; ValueType: string; ValueData: "{app}\SubtitleEdit.exe,0"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.Subtitle\shell\open\command"; ValueType: string; ValueData: """{app}\SubtitleEdit.exe"" ""%1"""
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SRT"; ValueType: string; ValueData: "SubRip subtitle file"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SRT"; ValueType: string; ValueName: "AppUserModelID"; ValueData: "Elior.SubtitleEdit.Hebrew"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SRT\DefaultIcon"; ValueType: string; ValueData: "{app}\file-icons\srt.ico,0"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SRT\shell\open\command"; ValueType: string; ValueData: """{app}\SubtitleEdit.exe"" ""%1"""
Root: HKCU; Subkey: "Software\Classes\.srt\OpenWithProgids"; ValueType: string; ValueName: "Elior.SubtitleEdit.SRT"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.srt\OpenWithProgids"; ValueType: none; ValueName: "Elior.SubtitleEdit.Subtitle"; Flags: deletevalue
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.ASS"; ValueType: string; ValueData: "Advanced SubStation Alpha subtitle file"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.ASS"; ValueType: string; ValueName: "AppUserModelID"; ValueData: "Elior.SubtitleEdit.Hebrew"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.ASS\DefaultIcon"; ValueType: string; ValueData: "{app}\file-icons\ass.ico,0"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.ASS\shell\open\command"; ValueType: string; ValueData: """{app}\SubtitleEdit.exe"" ""%1"""
Root: HKCU; Subkey: "Software\Classes\.ass\OpenWithProgids"; ValueType: string; ValueName: "Elior.SubtitleEdit.ASS"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.ass\OpenWithProgids"; ValueType: none; ValueName: "Elior.SubtitleEdit.Subtitle"; Flags: deletevalue
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SSA"; ValueType: string; ValueData: "SubStation Alpha subtitle file"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SSA"; ValueType: string; ValueName: "AppUserModelID"; ValueData: "Elior.SubtitleEdit.Hebrew"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SSA\DefaultIcon"; ValueType: string; ValueData: "{app}\file-icons\ssa.ico,0"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SSA\shell\open\command"; ValueType: string; ValueData: """{app}\SubtitleEdit.exe"" ""%1"""
Root: HKCU; Subkey: "Software\Classes\.ssa\OpenWithProgids"; ValueType: string; ValueName: "Elior.SubtitleEdit.SSA"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.ssa\OpenWithProgids"; ValueType: none; ValueName: "Elior.SubtitleEdit.Subtitle"; Flags: deletevalue
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.VTT"; ValueType: string; ValueData: "WebVTT subtitle file"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.VTT"; ValueType: string; ValueName: "AppUserModelID"; ValueData: "Elior.SubtitleEdit.Hebrew"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.VTT\DefaultIcon"; ValueType: string; ValueData: "{app}\file-icons\vtt.ico,0"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.VTT\shell\open\command"; ValueType: string; ValueData: """{app}\SubtitleEdit.exe"" ""%1"""
Root: HKCU; Subkey: "Software\Classes\.vtt\OpenWithProgids"; ValueType: string; ValueName: "Elior.SubtitleEdit.VTT"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.vtt\OpenWithProgids"; ValueType: none; ValueName: "Elior.SubtitleEdit.Subtitle"; Flags: deletevalue
Root: HKCU; Subkey: "Software\SubtitleEditElior\Capabilities\FileAssociations"; ValueType: string; ValueName: ".dfxp"; ValueData: "Elior.SubtitleEdit.DFXP"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.DFXP"; ValueType: string; ValueData: "DFXP subtitle file"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.DFXP"; ValueType: string; ValueName: "AppUserModelID"; ValueData: "Elior.SubtitleEdit.Hebrew"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.DFXP\DefaultIcon"; ValueType: string; ValueData: "{app}\file-icons\dfxp.ico,0"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.DFXP\shell\open\command"; ValueType: string; ValueData: """{app}\SubtitleEdit.exe"" ""%1"""
Root: HKCU; Subkey: "Software\Classes\.dfxp\OpenWithProgids"; ValueType: string; ValueName: "Elior.SubtitleEdit.DFXP"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.dfxp\OpenWithProgids"; ValueType: none; ValueName: "Elior.SubtitleEdit.Subtitle"; Flags: deletevalue
Root: HKCU; Subkey: "Software\SubtitleEditElior\Capabilities\FileAssociations"; ValueType: string; ValueName: ".sbv"; ValueData: "Elior.SubtitleEdit.SBV"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SBV"; ValueType: string; ValueData: "YouTube SBV subtitle file"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SBV"; ValueType: string; ValueName: "AppUserModelID"; ValueData: "Elior.SubtitleEdit.Hebrew"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SBV\DefaultIcon"; ValueType: string; ValueData: "{app}\file-icons\sbv.ico,0"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SBV\shell\open\command"; ValueType: string; ValueData: """{app}\SubtitleEdit.exe"" ""%1"""
Root: HKCU; Subkey: "Software\Classes\.sbv\OpenWithProgids"; ValueType: string; ValueName: "Elior.SubtitleEdit.SBV"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.sbv\OpenWithProgids"; ValueType: none; ValueName: "Elior.SubtitleEdit.Subtitle"; Flags: deletevalue
Root: HKCU; Subkey: "Software\SubtitleEditElior\Capabilities\FileAssociations"; ValueType: string; ValueName: ".smi"; ValueData: "Elior.SubtitleEdit.SMI"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SMI"; ValueType: string; ValueData: "SAMI subtitle file"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SMI"; ValueType: string; ValueName: "AppUserModelID"; ValueData: "Elior.SubtitleEdit.Hebrew"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SMI\DefaultIcon"; ValueType: string; ValueData: "{app}\file-icons\smi.ico,0"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SMI\shell\open\command"; ValueType: string; ValueData: """{app}\SubtitleEdit.exe"" ""%1"""
Root: HKCU; Subkey: "Software\Classes\.smi\OpenWithProgids"; ValueType: string; ValueName: "Elior.SubtitleEdit.SMI"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.smi\OpenWithProgids"; ValueType: none; ValueName: "Elior.SubtitleEdit.Subtitle"; Flags: deletevalue
Root: HKCU; Subkey: "Software\SubtitleEditElior\Capabilities\FileAssociations"; ValueType: string; ValueName: ".stl"; ValueData: "Elior.SubtitleEdit.STL"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.STL"; ValueType: string; ValueData: "STL subtitle file"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.STL"; ValueType: string; ValueName: "AppUserModelID"; ValueData: "Elior.SubtitleEdit.Hebrew"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.STL\DefaultIcon"; ValueType: string; ValueData: "{app}\file-icons\stl.ico,0"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.STL\shell\open\command"; ValueType: string; ValueData: """{app}\SubtitleEdit.exe"" ""%1"""
Root: HKCU; Subkey: "Software\Classes\.stl\OpenWithProgids"; ValueType: string; ValueName: "Elior.SubtitleEdit.STL"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.stl\OpenWithProgids"; ValueType: none; ValueName: "Elior.SubtitleEdit.Subtitle"; Flags: deletevalue
Root: HKCU; Subkey: "Software\SubtitleEditElior\Capabilities\FileAssociations"; ValueType: string; ValueName: ".sub"; ValueData: "Elior.SubtitleEdit.SUB"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SUB"; ValueType: string; ValueData: "SUB subtitle file"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SUB"; ValueType: string; ValueName: "AppUserModelID"; ValueData: "Elior.SubtitleEdit.Hebrew"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SUB\DefaultIcon"; ValueType: string; ValueData: "{app}\file-icons\sub.ico,0"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.SUB\shell\open\command"; ValueType: string; ValueData: """{app}\SubtitleEdit.exe"" ""%1"""
Root: HKCU; Subkey: "Software\Classes\.sub\OpenWithProgids"; ValueType: string; ValueName: "Elior.SubtitleEdit.SUB"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.sub\OpenWithProgids"; ValueType: none; ValueName: "Elior.SubtitleEdit.Subtitle"; Flags: deletevalue
Root: HKCU; Subkey: "Software\SubtitleEditElior\Capabilities\FileAssociations"; ValueType: string; ValueName: ".ttml"; ValueData: "Elior.SubtitleEdit.TTML"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.TTML"; ValueType: string; ValueData: "TTML subtitle file"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.TTML"; ValueType: string; ValueName: "AppUserModelID"; ValueData: "Elior.SubtitleEdit.Hebrew"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.TTML\DefaultIcon"; ValueType: string; ValueData: "{app}\file-icons\ttml.ico,0"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.TTML\shell\open\command"; ValueType: string; ValueData: """{app}\SubtitleEdit.exe"" ""%1"""
Root: HKCU; Subkey: "Software\Classes\.ttml\OpenWithProgids"; ValueType: string; ValueName: "Elior.SubtitleEdit.TTML"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.ttml\OpenWithProgids"; ValueType: none; ValueName: "Elior.SubtitleEdit.Subtitle"; Flags: deletevalue
Root: HKCU; Subkey: "Software\SubtitleEditElior\Capabilities\FileAssociations"; ValueType: string; ValueName: ".txt"; ValueData: "Elior.SubtitleEdit.TXT"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.TXT"; ValueType: string; ValueData: "Plain text (SubKit)"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.TXT"; ValueType: string; ValueName: "AppUserModelID"; ValueData: "Elior.SubtitleEdit.Hebrew"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.TXT\DefaultIcon"; ValueType: string; ValueData: "{app}\file-icons\txt.ico,0"
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.TXT\shell\open\command"; ValueType: string; ValueData: """{app}\SubtitleEdit.exe"" ""%1"""
Root: HKCU; Subkey: "Software\Classes\.txt\OpenWithProgids"; ValueType: string; ValueName: "Elior.SubtitleEdit.TXT"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.txt\OpenWithProgids"; ValueType: none; ValueName: "Elior.SubtitleEdit.Subtitle"; Flags: deletevalue
; OST metadata is a companion file; give it a type and icon, not an open verb.
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.OSTProject"; ValueType: string; ValueData: "Subtitle Edit OST project"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\Elior.SubtitleEdit.OSTProject\DefaultIcon"; ValueType: string; ValueData: "{app}\file-icons\ost.ico,0"
Root: HKCU; Subkey: "Software\Classes\.ostproject"; ValueType: string; ValueData: "Elior.SubtitleEdit.OSTProject"; Flags: createvalueifdoesntexist; Check: CanRegisterOstProjectType
Root: HKCU; Subkey: "Software\Classes\AppUserModelId\Elior.SubtitleEdit.Hebrew"; ValueType: string; ValueName: "DisplayName"; ValueData: "SubKit"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\AppUserModelId\Elior.SubtitleEdit.Hebrew"; ValueType: string; ValueName: "RelaunchCommand"; ValueData: """{app}\SubtitleEdit.exe"""
Root: HKCU; Subkey: "Software\Classes\AppUserModelId\Elior.SubtitleEdit.Hebrew"; ValueType: string; ValueName: "RelaunchDisplayNameResource"; ValueData: "SubKit"

[Run]
Filename: "ms-settings:defaultapps?registeredAppUser=SubtitleEditElior"; Description: "פתח את הגדרות Windows להפעלת אייקונים נפרדים לכתוביות"; Flags: shellexec postinstall skipifsilent; Check: HasLegacySubtitleChoice
Filename: "{app}\SubtitleEdit.exe"; Description: "פתח את הגרסה שלנו"; Flags: nowait postinstall skipifsilent

[Code]
var
  SourcePage: TInputDirWizardPage;

function IsThisInstallShortcut(Path: String): Boolean;
var Shell, Link: Variant; Destination, Arguments: String;
begin
  Result := False;
  if not FileExists(Path) then Exit;
  try
    Shell := CreateOleObject('WScript.Shell');
    Link := Shell.CreateShortcut(Path);
    Destination := Link.TargetPath;
    Arguments := Link.Arguments;
    Result := (CompareText(Destination, ExpandConstant('{app}\SubtitleEdit.exe')) = 0) and
      (Trim(Arguments) = '');
  except
    Log('Could not inspect desktop shortcut: ' + Path);
  end;
end;

function ShouldCreateDesktopShortcut: Boolean;
begin
  Result := WizardIsTaskSelected('desktopicon') or
    (not FileExists(ExpandConstant('{userdesktop}\SubKit.lnk')) and
     IsThisInstallShortcut(ExpandConstant('{userdesktop}\Subtitle Edit - Elior.lnk')));
end;

procedure RemoveReplacedDesktopShortcut;
var OldPath: String;
begin
  OldPath := ExpandConstant('{userdesktop}\Subtitle Edit - Elior.lnk');
  if IsThisInstallShortcut(OldPath) and
     IsThisInstallShortcut(ExpandConstant('{userdesktop}\SubKit.lnk')) then
    if not DeleteFile(OldPath) then
      Log('Could not remove the replaced desktop shortcut: ' + OldPath);
end;

function SubtitleType(Index: Integer): String;
begin
  case Index of
    0: Result := '.srt';
    1: Result := '.ass';
    2: Result := '.ssa';
    3: Result := '.vtt';
    4: Result := '.dfxp';
    5: Result := '.sbv';
    6: Result := '.smi';
    7: Result := '.stl';
    8: Result := '.sub';
    9: Result := '.ttml';
  end;
end;

function SubtitleChoiceKey(Extension: String): String;
begin
  Result := 'Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\' + Extension + '\UserChoice';
end;

function HasLegacySubtitleChoice: Boolean;
var Index: Integer; Association: String;
begin
  Result := False;
  for Index := 0 to 9 do
    if RegQueryStringValue(HKCU, SubtitleChoiceKey(SubtitleType(Index)), 'ProgId', Association) and
       (CompareText(Association, 'Elior.SubtitleEdit.Subtitle') = 0) then
      Result := True;
end;

procedure MigrateSubtitleTypes;
var Index: Integer; Extension, Key, Association: String;
begin
  for Index := 0 to 9 do
  begin
    Extension := SubtitleType(Index);
    Key := 'Software\Classes\' + Extension;
    if not RegKeyExists(HKCU, SubtitleChoiceKey(Extension)) then
    begin
      if RegQueryStringValue(HKCU, Key, '', Association) then
      begin
        if CompareText(Association, 'Elior.SubtitleEdit.Subtitle') <> 0 then Continue;
      end
      else if RegValueExists(HKLM, Key, '') then Continue;

      RegWriteStringValue(HKCU, Key, '', 'Elior.SubtitleEdit.' + Uppercase(Copy(Extension, 2, Length(Extension) - 1)));
    end;
  end;
end;

function CanRegisterOstProjectType: Boolean;
begin
  Result := not RegValueExists(HKCU, 'Software\Classes\.ostproject', '') and
    not RegValueExists(HKLM, 'Software\Classes\.ostproject', '') and
    not RegKeyExists(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.ostproject\UserChoice');
end;
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var Association, Extension, Key: String; Index: Integer;
begin
  if CurUninstallStep = usUninstall then
    for Index := 0 to 9 do
    begin
      Extension := SubtitleType(Index);
      Key := 'Software\Classes\' + Extension;
      if RegQueryStringValue(HKCU, Key, '', Association) and
         (CompareText(Association, 'Elior.SubtitleEdit.' + Uppercase(Copy(Extension, 2, Length(Extension) - 1))) = 0) then
        RegDeleteValue(HKCU, Key, '');
    end;
  if (CurUninstallStep = usUninstall) and
     RegQueryStringValue(HKCU, 'Software\Classes\.ostproject', '', Association) and
     (Association = 'Elior.SubtitleEdit.OSTProject') then
    RegDeleteValue(HKCU, 'Software\Classes\.ostproject', '');
end;
procedure InitializeWizard;
begin
  SourcePage := CreateInputDirPage(wpSelectDir, 'שמירת ההגדרות הקיימות',
    'בחר את התיקייה שבה ההגדרות שלך נוחות לך',
    'בחר את תיקיית הגרסה הניידת הקודמת, או את תיקיית ההגדרות. המקור לא יימחק. אם כבר הותקנה הגרסה שלנו, ההגדרות שלה יישמרו. אין צורך לחלץ ZIP בעדכונים הבאים.', False, '');
  SourcePage.Add('התיקייה שמכילה Settings.json:');
  SourcePage.Values[0] := ExpandConstant('{param:SOURCESETTINGS|{userappdata}\Subtitle Edit}');
end;
function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if (CurPageID = SourcePage.ID) and (SourcePage.Values[0] <> '') and
     not FileExists(AddBackslash(SourcePage.Values[0]) + 'Settings.json') then
  begin
    MsgBox('לא נמצא Settings.json בתיקייה שבחרת. בחר תיקייה אחרת, או נקה את השדה כדי להתחיל עם הגדרות חדשות.', mbError, MB_OK);
    Result := False;
  end;
end;
procedure CopyUserFolder(Source, Target: String);
var FindRec: TFindRec;
begin
  if not DirExists(Source) then Exit;
  ForceDirectories(Target);
  if FindFirst(AddBackslash(Source) + '*', FindRec) then
  begin
    try
      repeat
        if (FindRec.Name <> '.') and (FindRec.Name <> '..') and ((FindRec.Attributes and $400) = 0) then
        begin
          if (FindRec.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0 then
            CopyUserFolder(AddBackslash(Source) + FindRec.Name, AddBackslash(Target) + FindRec.Name)
          else if not FileExists(AddBackslash(Target) + FindRec.Name) then
            if not FileCopy(AddBackslash(Source) + FindRec.Name, AddBackslash(Target) + FindRec.Name, True) then
              RaiseException('לא ניתן להעתיק נתוני משתמש. המקור נשמר.');
        end;
      until not FindNext(FindRec);
    finally FindClose(FindRec); end;
  end;
end;
procedure CurStepChanged(CurStep: TSetupStep);
var Source, Target, Settings: String;
begin
  if CurStep <> ssPostInstall then Exit;
  MigrateSubtitleTypes;
  Source := SourcePage.Values[0];
  Target := ExpandConstant('{userappdata}\Subtitle Edit Elior');
  ForceDirectories(Target);
  Settings := AddBackslash(Target) + 'Settings.json';
  if (Source <> '') and not FileExists(Settings) and FileExists(AddBackslash(Source) + 'Settings.json') then
  begin
    if not FileCopy(AddBackslash(Source) + 'Settings.json', Settings, True) then
      RaiseException('העתקת ההגדרות נכשלה. ההגדרות המקוריות נשמרו.');
    CopyUserFolder(AddBackslash(Source) + 'CustomProjects', AddBackslash(Target) + 'CustomProjects');
    CopyUserFolder(AddBackslash(Source) + 'Dictionaries', AddBackslash(Target) + 'Dictionaries');
    CopyUserFolder(AddBackslash(Source) + 'Themes', AddBackslash(Target) + 'Themes');
    CopyUserFolder(AddBackslash(Source) + 'Fonts', AddBackslash(Target) + 'Fonts');
    CopyUserFolder(AddBackslash(Source) + 'AutoBackup', AddBackslash(Target) + 'AutoBackup');
    CopyUserFolder(AddBackslash(Source) + 'SettingsBackups', AddBackslash(Target) + 'SettingsBackups');
  end;
  if not SaveStringToFile(ExpandConstant('{app}\custom-installed.json'), '{"channel":"Elior-sasi/subtitleedit-elior/main"}', False) then
    RaiseException('לא ניתן להשלים את סימון ההתקנה.');
  RemoveReplacedDesktopShortcut;
end;

