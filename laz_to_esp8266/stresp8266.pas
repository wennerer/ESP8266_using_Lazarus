unit StrESP8266;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils;

resourcestring
  mnuESP8266         = 'ESP8266';
  mnuShowUartMonitor = 'UART-Monitor';
  mnuShowInspektor   = 'ESP8266 Inspektor';
  mnuReadChip        = 'Read Chip-ID';
  mnuEraseChip       = 'Erase Chip';
  mnuSDKConf         = 'Create SDKConfig using menuconfig';
  mnuidfBuild        = 'Create Build (Libraries, Bootloader...)';
  mnuBuild           = 'Only Compile';
  mnuflash           = 'Compile and Flash';
  mnutemplate        = 'New ESP8266 Project';
  mnuclean           = 'Deletes the build (idf.py clean)';
  mnufullclean       = 'Deletes the build and the configuration (idf.py fullclean)';
  wentwrong1         = 'Something went wrong! It will use the port set in the UART monitor. The selected port is: ';
  del                = 'ESP8266 is being deleted...';
  notfound           = 'Lazarus configuration path not found!';
  delError           = 'ERROR during deletion! Exit code: ';
  delsuccess         = 'ESP8266 successfully deleted';
  ErrorFound         = 'The project directory could not be found';
  menuconf           = 'The menuconfig directory could not be created!';
  sdkconf1           = 'SDKConfig generates';
  sdkconf2           = 'Error creating SDKConfig.inc';
  espcon             = 'Directory “espconfig” not found!';
  idf                = 'IDF_PATH not found!';
  sdkconf3           = 'sdkconfig not found: ';
  nopro              = 'No active project or main file!';
  nosave             = 'Project not saved yet! Please save it first.';
  buildexit          = 'First, create SDKConfig using menuconfig';
  buildsuc           = 'Build successful!';
  buildfaild         = 'Build failed! Exit code:';
  noterm             = 'No Terminal found!';
  unterm             = 'Unsupported terminal: ';
  lazbuild           = 'lazbuild not found: ';
  nolazpro           = 'No Lazarus project file found!';
  noppu              = 'PPU not found: ';
  dumperr            = 'ppudump error at: ';
  comperr            = 'Compilation failed!';
  compsuc            = 'Compiled successfully';
  flasherr           = 'ERROR: Flash failed. Exit code: ';
  cleanerr           = 'ERROR: Clean failed. Exit code: ';
  cleansuc           = 'Clean successfully. Exit code: ';
  fullcleanerr       = 'ERROR: FullClean failed. Exit code: ';
  fullcleansuc       = 'FullClean successfully. Exit code: ';
  errsave            = 'Error by Saving';
  patherr            = 'Please check your project path for spaces or unauthorised special characters!';
  conferr            = 'Configuration error: ';
  becon              = 'Connection is being established';
  unserpo            = 'Unable to open the serial port!';
  br74               = 'The baud rate 74880 could not be set!';
  succcon            = 'Connection to the serial port established';
  sererr             = 'Serial error: ';
  serclo             = 'Serial port is closing...';
  pocl               = 'The serial port has been closed!';
  noser              = 'No serial connection!';
  errdat             = 'Error sending data';
  resetsucc          = 'Reset sequence executed';
  reseterr           = 'Error during the reset sequence';
  ponofo             = 'Serial port not found: ';
  errrepo            = 'Error reading the serial port!';
  usbre              = 'USB device has been removed!';
  reend              = 'Reception is ending.';
  errmon             = 'Error in the UART monitor: ';
  notfmem            = 'Not enough memory! Is fmem loaded?';
  paemt              = 'The project path is empty!';
  invchar            = 'Invalid character in the project path: ';
  onlylet            = 'Only letters, numbers, _, -, . and / are permitted.';
  invpath            = 'Invalid project path';
  difpath            = 'Please use a different project path.';



implementation

end.

