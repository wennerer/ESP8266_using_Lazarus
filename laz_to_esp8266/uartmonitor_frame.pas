{This is a part of the package laz_to_esp8266}

unit uartmonitor_frame;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Buttons,
  Serial, Dialogs, StrESP8266, ESPReset, BaseUnix, Unix;


type

  { TMonitorFrame }

  TMonitorFrame = class(TFrame)
    Button_SendString: TButton;
    Button_Clear: TButton;
    Button_Stop: TButton;
    Button_Read: TButton;
    CheckBox_TimeStamp: TCheckBox;
    ComboBox_Port: TComboBox;
    ComboBox_Baudrate: TComboBox;
    ComboBox_DataBits: TComboBox;
    ComboBox_Parity: TComboBox;
    ComboBox_Stopbits: TComboBox;
    Edit1: TEdit;
    Memo1: TMemo;
    Shape1: TShape;
    SpeedButton_refreshport: TSpeedButton;
    StaticText1: TStaticText;
    StaticText2: TStaticText;
    StaticText3: TStaticText;
    StaticText4: TStaticText;
    StaticText5: TStaticText;
    StaticText6: TStaticText;

    procedure Button_SendStringClick(Sender: TObject);
    procedure Button_ClearClick(Sender: TObject);
    procedure Button_ReadClick(Sender: TObject);
    procedure Button_StopClick(Sender: TObject);
    procedure SpeedButton_refreshportClick(Sender: TObject);
  protected
    procedure Loaded; override;
  private
    terminate : Boolean;
    ser       : TSerialHandle;
    SerialOpen: Boolean;

    baud      : Integer;
    bits      : Integer;
    parity    : TParityType;
    stop      : Integer;
    StartTime : QWord;
    TimeStamp : Boolean;
    Port      : string;

    procedure Configure;
    procedure RefreshPorts;
    procedure ShowReceived(const Value: string);

    function FormataTime(Time: QWord): string;

  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

implementation

{$R *.lfm}

{ ---------------------------------------------------------- }
{ Konfiguration                                              }
{ ---------------------------------------------------------- }

procedure TMonitorFrame.Configure;
begin
  Port := ComboBox_Port.Text;

  baud := StrToInt(ComboBox_Baudrate.Text);
  bits := StrToInt(ComboBox_DataBits.Text);

  case ComboBox_Parity.Text of
    'None': parity := NoneParity;
    'Odd' : parity := OddParity;
    'Even': parity := EvenParity;
  else
    parity := NoneParity;
  end;

  stop := StrToInt(ComboBox_Stopbits.Text);


  TimeStamp := CheckBox_TimeStamp.Checked;
end;

{ ---------------------------------------------------------- }
{ Serielle Schnittstelle öffnen und empfangen                }
{ ---------------------------------------------------------- }


procedure TMonitorFrame.Button_ReadClick(Sender: TObject);
var
  Ch        : Byte;
  ReadCount : LongInt;
  Value     : String;
  Flags     : TSerialFlags;
begin
  Configure;

  ser := -1;
  SerialOpen := False;

  // Prüfen, ob der Port existiert
  if not FileExists(Port) then
  begin
    Memo1.Lines.Add(ponofo + Port);
    Exit;
  end;

  try
    // Port öffnen
    ser := SerOpen(Port);

    if ser < 0 then
    begin
      Memo1.Lines.Add(unserpo + Port);
      Exit;
    end;

    SerialOpen := True;

    try
      // Serielle Schnittstelle konfigurieren
      Flags := [];
      SerSetParams(ser, baud, bits, parity, stop, Flags);

      if baud = 74880 then
     begin
      if not SerSetCustomBaudrate(ser, baud) then
       ShowMessage(br74 );
     end;

     //SerFlushInput(ser);
     if ESP8266HardReset(ser) then
      Memo1.Lines.Add(resetsucc)
     else
      Memo1.Lines.Add(reseterr);

     // Memo1.Lines.Add('Verbindung hergestellt');
      Memo1.Lines.Add('Device: ' + Port);
      Memo1.Lines.Add('Baud rate: ' + IntToStr(Baud));
      Memo1.Lines.Add(succcon);

      terminate := False;
      Value := '';
      StartTime := GetTickCount64;

      // Empfangsschleife
      while not terminate do
      begin
        ReadCount := SerReadTimeout(ser, Ch, 10);

        if ReadCount > 0 then
        begin
          // CR oder LF: empfangenen Text ausgeben
          if (Ch = 13) or (Ch = 10) then
          begin
            if Value <> '' then
            begin
              ShowReceived(Value);
              Value := '';
            end;
          end
          else
          begin
            // ESC ignorieren
            if Ch <> 27 then
              Value := Value + Chr(Ch);
          end;
        end
        else if ReadCount = 0 then
        begin
          // Timeout: bisher empfangenen Text anzeigen
          if Value <> '' then
          begin
            ShowReceived(Value);
            Value := '';
          end;
        end
        else
        begin
          // Negativer Rückgabewert: Lesefehler
          Memo1.Lines.Add(errrepo);
          Memo1.Lines.Add(SysErrorMessage(fpgeterrno));
          Break;
        end;

        // USB-Gerät entfernt?
        if not FileExists(Port) then
        begin
          Memo1.Lines.Add(usbre );
          Memo1.Lines.Add(reend);
          Break;
        end;

        Application.ProcessMessages;
      end;

      // Restlichen Empfang ausgeben
      if Value <> '' then
        ShowReceived(Value);

    except
      on E: Exception do
      begin
        Memo1.Lines.Add(errmon);
        Memo1.Lines.Add(E.Message);
      end;
    end;

  finally
    // Port immer schließen
    if ser >= 0 then
    begin
      Memo1.Lines.Add(serclo);

      SerClose(ser);

      ser := -1;
      SerialOpen := False;

      Memo1.Lines.Add(pocl);
    end;
  end;
