{ <Some adjustments specifically for programming an ESP8266>

  Copyright (C) <06.12.2026> <Bernd Hübner (wennerer)> <contact: German Lazarusforum>

  This source is free software; you can redistribute it and/or modify it under the terms of the GNU General Public
  License as published by the Free Software Foundation; either version 2 of the License, or (at your option) any later
  version.

  This code is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied
  warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License for more
  details.

  A copy of the GNU General Public License is available on the World Wide Web at
  <http://www.gnu.org/copyleft/gpl.html>. You can also obtain it by writing to the Free Software Foundation, Inc., 51
  Franklin Street - Fifth Floor, Boston, MA 02110-1335, USA.

}

unit esp8266main;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, IDEWindowIntf, MenuIntf, IDECommands, Forms, LCLType,
  Dialogs, Graphics, uartmonitor_frame, Process, IDEMsgIntf, IDEExternToolIntf,
  LazIDEIntf, StrESP8266, MacroIntf, ProjectIntf, SrcEditorIntf,
  FileUtil;

type
  TEraseFlashThread = class(TThread)
  private
    FPort: String;
    FPath: String;
    FLine: String;
    FExitCode: Integer;
    FError: String;
    procedure AddMessage;
    procedure FlushLine;
  protected
    procedure Execute; override;
  public
    constructor Create(const APath, APort: String);
  end;


type

  { TMyUartMonitorForm }

  TMyUartMonitorForm = class (TCustomForm)
  private
   //MainFrame : TMonitorFrame;
  public
   MainFrame : TMonitorFrame;
   constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
   destructor  Destroy; override;
  end;
procedure Register;


var UartMonitorForm    : TMyUartMonitorForm = nil;
    Cmd                : TIDEMenuCommand  = nil;
    CmdMessageComposer : TIDECommand;
    itmESP8266         : TIDEMenuSection;
    DefaultTerminal    : string;

implementation



{ TMyUartMonitorForm }
constructor TMyUartMonitorForm.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  Name := 'UartMonitorForm';
  Caption := 'UART Monitor';
  SetBounds(100,100,1000,400);
  Color := clDefault;

  MainFrame := TMonitorFrame.Create(self);
  MainFrame.Parent := self;
end;

destructor TMyUartMonitorForm.Destroy;
begin

  inherited Destroy;
end;

procedure CreateUartMonitorForm(Sender: TObject; aFormName: string; var AForm: TCustomForm; DoDisableAutoSizing: boolean);
begin
 if CompareText(aFormName,'UartMonitorForm')<>0 then exit;

 IDEWindowCreators.CreateForm(UartMonitorForm,TMyUartMonitorForm,DoDisableAutosizing,Application);

 AForm:=UartMonitorForm;
end;

//Öffnet den UART-Monitor
procedure OnCmdUartMonitorClick(Sender: TObject);
begin
 IDEWindowCreators.ShowForm(UartMonitorForm.Name,true);
end;

//xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx

function OpenSystemTerminal : string;
const
  // Liste der gängigsten Terminal-Befehle
  Terminals: array[0..5] of string = (
    'x-terminal-emulator',
    'gnome-terminal',
    'konsole',
    'xfce4-terminal',
    'mate-terminal',
    'xterm'
  );
var
  i: Integer;
begin
  Result := '';

  // Das erste verfügbare Terminal im System-PATH suchen
  for i := Low(Terminals) to High(Terminals) do
  begin
    Result := FindDefaultExecutablePath(Terminals[i]);
    if Result <> '' then
      Break;
  end;

  // Falls gar kein Terminal gefunden wurde
  if Result = '' then
  begin
    showmessage('No Terminal found!');
    Exit;
  end;
end;


//XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX


function ProjectHasUnsavedChanges: Boolean;
var
  P: TLazProject;
  PF: TLazProjectFile;
  Editor: TSourceEditorInterface;
  i: Integer;
  Ext: String;
