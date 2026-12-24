
{This is a part of the package laz_to_esp8266}

unit uartmonitor_frame;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Buttons,
  Serial, Dialogs;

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
  Ch          : Byte;
  ReadCount   : Integer;
  Value       : string;
  //aTime       : QWord;
  Flags       : TSerialFlags;

begin
  if SerialOpen then
    Exit;

  try
    Configure;
  except
    on E: Exception do
    begin
      Memo1.Lines.Add('Fehler bei der Konfiguration: ' + E.Message);
      Exit;
    end;
  end;

  Memo1.Lines.Add('Verbindung wird hergestellt');

  ser := SerOpen(Port);

  {$IFDEF WINDOWS}
  SerialOpen := ser <> 0;
  {$ELSE}
  SerialOpen := ser >= 0;
  {$ENDIF}

  if not SerialOpen then
  begin
    Memo1.Lines.Add('Serielle Schnittstelle konnte nicht geöffnet werden!');
    Exit;
  end;

  try
    Flags := [];

    SerSetParams(ser, baud, bits, parity, stop, Flags);

    if baud = 74880 then
     begin
      if not SerSetCustomBaudrate(ser, baud) then
       ShowMessage('Die Baudrate 74880 konnte nicht eingestellt werden!');
     end;

    //SerFlushInput(ser);

    Memo1.Lines.Add('Device: ' + Port);
    Memo1.Lines.Add('Baudrate: ' + IntToStr(baud));

    Memo1.Lines.Add('Verbindung zur seriellen Schnittstelle hergestellt');

    terminate := False;
    Value := '';

    StartTime := GetTickCount64;

    repeat

      // Ein Byte mit 10 ms Timeout empfangen
      ReadCount := SerReadTimeout(ser, Ch, 10);

      if ReadCount > 0 then
      begin
        if (Ch = 13) or (Ch = 10) then
         begin
          if Value <> '' then
           begin
            ShowReceived(Value);
            Value := '';
           end;
         end
         else if Ch <> 27 then
          Value := Value + Chr(Ch);
      end
      else
      begin
        // Empfangene Daten ausgeben
        if Value <> '' then
         begin
          ShowReceived(Value);
          Value := '';
         end;
      end;

      Application.ProcessMessages;

    until terminate;

    // Noch vorhandene Daten ausgeben
    if Value <> '' then
      ShowReceived(Value);

  except
    on E: Exception do
      Memo1.Lines.Add('Serieller Fehler: ' + E.Message);
  end;

  Memo1.Lines.Add('Serial Port wird geschlossen...');

  SerClose(ser);
  SerialOpen := False;

  Memo1.Lines.Add('Serial Port wurde geschlossen!');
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
    Memo1.Lines.Add('Keine serielle Verbindung!');
    Exit;
  end;

  Value := AnsiString(Edit1.Text + Chr(0));

  if Length(Value) > 0 then
  begin
    Written := SerWrite(ser, Value[1], Length(Value));

    if Written <> Length(Value) then
      Memo1.Lines.Add('Fehler beim Senden der Daten');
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
    Result := IntToStr(Time) + 'ms  '

  else if Time <= 60000 then
  begin
    sec := Time div 1000;
    ms := Time mod 1000;

    Result := IntToStr(sec) + ':' +
              IntToStr(ms) + 'sec  ';
  end
  else
  begin
    sec := Time div 1000;
    ms := Time mod 1000;

    min := sec div 60;
    sec := sec mod 60;

    Result := IntToStr(min) + ':' +
              IntToStr(sec) + ':' +
              IntToStr(ms) + 'min  ';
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

