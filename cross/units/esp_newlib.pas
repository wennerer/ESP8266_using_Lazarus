unit esp_newlib;

{$mode objfpc}{$H+}

interface

type
  reent =^PReent;
  PReent = Pointer;

{
  Initialisiert die globalen und threadlokalen
  privaten reent-Daten von Newlib.

  @param r Zeiger auf die _reent-Struktur
}
procedure esp_reent_init(r: PReent); cdecl; external;

{
  Initialisiert die Newlib-Plattformdaten.

  Rückgabe:
    0  = erfolgreich
   -1  = Fehler
}
function esp_newlib_init: LongInt; cdecl; external;

implementation

end.

