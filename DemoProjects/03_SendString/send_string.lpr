program send_string;
{$I ./sdkconfig.inc}

uses
fmem,
laz_esp,
uart;

var
  msg     : char;
  read    : longint;
  bol     : boolean;


begin
 bol := SerialBegin(9600);
 repeat
  writeln('Please send any string. "A" leaves the loop');
 until bol = true;

 repeat
  while msg <> 'A' do
   begin
    read := uart_read_bytes(UART_PORT,@msg,length(msg),20);
    if read = -1 then writeln('read = Error');
    if read > 0 then write(msg);
    if (read > 0) and (msg = chr(0)) then writeln(' ');
   end;
   writeln('A Received');
   sleep(500);
 until false;
end.

