program sdkconfig2inc;

{$mode objfpc}{$H+}

uses
  Classes, SysUtils;

var
  InFile, OutFile: TextFile;
  Line, Name, Value: String;
  P: Integer;
begin
  AssignFile(InFile, 'sdkconfig');
  Reset(InFile);

  AssignFile(OutFile, 'sdkconfig.inc');
  Rewrite(OutFile);

  Writeln(OutFile, '{ Auto-generated from sdkconfig }');
  Writeln(OutFile);

  Writeln(OutFile, '{$MACRO ON}');
  Writeln(OutFile);

  Writeln(OutFile, '{ ===== DEFINES ===== }');

while not EOF(InFile) do
begin
  ReadLn(InFile, Line);

  Line := Trim(Line);

  if (Line = '') then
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
  begin
    Writeln(OutFile, '{$DEFINE ', Name, ':=1}');
  end
  else
  if Value = 'n' then
  begin
   Writeln(OutFile, '{$DEFINE ', Name, ':=0}');
  end
  else
  if Value = '' then
  begin
    Writeln(OutFile, '// {$DEFINE ', Name, ':=0}')
  end
  else
  if Pos('0x', LowerCase(Value)) = 1 then
  begin
    Delete(Value, 1, 2);
    Writeln(OutFile,
      '{$DEFINE ', Name, ':=$', UpperCase(Value), '}');
  end
  else
  if (Length(Value) >= 2) and
     (Value[1] = '"') and
     (Value[Length(Value)] = '"') then
  begin
    Delete(Value, 1, 1);
    Delete(Value, Length(Value), 1);

    Writeln(OutFile,
      '{$DEFINE ', Name, ':=', Value, '}');
  end
  else
  begin
    Writeln(OutFile,
      '{$DEFINE ', Name, ':=', Value, '}');
  end;
end;
CloseFile(InFile);
  CloseFile(OutFile);

  WriteLn('sdkconfig.inc generated.');
end.
