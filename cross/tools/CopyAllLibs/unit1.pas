unit Unit1;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, Dialogs, FileUtil;

type

  { TForm1 }

  TForm1 = class(TForm)
    Button_start_copy: TButton;
    Button_set_source: TButton;
    Memo1: TMemo;
    SelectDirectoryDialog1: TSelectDirectoryDialog;
    procedure Button_set_sourceClick(Sender: TObject);
    procedure Button_start_copyClick(Sender: TObject);
  private
   SourceDir: string;
   TargetDir: string;
   procedure ScanAndCopy(const CurrentDir: string);
  public

  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}

procedure TForm1.ScanAndCopy(const CurrentDir: string);
var
  SR: TSearchRec;
  SrcFile, DstFile: string;
begin
  if FindFirst(IncludeTrailingPathDelimiter(CurrentDir) + '*',
    faAnyFile, SR) = 0 then
  begin
    repeat
      if (SR.Name = '.') or (SR.Name = '..') then
        Continue;

      SrcFile := IncludeTrailingPathDelimiter(CurrentDir) + SR.Name;
      Memo1.Lines.Add(srcfile);
      if (SR.Attr and faDirectory) <> 0 then
      begin
        ScanAndCopy(SrcFile);
      end
      else
      begin
        if LowerCase(ExtractFileExt(SR.Name)) = '.a' then
        begin
          DstFile := IncludeTrailingPathDelimiter(TargetDir) + SR.Name;

          Memo1.Lines.Add('Kopiere: '+SrcFile);
          CopyFile(SrcFile, DstFile, [cffOverwriteFile]);
        end;
      end;
    until FindNext(SR) <> 0;

    FindClose(SR);
  end;
end;

{ TForm1 }

procedure TForm1.Button_set_sourceClick(Sender: TObject);
begin
 Memo1.Clear;
 TargetDir := '/home/bernd/Sprachen/Lazarus/64_bit/Meine_Packages/ESP_8266/ESP8266/Demo_Projekte/CopyAllLibs/All_Libs';
 Memo1.Lines.Add('Source Directory:');
 if SelectDirectoryDialog1.Execute then
  SourceDir := SelectDirectoryDialog1.FileName;
 Memo1.Lines.Add(SourceDir);
 Memo1.Lines.Add('Target Directory:');
 Memo1.Lines.Add(TargetDir);
end;

procedure TForm1.Button_start_copyClick(Sender: TObject);
begin
 ScanAndCopy(SourceDir);
end;

end.
(*
  program CopyStaticLibraries;

{$mode objfpc}{$H+}

uses
  Classes, SysUtils, FileUtil;




begin
  if ParamCount <> 2 then
  begin
    WriteLn('Verwendung:');
    WriteLn('  CopyStaticLibraries <Quellordner> <Zielordner>');
    Halt(1);
  end;

  SourceDir := ExpandFileName(ParamStr(1));
  TargetDir := ExpandFileName(ParamStr(2));

  if not DirectoryExists(SourceDir) then
  begin
    WriteLn('Quellordner existiert nicht: ', SourceDir);
    Halt(1);
  end;

  if not DirectoryExists(TargetDir) then
    ForceDirectories(TargetDir);

  ScanAndCopy(SourceDir, TargetDir);

  WriteLn('Fertig.');
end.

*)
