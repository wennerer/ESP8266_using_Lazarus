{ <Some adjustments specifically for programming an ESP8266>

  Copyright (C) <18.12.2026> <Bernd Hübner (wennerer)> <contact: German Lazarusforum>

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

    VisitedUnits: TStringList;
    ObjectFiles: TStringList;
    StaticLibraries: TStringList;
    MainProgramUnits: TStringList;

implementation


function OpenSystemTerminal: string;
const
  Terminals: array[0..5] of string = (
    'xfce4-terminal',
    'gnome-terminal',
    'konsole',
    'mate-terminal',
    'x-terminal-emulator',
    'xterm'
  );
var
  i: Integer;
begin
  Result := '';

  // Direkt installierte Terminal-Emulatoren bevorzugen
  for i := Low(Terminals) to High(Terminals) do
  begin
    Result := FindDefaultExecutablePath(Terminals[i]);
    if Result <> '' then
      Exit;
  end;

  ShowMessage(noterm);
end;


//XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX

{ TMyUartMonitorForm }
constructor TMyUartMonitorForm.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  Name := 'UartMonitorForm';
  Caption := 'UART Monitor';
  SetBounds(100,100,1000,400);
  Color := clDefault;

  // Terminal ermitteln
  DefaultTerminal := OpenSystemTerminal;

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

// Startet Menuconfig
procedure MenuConfig;
var
  P            : TProcess;
  ProjectPath  : String;
  IDFPath      : String;
  TerminalName : String;
  RC           : Integer;
  BuildScript  : String;
  ScriptFile   : String;
  SL           : TStringList;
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
  //DefaultTerminal := OpenSystemTerminal;
  if DefaultTerminal = '' then
   begin
    showmessage(noterm);
    Exit;
   end;


  TerminalName := LowerCase(ExtractFileName(DefaultTerminal));

  // Bash-Skript
  BuildScript :=
    'LAZ_DIR="${IDF_PATH%/ESP8266_RTOS_SDK}"; ' +

    'CROSS_GCC=$(find "$LAZ_DIR/cross" ' +
    '-name "xtensa-lx106-elf-gcc" -type f -print -quit); ' +

    'if [ -z "$CROSS_GCC" ]; then ' +
    'echo "ERROR: Xtensa compiler not found!"; ' +
    'exit 1; fi; ' +

    'CROSS_BIN="$(dirname "$CROSS_GCC")"; ' +
    'export PATH="$CROSS_BIN:$PATH"; ' +

    'echo "Xtensa-Compiler: $(command -v xtensa-lx106-elf-gcc)"; ' +
    'echo "Python: $(command -v python)"; ' +

    'python "$IDF_PATH/tools/idf.py" menuconfig; ' +

    'RC=$?; echo; ' +
    'echo "Terminated with exit code: $RC"; ' +
    'exit "$RC"; ';

  P := TProcess.Create(nil);
  try
    P.Executable := DefaultTerminal;

    P.CurrentDirectory :=
      IncludeTrailingPathDelimiter(ProjectPath) + 'espconfig';

   // Terminalabhängige Parameter
    if (Pos('xfce4-terminal', TerminalName) > 0) or
       (Pos('x-terminal-emulator', TerminalName) > 0) then
    begin
      ScriptFile := IncludeTrailingPathDelimiter(ProjectPath) +
        'espconfig/.menuconfig.sh';

      SL := TStringList.Create;
      try
        SL.Text := BuildScript;
        SL.SaveToFile(ScriptFile);
      finally
        SL.Free;
      end;

      P.Parameters.Add('--disable-server');
      P.Parameters.Add('--command=bash .menuconfig.sh');

    end
    else if Pos('gnome-terminal', TerminalName) > 0 then
    begin
      P.Parameters.Add('--wait');
      P.Parameters.Add('--');
      P.Parameters.Add('bash');
      P.Parameters.Add('-c');
      P.Parameters.Add(BuildScript);
    end
    else if Pos('konsole', TerminalName) > 0 then
    begin
      P.Parameters.Add('--separate');
      P.Parameters.Add('-e');
      P.Parameters.Add('bash');
      P.Parameters.Add('-c');
      P.Parameters.Add(BuildScript);
    end
    else
    begin
      ShowMessage(unterm + TerminalName);
      Exit;
    end;

    // Terminal starten und auf Beendigung warten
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


ProjectPath := GetProjectPath;

if not ForceDirectories(ProjectPath + 'espconfig' + PathDelim + 'main') then
begin
  ShowMessage(menuconf);
  Exit;
end;

// main/component.mk
aFile := TStringList.Create;
try
  aFile.Add('#');
  aFile.Add('# "main" pseudo-component makefile.');
  aFile.Add('#');
  aFile.SaveToFile(ProjectPath + 'espconfig' + PathDelim +
                   'main' + PathDelim + 'component.mk');
finally
  aFile.Free;
end;

// CMakeLists.txt im Projektverzeichnis
aFile := TStringList.Create;
try
  aFile.Add('cmake_minimum_required(VERSION 3.5)');
  aFile.Add('include($ENV{IDF_PATH}/tools/cmake/project.cmake)');
  aFile.Add('project(' + GetProjectFile + ')');
  aFile.SaveToFile(ProjectPath + 'espconfig' + PathDelim +
                   'CMakeLists.txt');
finally
  aFile.Free;
end;

// Makefile
aFile := TStringList.Create;
try
  aFile.Add('PROJECT_NAME := ' + GetProjectFile);
  aFile.Add('include $(IDF_PATH)/make/project.mk');
  aFile.SaveToFile(ProjectPath + 'espconfig' + PathDelim +
                   'Makefile');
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

//Projekt kompilieren, mit Option -Cn
function CompileLazarusProject(const ProjectPath: String): Boolean;
var
  P: TProcess;
  LAZDir: String;
  LazBuildPath: String;
  ProjectFile: String;
  SR: TSearchRec;
begin
  Result := False;

  LAZDir := GetEnvironmentVariable('LAZ_DIR');

  LazBuildPath := IncludeTrailingPathDelimiter(LAZDir) +
    'lazarus' + PathDelim + 'lazbuild';

  if not FileExists(LazBuildPath) then
  begin
    ShowMessage(lazbuild + LazBuildPath);
    Exit;
  end;

  // Lazarus-Projektdatei suchen
  if FindFirst(ProjectPath + '*.lpi', faAnyFile, SR) = 0 then
  try
    ProjectFile := ProjectPath + SR.Name;
  finally
    FindClose(SR);
  end
  else
  begin
    ShowMessage(nolazpro);
    Exit;
  end;

  P := TProcess.Create(nil);
  try
    P.Executable := LazBuildPath;

    P.Parameters.Add('--pcp=' + LAZDir +
      '/config_lazarus');

    P.Parameters.Add('--build-all');
    P.Parameters.Add('--opt=-Cn');
    P.Parameters.Add(ProjectFile);

    P.CurrentDirectory := ProjectPath;
    P.Options := [poWaitOnExit];

    P.Execute;

    Result := P.ExitStatus = 0;

  finally
    P.Free;
  end;
end;

function FindPPU(const UnitName: string): string;
var
  FileName: string;
  RTLPath: string;

begin

  FileName := GetProjectPath + 'lib/xtensa-freertos/' +
              LowerCase(UnitName) + '.ppu';

  if FileExists(FileName) then
    Exit(FileName);

  RTLPath :=
  GetEnvironmentVariable('LAZ_DIR') +
  '/fpc/lib/fpc/3.3.1/units/xtensa-freertos/rtl';

  FileName := RTLPath + PathDelim +
              LowerCase(UnitName) + '.ppu';

  if FileExists(FileName) then
    Exit(FileName);

  Result := '';
end;


procedure ScanPPU(const UnitName: string);
var
  P            : TProcess;
  Output       : TStringList;
  PPUFile      : string;
  Line         : string;
  DepUnit      : string;
  ObjFile      : string;
  LibName      : string;
  P1, P2       : SizeInt;
  i            : Integer;
  PPUDUMPPath  : string;
  Mem          : TMemoryStream;
  Buffer       : array[0..4095] of Byte;
  N            : Integer;
begin
  if VisitedUnits.IndexOf(LowerCase(UnitName)) >= 0 then
    Exit;

  VisitedUnits.Add(LowerCase(UnitName));

  PPUFile := FindPPU(UnitName);

  if PPUFile = '' then
    raise Exception.Create(noppu + UnitName);

  PPUDUMPPath :=
    GetEnvironmentVariable('LAZ_DIR') + '/fpc/bin/ppudump';

  P := TProcess.Create(nil);
  Output := TStringList.Create;
  try
    P.Executable := PPUDUMPPath;
    P.Parameters.Add(PPUFile);
    P.Options := [poUsePipes];
    P.Execute;

    Mem := TMemoryStream.Create;
    try
      while P.Running or (P.Output.NumBytesAvailable > 0) do
      begin
        N := P.Output.NumBytesAvailable;

        if N > SizeOf(Buffer) then
          N := SizeOf(Buffer);

        if N > 0 then
        begin
          N := P.Output.Read(Buffer, N);
          if N > 0 then
            Mem.WriteBuffer(Buffer, N);
        end
        else
          Sleep(1);
      end;

      if P.ExitStatus <> 0 then
        raise Exception.Create(dumperr + PPUFile);

      Mem.Position := 0;
      Output.LoadFromStream(Mem);
    finally
      Mem.Free;
    end;

    for i := 0 to Output.Count - 1 do
    begin
      Line := Trim(Output[i]);

      if Pos('Uses unit:', Line) = 1 then
      begin
        P1 := Pos(':', Line) + 1;
        P2 := Pos('(', Line);

        if P2 > P1 then
        begin
          DepUnit := Trim(Copy(Line, P1, P2 - P1));
          ScanPPU(DepUnit);
        end;
      end
      else if Pos('Link unit object file:', Line) = 1 then
      begin
        ObjFile := Trim(Copy(Line,
          Length('Link unit object file:') + 1, MaxInt));

        P1 := Pos('(', ObjFile);
        if P1 > 0 then
          ObjFile := Trim(Copy(ObjFile, 1, P1 - 1));

        if (LowerCase(ObjFile) <> 'esp8266rtos_30400.o') and
         (ObjectFiles.IndexOf(ObjFile) < 0) then
           ObjectFiles.Add(ObjFile);
      end
      else if Pos('Link other static lib:', Line) = 1 then
      begin
        LibName := Trim(Copy(Line,
          Length('Link other static lib:') + 1, MaxInt));

        P1 := Pos('(', LibName);
        if P1 > 0 then
          LibName := Trim(Copy(LibName, 1, P1 - 1));

        if StaticLibraries.IndexOf(LibName) < 0 then
          StaticLibraries.Add(LibName);
      end;
    end;

  finally
    Output.Free;
    P.Free;
  end;
end;

procedure GenerateCMakeLists;
var
  SL: TStringList;
  i: Integer;
  ObjFile: string;
begin
  SL := TStringList.Create;
  try
    SL.Add('set(PASCAL_OBJ_DIR "${CMAKE_CURRENT_LIST_DIR}/../../lib/xtensa-freertos")');
    SL.Add('set(FPC_RTL_DIR "$ENV{LAZ_DIR}/fpc/lib/fpc/3.3.1/units/xtensa-freertos/rtl")');
    SL.Add('');
    SL.Add('idf_component_register(');
    SL.Add('    SRCS');

    // Hauptprogramm
    SL.Add('        "${PASCAL_OBJ_DIR}/'+GetProjectFile+'.o"');

    // Automatisch ermittelte Objektdateien
    for i := 0 to ObjectFiles.Count - 1 do
    begin
      ObjFile := ObjectFiles[i];

      if FileExists(GetProjectPath + 'lib/xtensa-freertos/' + ObjFile) then
        SL.Add('        "${PASCAL_OBJ_DIR}/' + ObjFile + '"')
      else
        SL.Add('        "${FPC_RTL_DIR}/' + ObjFile + '"');
    end;

    SL.Add('    INCLUDE_DIRS "."');
    SL.Add('    REQUIRES esp8266 pthread');
    SL.Add(')');
    SL.Add('');

    SL.SaveToFile(GetProjectPath +
      'espconfig/main/CMakeLists.txt');

  finally
    SL.Free;
  end;
end;

procedure StartScan;
var
  i: Integer;
begin
  VisitedUnits := TStringList.Create;
  ObjectFiles := TStringList.Create;
  StaticLibraries := TStringList.Create;
  try
    VisitedUnits.CaseSensitive := False;
    ObjectFiles.CaseSensitive := False;
    StaticLibraries.CaseSensitive := False;

    // Direkte Units des Hauptprogramms dynamisch ermitteln
    for i := 0 to MainProgramUnits.Count - 1 do
      ScanPPU(MainProgramUnits[i]);

    // Target-Unit separat behandeln
    ScanPPU('esp8266rtos_30400');

   // CMake-Datei erzeugen, solange die Listen noch existieren
    GenerateCMakeLists;
  finally
    StaticLibraries.Free;
    ObjectFiles.Free;
    VisitedUnits.Free;
  end;
end;




procedure ScanMainUses(const SourceFile: string);
var
  SL: TStringList;
  Source, Token: string;
  i: Integer;
  InUses: Boolean;
  InString: Boolean;
  InBraceComment: Boolean;
  InParenComment: Boolean;
  InLineComment: Boolean;
  C: Char;
begin
  MainProgramUnits.Clear;

  SL := TStringList.Create;
  try
    SL.LoadFromFile(SourceFile);
    Source := SL.Text;
  finally
    SL.Free;
  end;

  Token := '';
  InUses := False;
  InString := False;
  InBraceComment := False;
  InParenComment := False;
  InLineComment := False;

  i := 1;
  while i <= Length(Source) do
  begin
    C := Source[i];

    // Kommentare
    if InBraceComment then
    begin
      if C = '}' then
        InBraceComment := False;
      Inc(i);
      Continue;
    end;

    if InParenComment then
    begin
      if (C = '*') and (i < Length(Source)) and
         (Source[i + 1] = ')') then
      begin
        InParenComment := False;
        Inc(i, 2);
      end
      else
        Inc(i);
      Continue;
    end;

    if InLineComment then
    begin
      if C in [#10, #13] then
        InLineComment := False;
      Inc(i);
      Continue;
    end;

    if InString then
    begin
      if C = '''' then
      begin
        InString := False;
        Inc(i);
      end
      else
        Inc(i);
      Continue;
    end;

    if C = '{' then
    begin
      InBraceComment := True;
      Inc(i);
      Continue;
    end;

    if (C = '(') and (i < Length(Source)) and
       (Source[i + 1] = '*') then
    begin
      InParenComment := True;
      Inc(i, 2);
      Continue;
    end;

    if (C = '/') and (i < Length(Source)) and
       (Source[i + 1] = '/') then
    begin
      InLineComment := True;
      Inc(i, 2);
      Continue;
    end;

    if C = '''' then
    begin
      InString := True;
      Inc(i);
      Continue;
    end;

    if C in ['A'..'Z', 'a'..'z', '0'..'9', '_'] then
      Token := Token + C
    else
    begin
      if SameText(Token, 'uses') then
        InUses := True
      else if InUses and SameText(Token, 'begin') then
        InUses := False
      else if InUses and (Token <> '') then
        MainProgramUnits.Add(LowerCase(Token));

      Token := '';

      if InUses and (C = ';') then
        InUses := False;
    end;

    Inc(i);
  end;

  if Token <> '' then
    if InUses then
      MainProgramUnits.Add(LowerCase(Token));
end;



// Build erzeugen
procedure OnCmdBuildClick(Sender: TObject);
var
  P              : TProcess;
  ProjectPath    : String;
  IDFPath        : String;
  //TerminalName   : String;
  BuildScript    : String;
  ExitCode       : Integer;
  //TargetDir      : string;
  Buffer         : array[0..4095] of Byte;
  BytesRead      : LongInt;
  i              : Integer;
  LineBuffer     : String;
  MsgLine        : TMessageLine;
begin
 MainProgramUnits := TStringList.Create;
try
  ScanMainUses(GetProjectPath + GetProjectFile+'.lpr');

  StartScan;
  //GenerateCMakeLists;
finally
  MainProgramUnits.Free;
end;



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

 // Pascal-Projekt mit FPC kompilieren
 if not CompileLazarusProject(ProjectPath) then
  begin
   IDEMessagesWindow.AddCustomMessage(
    mluError, comperr);
   Exit;
  end;

 // Skript
    BuildScript :=
    'LAZ_DIR="${IDF_PATH%/ESP8266_RTOS_SDK}"; ' +

    'CROSS_GCC=$(find "$LAZ_DIR/cross" ' +
    '-name "xtensa-lx106-elf-gcc" -type f -print -quit); ' +

    'if [ -z "$CROSS_GCC" ]; then ' +
    'echo "ERROR: Xtensa compiler not found!"; ' +
    'exit 1; fi; ' +

    'CROSS_BIN="$(dirname "$CROSS_GCC")"; ' +
    'export PATH="$CROSS_BIN:$PATH"; ' +

    'echo "Xtensa-Compiler: $(command -v xtensa-lx106-elf-gcc)"; ' +
    'echo "Python: $(command -v python)"; ' +

    'python "$IDF_PATH/tools/idf.py" build 2>&1; ' +

    'exit $?';


  // Build direkt aus Lazarus starten
  P := TProcess.Create(nil);
  LineBuffer := '';

  try
    P.Executable := '/bin/bash';
    P.Parameters.Add('-c');
    P.Parameters.Add(BuildScript);

    P.CurrentDirectory :=
      IncludeTrailingPathDelimiter(ProjectPath) + 'espconfig';

    // Ausgabe und Fehlerausgabe über Pipe abfangen
    P.Options := [poUsePipes];

    P.Execute;

    // Laufende Ausgabe lesen
    while P.Running or (P.Output.NumBytesAvailable > 0) do
    begin
      BytesRead := P.Output.NumBytesAvailable;

      if BytesRead > 0 then
      begin
        if BytesRead > SizeOf(Buffer) then
          BytesRead := SizeOf(Buffer);

        BytesRead := P.Output.Read(Buffer, BytesRead);

        for i := 0 to BytesRead - 1 do
        begin
          if Buffer[i] = 10 then
          begin
            if LineBuffer <> '' then
            begin
               MsgLine := IDEMessagesWindow.AddCustomMessage(
                mluImportant, LineBuffer);
              // Zur letzten Meldung scrollen
               IDEMessagesWindow.SelectMsgLine(MsgLine);

              // Auswahl wieder aufheben
               IDEMessagesWindow.SelectMsgLine(nil);

              LineBuffer := '';
            end;
          end
          else if Buffer[i] <> 13 then
            LineBuffer := LineBuffer + Chr(Buffer[i]);
        end;
      end
      else
        Sleep(10);

      // Lazarus-Oberfläche aktuell halten
      Application.ProcessMessages;
    end;

    // Letzte Zeile ausgeben falls kein Zeilenumbruch vorhanden
    if LineBuffer <> '' then
     begin
      MsgLine := IDEMessagesWindow.AddCustomMessage(
       mluImportant, LineBuffer);
      IDEMessagesWindow.SelectMsgLine(MsgLine);
      IDEMessagesWindow.SelectMsgLine(nil);
     end;

    // Exit-Code des Build-Prozesses
    ExitCode := P.ExitStatus;

  finally
    P.Free;
  end;

  // Ergebnis anzeigen
  if ExitCode = 0 then
    MsgLine :=IDEMessagesWindow.AddCustomMessage(mluImportant, buildsuc)
  else
  begin
    MsgLine :=IDEMessagesWindow.AddCustomMessage(
      mluError, buildfaild + IntToStr(ExitCode));
    Exit;
  end;
  // Zur letzten Meldung scrollen
  IDEMessagesWindow.SelectMsgLine(MsgLine);

  // Auswahl wieder aufheben
  IDEMessagesWindow.SelectMsgLine(nil);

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