begin
  Result := False;

  P := LazarusIDE.ActiveProject;
  if P = nil then
    Exit;

  // Noch nicht gespeicherte Projektvorlage
  if P.IsVirtual then
    Exit(True);

  // Projektdatei (.lpi)
  if P.Modified then
    Exit(True);

  // Projektdateien und geöffnete Units prüfen
  for i := 0 to P.FileCount - 1 do
  begin
    PF := P.Files[i];

    if PF = nil then
      Continue;

    Ext := LowerCase(ExtractFileExt(PF.Filename));

    if (Ext <> '.lpr') and (Ext <> '.pas') then
      Continue;

    // Editor-Änderungsstatus prüfen
    Editor := SourceEditorManagerIntf.SourceEditorIntfWithFilename(
      PF.Filename);

    if (Editor <> nil) and Editor.Modified then
      Exit(True);
  end;
end;


//XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
//Chip auslesen
procedure OnCmdReadClick(Sender: TObject);
var
  s    : ansistring;
  SL   : TStringList;
  i    : Integer;
  Path : String;

begin
 // Nachrichtenfenster aktivieren und nach vorne holen
 IDEWindowCreators.ShowForm(IDEMessagesWindow, True);

 Path := LazarusIDE.GetPrimaryConfigPath;
 i := Pos('config_lazarus',Path);
 Path := Copy(Path,0,i-1)+'ESP8266_RTOS_SDK/components/esptool_py/esptool/esptool.py';

 if RunCommand(Path,['-p',UartMonitorForm.MainFrame.ComboBox_Port.Text, 'flash_id'], s)
  then
   begin
    IDEMessagesWindow.Clear;
    SL := TStringList.Create;
    try
     SL.Text := S;
     for i := 0 to SL.Count - 1 do IDEMessagesWindow.AddCustomMessage(mluImportant,SL[i]);
    finally
     SL.Free;
    end;
   end
  else
   showmessage(wentwrong1 + UartMonitorForm.MainFrame.ComboBox_Port.Text);
end;

//XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
//Chip löschen

constructor TEraseFlashThread.Create(const APath, APort: String);
begin
  inherited Create(True);
  FreeOnTerminate := True;

  FPath := APath;
  FPort := APort;
end;


procedure TEraseFlashThread.AddMessage;
begin
  IDEMessagesWindow.AddCustomMessage(mluImportant, FLine);
end;


procedure TEraseFlashThread.FlushLine;
begin
  if FLine <> '' then
  begin
    Synchronize(@AddMessage);
    FLine := '';
  end;
end;


procedure TEraseFlashThread.Execute;
var
  P: TProcess;
  Buffer: array[0..1023] of Byte;
  Count, i: Integer;
  C: Char;
