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


implementation

end.

