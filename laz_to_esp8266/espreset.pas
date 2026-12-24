
unit ESPReset;

{$mode objfpc}{$H+}

interface

function ESP8266HardReset(ser: LongInt): Boolean;

implementation

uses
  BaseUnix, Unix, SysUtils;

const
  TIOCMBIS = $5416;
  TIOCMBIC = $5417;

  TIOCM_DTR = $002;
  TIOCM_RTS = $004;

function SetModemLine(ser: LongInt; Line: LongInt;
  Active: Boolean): Boolean;
begin
  if Active then
    Result := fpIOCtl(ser, TIOCMBIS, @Line) = 0
  else
    Result := fpIOCtl(ser, TIOCMBIC, @Line) = 0;
end;

function ESP8266HardReset(ser: LongInt): Boolean;
begin
  Result := False;

  // DTR inaktiv, RTS aktiv
  if not SetModemLine(ser, TIOCM_DTR, False) then Exit;
  if not SetModemLine(ser, TIOCM_RTS, True) then Exit;

  Sleep(100);

  // RTS freigeben
  if not SetModemLine(ser, TIOCM_RTS, False) then Exit;

  Sleep(100);

  // DTR kurz aktivieren und wieder freigeben
  if not SetModemLine(ser, TIOCM_DTR, True) then Exit;
  if not SetModemLine(ser, TIOCM_DTR, False) then Exit;

  Sleep(500);

  Result := True;
end;

end.