begin
  FExitCode := -1;
  FError := '';

  P := TProcess.Create(nil);
  try
    try
      P.Executable := FPath;
      P.Parameters.Add('-p');
      P.Parameters.Add(FPort);
      P.Parameters.Add('erase_flash');

      P.Options := [poUsePipes, poStderrToOutPut];
      P.Execute;

      while P.Running or (P.Output.NumBytesAvailable > 0) do
      begin
        if P.Output.NumBytesAvailable > 0 then
        begin
          Count := P.Output.Read(Buffer, SizeOf(Buffer));

          for i := 0 to Count - 1 do
          begin
            C := Char(Buffer[i]);

            if (C = #10) or (C = #13) then
              FlushLine
            else
              FLine := FLine + C;
          end;
        end
        else
          Sleep(20);
      end;

      FlushLine;
      FExitCode := P.ExitStatus;

    except
      on E: Exception do
        FError := E.Message;
    end;

  finally
    P.Free;
  end;

  if FError <> '' then
    FLine := 'FEHLER: ' + FError
  else if FExitCode = 0 then
    FLine := delsuccess
  else
    FLine := delError + IntToStr(FExitCode);

  Synchronize(@AddMessage);
end;


procedure OnCmdEraseClick(Sender: TObject);
var
  Path: String;
  Port: String;
  i: Integer;
begin
  Path := LazarusIDE.GetPrimaryConfigPath;

  i := Pos('config_lazarus', Path);

  if i = 0 then
  begin
    ShowMessage(notfound);
    Exit;
  end;

  Path := Copy(Path, 1, i - 1) +
    'ESP8266_RTOS_SDK/components/esptool_py/esptool/esptool.py';

  Port := UartMonitorForm.MainFrame.ComboBox_Port.Text;

  IDEMessagesWindow.Clear;
  // Nachrichtenfenster aktivieren und nach vorne holen
  IDEWindowCreators.ShowForm(IDEMessagesWindow, True);

  IDEMessagesWindow.AddCustomMessage(
    mluImportant, del);

  TEraseFlashThread.Create(Path, Port).Start;
end;

//XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
//SDKConfig mittel menuconfig erzeugen

function GetProjectPath: string;
begin
  Result := '$(ProjPath)';

  if not IDEMacros.SubstituteMacros(Result) then
    raise Exception.Create(ErrorFound);
end;

//Projektname ohne Pfad und Erweiterung holen
function GetProjectFile: string;
begin
  Result := '';

  if (LazarusIDE.ActiveProject <> nil) and
     (LazarusIDE.ActiveProject.MainFile <> nil) then
    Result := ChangeFileExt(
      ExtractFileName(LazarusIDE.ActiveProject.MainFile.Filename), '');
end;

//Startet Menuconfig
{procedure MenuConfig;
var
  P: TProcess;
  ProjectPath: String;
  IDFPath: String;
begin
  // Projektverzeichnis ermitteln
  ProjectPath := GetProjectPath;

  // ESP-IDF-Verzeichnis aus Umgebungsvariable
  IDFPath := GetEnvironmentVariable('IDF_PATH');

  // Prüfen
  if not DirectoryExists(ProjectPath + 'espconfig') then
  begin
    ShowMessage(espcon );
    Exit;
  end;

  if not DirectoryExists(IDFPath) then
  begin
    ShowMessage(idf);
    Exit;
  end;

  DefaultTerminal := OpenSystemTerminal;
  if DefaultTerminal = '' then exit;

  P := TProcess.Create(nil);
try
  P.Executable := DefaultTerminal;

  P.CurrentDirectory :=
    IncludeTrailingPathDelimiter(ProjectPath) + 'espconfig';

  P.Parameters.Add('-e');
  P.Parameters.Add('bash');
  P.Parameters.Add('-c');

  P.Parameters.Add(
  'LAZ_DIR="${IDF_PATH%/ESP8266_RTOS_SDK}"; ' +

  'CROSS_GCC=$(find "$LAZ_DIR/cross" ' +
  '-name "xtensa-lx106-elf-gcc" -type f -print -quit); ' +

  'if [ -z "$CROSS_GCC" ]; then ' +
  'echo "FEHLER: Xtensa-Compiler nicht gefunden!"; ' +
  'read -r -p "Enter zum Schliessen..."; exit 1; fi; ' +

  'CROSS_BIN="$(dirname "$CROSS_GCC")"; ' +
  'export PATH="$CROSS_BIN:$PATH"; ' +

  'echo "Xtensa-Compiler: $(command -v xtensa-lx106-elf-gcc)"; ' +
  'echo "Python: $(command -v python)"; ' +

  'python "$IDF_PATH/tools/idf.py" menuconfig; ' +

  'RC=$?; echo; ' +
  'echo "Beendet mit Exit-Code: $RC"; '
);
  P.Options := [poWaitOnExit];
  P.Execute;
finally
  P.Free;
end;
end; }

// Startet Menuconfig
procedure MenuConfig;
var
  P: TProcess;
  ProjectPath: String;
  IDFPath: String;
  TerminalName: String;
  RC: Integer;
  BuildScript: String;
begin
  // Projektverzeichnis ermitteln
  ProjectPath := GetProjectPath;

  // ESP-IDF-Verzeichnis aus Umgebungsvariable
  IDFPath := GetEnvironmentVariable('IDF_PATH');

  // Prüfen
  if not DirectoryExists(
    IncludeTrailingPathDelimiter(ProjectPath) + 'espconfig') then
  begin
    ShowMessage(espcon);
    Exit;
  end;

  if not DirectoryExists(IDFPath) then
  begin
    ShowMessage(idf);
    Exit;
  end;

  // Terminal ermitteln
  DefaultTerminal := OpenSystemTerminal;
  if DefaultTerminal = '' then Exit;

  TerminalName := LowerCase(ExtractFileName(DefaultTerminal));

  // Bash-Skript
  BuildScript :=
    'LAZ_DIR="${IDF_PATH%/ESP8266_RTOS_SDK}"; ' +

    'CROSS_GCC=$(find "$LAZ_DIR/cross" ' +
    '-name "xtensa-lx106-elf-gcc" -type f -print -quit); ' +

    'if [ -z "$CROSS_GCC" ]; then ' +
    'echo "FEHLER: Xtensa-Compiler nicht gefunden!"; ' +
    'exit 1; fi; ' +

    'CROSS_BIN="$(dirname "$CROSS_GCC")"; ' +
    'export PATH="$CROSS_BIN:$PATH"; ' +

    'echo "Xtensa-Compiler: $(command -v xtensa-lx106-elf-gcc)"; ' +
    'echo "Python: $(command -v python)"; ' +

    'python "$IDF_PATH/tools/idf.py" menuconfig; ' +

    'RC=$?; echo; ' +
    'echo "Beendet mit Exit-Code: $RC"; ' +
    'exit "$RC"; ';

  P := TProcess.Create(nil);
  try
    P.Executable := DefaultTerminal;

    P.CurrentDirectory :=
      IncludeTrailingPathDelimiter(ProjectPath) + 'espconfig';

    // Terminalabhängige Parameter
    if Pos('gnome-terminal', TerminalName) > 0 then
    begin
      P.Parameters.Add('--wait');
      P.Parameters.Add('--');
    end
    else if Pos('konsole', TerminalName) > 0 then
    begin
      P.Parameters.Add('--separate');
      P.Parameters.Add('-e');
    end
    else
    begin
      P.Parameters.Add('-e');
    end;

    P.Parameters.Add('bash');
    P.Parameters.Add('-c');
    P.Parameters.Add(BuildScript);

    P.Options := [poWaitOnExit];
    P.Execute;

    RC := P.ExitStatus;

  finally
    P.Free;
  end;

  // Exit-Code auswerten
  if RC <> 0 then
    IDEMessagesWindow.AddCustomMessage(
      mluError, buildfaild + IntToStr(RC));

end;

procedure ConvertSDKConfig(const InFileName, OutFileName: string);
var
  InFile, OutFile: TextFile;
  Line, Name, Value: string;
  P: Integer;
begin
  if not FileExists(InFileName) then
    raise Exception.Create(sdkconf3  + InFileName);

  AssignFile(InFile, InFileName);
  Reset(InFile);

  AssignFile(OutFile, OutFileName);
  Rewrite(OutFile);

  try
    Writeln(OutFile, '{ Auto-generated from sdkconfig }');
    Writeln(OutFile);
    Writeln(OutFile, '{$MACRO ON}');
    Writeln(OutFile);
    Writeln(OutFile, '{ ===== DEFINES ===== }');

    while not EOF(InFile) do
    begin
      ReadLn(InFile, Line);
      Line := Trim(Line);

      if Line = '' then
        Continue;

      if Line[1] = '#' then
      begin
        Writeln(OutFile, '// ', Copy(Line, 2, MaxInt));
        Continue;
      end;

      P := Pos('=', Line);
      if P = 0 then
        Continue;

      Name  := Trim(Copy(Line, 1, P - 1));
      Value := Trim(Copy(Line, P + 1, MaxInt));

      if Value = 'y' then
        Writeln(OutFile, '{$DEFINE ', Name, ':=1}')
      else if Value = 'n' then
        Writeln(OutFile, '{$DEFINE ', Name, ':=0}')
      else if Value = '' then
        Writeln(OutFile, '// {$DEFINE ', Name, ':=0}')
      else if Pos('0x', LowerCase(Value)) = 1 then
      begin
        Delete(Value, 1, 2);
        Writeln(OutFile, '{$DEFINE ', Name, ':=$', UpperCase(Value), '}');
      end
      else if (Length(Value) >= 2) and
              (Value[1] = '"') and
              (Value[Length(Value)] = '"') then
        Writeln(OutFile, '{$DEFINE ', Name, ':=', Value, '}')
      else
        Writeln(OutFile, '{$DEFINE ', Name, ':=', Value, '}');
    end;

  finally
    CloseFile(InFile);
    CloseFile(OutFile);
  end;
end;

procedure ReloadProjectLPR;
var
  ProjectFile: string;
begin
  if (LazarusIDE.ActiveProject = nil) or
     (LazarusIDE.ActiveProject.MainFile = nil) then
  begin
    ShowMessage(nopro);
    Exit;
  end;

  ProjectFile := ExpandFileName(
    LazarusIDE.ActiveProject.MainFile.Filename
  );

 LazarusIDE.DoRevertEditorFile(ProjectFile);
end;

//SDKConfig im Projektverzeichniss finden
procedure InsertSDKConfigInclude;
var
  ProjectFile: string;
  SL: TStringList;
  i: Integer;
  S: string;
begin
  if (LazarusIDE.ActiveProject = nil) or
     (LazarusIDE.ActiveProject.MainFile = nil) then
    Exit;

  ProjectFile := LazarusIDE.ActiveProject.MainFile.Filename;

  if not FileExists(ProjectFile) then
    Exit;

  SL := TStringList.Create;
  try
    SL.LoadFromFile(ProjectFile);

    // Alle bisherigen sdkconfig-Include-Zeilen entfernen
    for i := SL.Count - 1 downto 0 do
    begin
      S := LowerCase(Trim(SL[i]));

      if (Pos('sdkconfig.inc', S) > 0) and (Pos('{$', S) > 0) then
      SL.Delete(i);
    end;

    // Neue Include-Anweisung direkt nach der program-Zeile einfügen
    SL.Insert(1, '{$I ./sdkconfig.inc}');

    SL.SaveToFile(ProjectFile);
    ReloadProjectLPR;

  finally
    SL.Free;
  end;
end;


//SDKConfig mittels menuconfig erzeugen
procedure OnCmdSDKClick(Sender: TObject);
var ProjectPath : string;
    aFile       : TStringList;
begin
 // Nachrichtenfenster aktivieren und nach vorne holen
 IDEMessagesWindow.Clear;
 IDEWindowCreators.ShowForm(IDEMessagesWindow, True);

 if ProjectHasUnsavedChanges then
  begin
   ShowMessage(nosave);
   exit;
  end;

 ProjectPath:=GetProjectPath;
 if not ForceDirectories(ProjectPath+'espconfig'+PathDelim+'main') then
  ShowMessage(menuconf);

 aFile := TStringList.Create;
  try
    aFile.Add('#');
    aFile.Add('# "main" pseudo-component makefile.');
    aFile.Add('#');
    aFile.SaveToFile(ProjectPath+'espconfig'+PathDelim+'main'+PathDelim+'component.mk');
  finally
    aFile.Free;
  end;

 aFile := TStringList.Create;
  try
    aFile.Add('cmake_minimum_required(VERSION 3.5)');
    aFile.Add('include($ENV{IDF_PATH}/tools/cmake/project.cmake)');
    aFile.Add('project('+GetProjectFile+')');
    aFile.SaveToFile(ProjectPath+'espconfig'+PathDelim+'CMakeLists.txt');
  finally
    aFile.Free;
  end;

 aFile := TStringList.Create;
  try
    aFile.Add('PROJECT_NAME := '+GetProjectFile);
    aFile.Add('include $(IDF_PATH)/make/project.mk');
    aFile.SaveToFile(ProjectPath+'espconfig'+PathDelim+'Makefile');
  finally
    aFile.Free;
  end;

 // MenuConfig starten
 MenuConfig;

 ConvertSDKConfig(IncludeTrailingPathDelimiter(ProjectPath) +
 'espconfig' + DirectorySeparator + 'sdkconfig',IncludeTrailingPathDelimiter(ProjectPath) +
 'sdkconfig.inc');

 InsertSDKConfigInclude;


 if fileexists(ProjectPath+'sdkconfig.inc') then
  IDEMessagesWindow.AddCustomMessage(mluImportant,sdkconf1)
 else
  IDEMessagesWindow.AddCustomMessage(mluImportant,sdkconf2);
end;

//xxxxxxxxxxxxxxxxxxxxxxxXXXXxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
// Libraries kopieren
procedure ScanAndCopy(const SourceDir, TargetDir: string);
var
  SR: TSearchRec;
  SrcFile, DstFile: string;
begin
  if FindFirst(IncludeTrailingPathDelimiter(SourceDir) + '*',
    faAnyFile, SR) = 0 then
  begin
    repeat
      if (SR.Name = '.') or (SR.Name = '..') then
        Continue;

      SrcFile := IncludeTrailingPathDelimiter(SourceDir) + SR.Name;

      if (SR.Attr and faDirectory) <> 0 then
      begin
        ScanAndCopy(SrcFile, TargetDir);
      end
      else
      begin
        if LowerCase(ExtractFileExt(SR.Name)) = '.a' then
        begin
          DstFile := IncludeTrailingPathDelimiter(TargetDir) + SR.Name;

          if not CopyFile(SrcFile, DstFile, [cffOverwriteFile]) then
            raise Exception.Create('Fehler beim Kopieren: ' + SrcFile);
        end;
      end;

    until FindNext(SR) <> 0;

    FindClose(SR);
  end;
end;


// Libraries, Bootloader erzeugen
procedure OnCmdBuildClick(Sender: TObject);
var
  P              : TProcess;
  ProjectPath    : String;
  IDFPath        : String;
  TerminalName   : String;
  BuildScript    : String;
  ExitCode       : Integer;
  TargetDir      : string;
begin
  // Nachrichtenfenster aktivieren und nach vorne holen
  IDEMessagesWindow.Clear;
  IDEWindowCreators.ShowForm(IDEMessagesWindow, True);

  // Projektverzeichnis ermitteln
  ProjectPath := GetProjectPath;

  // ESP-IDF-Verzeichnis aus Umgebungsvariable
  IDFPath := GetEnvironmentVariable('IDF_PATH');

  // Prüfen ob espconfig erzeugt wurde
  if not DirectoryExists(IncludeTrailingPathDelimiter(ProjectPath) + 'espconfig') then
  begin
    ShowMessage(buildexit);
    Exit;
  end;

  if not DirectoryExists(IDFPath) then
  begin
    ShowMessage(idf);
    Exit;
  end;

  // Terminal ermitteln
  TerminalName := LowerCase(ExtractFileName(DefaultTerminal));

  // Bash-Skript
  BuildScript :=
    'LAZ_DIR="${IDF_PATH%/ESP8266_RTOS_SDK}"; ' +

    'CROSS_GCC=$(find "$LAZ_DIR/cross" ' +
    '-name "xtensa-lx106-elf-gcc" -type f -print -quit); ' +

    'if [ -z "$CROSS_GCC" ]; then ' +
    'echo "FEHLER: Xtensa-Compiler nicht gefunden!"; ' +
    'exit 1; fi; ' +

    'CROSS_BIN="$(dirname "$CROSS_GCC")"; ' +
    'export PATH="$CROSS_BIN:$PATH"; ' +

    'echo "Xtensa-Compiler: $(command -v xtensa-lx106-elf-gcc)"; ' +
    'echo "Python: $(command -v python)"; ' +

    'python "$IDF_PATH/tools/idf.py" build; ' +

    'RC=$?; echo; ' +


     'echo; ' +
     'echo "Beendet mit Exit-Code: $RC"; ' +
  //   'read -r -p "Enter zum Schliessen..."; ' +
     'exit "$RC"';

  P := TProcess.Create(nil);
  try
    P.Executable := DefaultTerminal;

    P.CurrentDirectory :=
      IncludeTrailingPathDelimiter(ProjectPath) + 'espconfig';

    // Unterschiedliche Terminals
    if (Pos('gnome-terminal', TerminalName) > 0) then
     begin
      P.Parameters.Add('--wait');
      P.Parameters.Add('--');
     end
    else if (Pos('konsole', TerminalName) > 0) then
     begin
      P.Parameters.Add('--separate');
      P.Parameters.Add('-e');
     end
    else
     begin
      P.Parameters.Add('-e');
     end;

   P.Parameters.Add('bash');
   P.Parameters.Add('-c');
   P.Parameters.Add(BuildScript);

   P.Options := [poWaitOnExit];
   P.Execute;

   // Exit-Code sichern, solange P noch existiert
   ExitCode := P.ExitStatus;

  finally
    P.Free;
  end;

  // Ergebnis im Lazarus-Nachrichtenfenster anzeigen
  if ExitCode = 0 then
    IDEMessagesWindow.AddCustomMessage(mluImportant, buildsuc)
  else
   begin
    IDEMessagesWindow.AddCustomMessage(
      mluError, buildfaild + IntToStr(ExitCode));
    exit;
   end;

  //Alle Libraries nach /Libraries kopieren
  TargetDir := IncludeTrailingPathDelimiter(ProjectPath) + 'libraries';

if not ForceDirectories(TargetDir) then
begin
  ShowMessage('Libraries-Verzeichnis konnte nicht erstellt werden!');
  Exit;
end;

try
  ScanAndCopy(
    IncludeTrailingPathDelimiter(ProjectPath) + 'espconfig',
    TargetDir
  );
except
  on E: Exception do
  begin
    ShowMessage(E.Message);
    Exit;
  end;
end;
end;



//XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
procedure Register;
var Key         : TIDEShortCut;
    Cat         : TIDECommandCategory;
    CmdMyTool   : TIDECommand;

begin
  {$R image.res}
  //Create a new Mainmenuitem ESP8266
  itmESP8266 := RegisterIDESubMenu(mnuMain,mnuESP8266,mnuESP8266);

  UartMonitorForm := TMyUartMonitorForm.CreateNew(Application,0);

  IDEWindowCreators.Add('UartMonitorForm',@CreateUartMonitorForm,nil,'100','100','1100','500');

  //Chip lesen
  RegisterIDEMenuCommand(itmESP8266,mnuReadChip,mnuReadChip, nil,@OnCmdReadClick, nil,'ID_16');
  //Chip löschen
  RegisterIDEMenuCommand(itmESP8266,mnuEraseChip,mnuEraseChip, nil,@OnCmdEraseClick, nil,'Erase_16');

  //SDK Config erzeugen
  RegisterIDEMenuCommand(itmESP8266,mnuSDKConf,mnuSDKConf, nil,@OnCmdSDKClick, nil,'SDK_16');

  //Libraries erzeugen
  RegisterIDEMenuCommand(itmESP8266,mnuBuild,mnuBuild, nil,@OnCmdBuildClick, nil,'build_16');

  //UartMonitor-Erzeugt den Menüeintrag mit Shortcut:
  Key := IDEShortCut(VK_M,[ssShift,ssAlt],VK_UNKNOWN,[]);
  Cat := IDECommandList.FindIDECommand(ecFind).Category;
  CmdMyTool := RegisterIDECommand(Cat,mnuShowUartMonitor,mnuShowUartMonitor, Key, nil,@OnCmdUartMonitorClick);
  Cmd := RegisterIDEMenuCommand(itmESP8266,mnuShowUartMonitor,mnuShowUartMonitor, nil, nil, CmdMyTool,'Window_16');

  //Ohne Shortcut
  //RegisterIDEMenuCommand(itmCustomTools, mnuShowUartMonitor,mnuShowUartMonitor,nil,@OnCmdClick,nil);

end;




end.


