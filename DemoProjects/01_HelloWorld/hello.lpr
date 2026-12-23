program hello;
{$I ./sdkconfig.inc}

uses
fmem,
laz_esp;

begin
 SerialBegin(9600);

  repeat
   writeln('Hello World');
   sleep(100);
  until false;
end.
