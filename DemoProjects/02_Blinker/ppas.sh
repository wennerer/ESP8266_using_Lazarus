#!/bin/sh
DoExitAsm ()
{ echo "An error occurred while assembling $1"; exit 1; }
DoExitLink ()
{ echo "An error occurred while linking $1"; exit 1; }
echo Linking /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/blinker
OFS=$IFS
IFS="
"
/home/bernd/Programme/ESP8266_using_Lazarus/cross/bin/xtensa-lx106-elf/bin/xtensa-lx106-elf-gcc -C -P -x c -E -o /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/esp8266_out.ld -I /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/ /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/esp8266/ld/esp8266.ld
if [ $? != 0 ]; then DoExitLink /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/blinker; fi
IFS=$OFS
echo Linking /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/blinker
OFS=$IFS
IFS="
"
/home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK//tools/ldgen/ldgen.py --config /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker//sdkconfig --fragments /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/esp8266/ld/esp8266_fragments.lf /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/esp8266/ld/esp8266_bss_fragments.lf /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/esp8266/linker.lf /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/freertos/linker.lf /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/log/linker.lf /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/lwip/linker.lf /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/spi_flash/linker.lf --env "COMPONENT_KCONFIGS_PROJBUILD=  /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/bootloader/Kconfig.projbuild /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/esptool_py/Kconfig.projbuild  /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/partition_table/Kconfig.projbuild" --env "COMPONENT_KCONFIGS=/home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/app_update/Kconfig /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/esp8266/Kconfig  /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/freertos/Kconfig /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/log/Kconfig /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/lwip/Kconfig" --input /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/esp8266/ld/esp8266.project.ld.in --output /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/esp8266.project.ld --kconfig /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/Kconfig --env-file /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker//config.env --libraries-file /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker//ldgen_libraries --objdump /home/bernd/Programme/ESP8266_using_Lazarus/cross/bin/xtensa-lx106-elf/bin/xtensa-lx106-elf-objdump
if [ $? != 0 ]; then DoExitLink /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/blinker; fi
IFS=$OFS
echo Linking /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/blinker
OFS=$IFS
IFS="
"
/home/bernd/Programme/ESP8266_using_Lazarus/cross/bin/xtensa-lx106-elf/bin/xtensa-lx106-elf-ld -g  -b elf32-xtensa-le -m elf32xtensa     --gc-sections   -L. -o /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/blinker.elf -T /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/link108595.res -u call_user_start -u g_esp_sys_info -u _printf_float -u _scanf_float -L /home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK/components/esp8266/ld -T esp8266.peripherals.ld -T esp8266.rom.ld -T /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/esp8266_out.ld -T /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/esp8266.project.ld
if [ $? != 0 ]; then DoExitLink /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/blinker; fi
IFS=$OFS
echo Linking /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/blinker
OFS=$IFS
IFS="
"
/home/bernd/Programme/ESP8266_using_Lazarus/ESP8266_RTOS_SDK//components/esptool_py/esptool/esptool.py --chip esp8266 elf2image --flash_mode dout --flash_freq 40m --flash_size 1MB --version=3 -o /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/blinker.bin /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/blinker.elf
if [ $? != 0 ]; then DoExitLink /home/bernd/Sprachen/Lazarus/ESP8266/using_laz/DemoProjects/02_Blinker/blinker; fi
IFS=$OFS