end;


{ ---------------------------------------------------------- }
{ Empfangene Daten ausgeben                                  }
{ ---------------------------------------------------------- }

procedure TMonitorFrame.ShowReceived(const Value: string);
var
  aTime: QWord;
begin
  if TimeStamp then
  begin
    aTime := GetTickCount64 - StartTime;
    Memo1.Lines.Add(FormataTime(aTime) + ' : ' + Value);
  end
  else
    Memo1.Lines.Add(Value);
end;

{ ---------------------------------------------------------- }
{ Daten senden                                               }
{ ---------------------------------------------------------- }

procedure TMonitorFrame.Button_SendStringClick(Sender: TObject);
var
  Value: AnsiString;
  Written: Integer;
begin
  if not SerialOpen then
  begin
    Memo1.Lines.Add(noser);
    Exit;
  end;

  Value := AnsiString(Edit1.Text + Chr(0));

  if Length(Value) > 0 then
  begin
    Written := SerWrite(ser, Value[1], Length(Value));

    if Written <> Length(Value) then
      Memo1.Lines.Add(errdat);
  end;
end;

{ ---------------------------------------------------------- }
{ Empfang stoppen                                            }
{ ---------------------------------------------------------- }

procedure TMonitorFrame.Button_StopClick(Sender: TObject);
begin
  terminate := True;
end;


{ ---------------------------------------------------------- }
{ Memo leeren                                                }
{ ---------------------------------------------------------- }

procedure TMonitorFrame.Button_ClearClick(Sender: TObject);
begin
  Memo1.Clear;
end;

{ ---------------------------------------------------------- }
{ Serielle Ports aktualisieren                               }
{ ---------------------------------------------------------- }

procedure TMonitorFrame.SpeedButton_refreshportClick(Sender: TObject);
begin
  RefreshPorts;
end;

procedure TMonitorFrame.Loaded;
begin
  inherited Loaded;
  RefreshPorts;
  if ComboBox_Port.Items.IndexOf('/dev/ttyUSB0') < 0 then
    ComboBox_Port.Items.Insert(0, '/dev/ttyUSB0');

  ComboBox_Port.ItemIndex :=
    ComboBox_Port.Items.IndexOf('/dev/ttyUSB0');

  Port := ComboBox_Port.Text;
end;


procedure TMonitorFrame.RefreshPorts;
var
  SearchRec: TSearchRec;

  procedure AddPorts(const Mask: string);
  begin
    if FindFirst(Mask, faAnyFile, SearchRec) = 0 then
    begin
      repeat
        ComboBox_Port.Items.Add('/dev/' + SearchRec.Name);
      until FindNext(SearchRec) <> 0;

      FindClose(SearchRec);
    end;
  end;

begin
  ComboBox_Port.Items.Clear;

  {$IFDEF LINUX}
  AddPorts('/dev/ttyUSB*');
  AddPorts('/dev/ttyACM*');
  AddPorts('/dev/ttyS*');
  {$ENDIF}

  {$IFDEF WINDOWS}
  ComboBox_Port.Items.Add('COM1');
  ComboBox_Port.Items.Add('COM2');
  ComboBox_Port.Items.Add('COM3');
  ComboBox_Port.Items.Add('COM4');
  ComboBox_Port.Items.Add('COM5');
  {$ENDIF}

  if ComboBox_Port.Items.Count > 0 then
    ComboBox_Port.ItemIndex := 0;
end;

{ ---------------------------------------------------------- }
{ Zeitformat                                                 }
{ ---------------------------------------------------------- }

function TMonitorFrame.FormataTime(Time: QWord): string;
var
  ms, sec, min: QWord;
begin
  if Time < 1000 then
    Result := IntToStr(Time) + ' ms  '

  else if Time < 60000 then
  begin
    sec := Time div 1000;
    ms := Time mod 1000;

    Result := IntToStr(sec) + ':' +
              Format('%.3d', [ms]) + ' sec  ';
  end
  else
  begin
    sec := Time div 1000;
    ms := Time mod 1000;

    min := sec div 60;
    sec := sec mod 60;

    Result := IntToStr(min) + ':' +
              Format('%.2d', [sec]) + ':' +
              Format('%.3d', [ms]) + ' min  ';
  end;
end;


{ ---------------------------------------------------------- }
{ Konstruktor                                                }
{ ---------------------------------------------------------- }

constructor TMonitorFrame.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  terminate := False;
  SerialOpen := False;
end;

{ ---------------------------------------------------------- }
{ Destruktor                                                 }
{ ---------------------------------------------------------- }

destructor TMonitorFrame.Destroy;
begin
  terminate := True;

  if SerialOpen then
  begin
    SerClose(ser);
    SerialOpen := False;
  end;

  inherited Destroy;
end;

end.

