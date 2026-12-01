
#!/bin/bash

# ============================================================
# ESP8266 Flash-Skript für Lazarus
# ============================================================
source "$HOME/.bashrc"
echo "ESP8266-Verzeichnis: $LAZ_DIR"
//LAZ_DIR="$HOME/Programme/ESP8266_using_Lazarus"

SDK_DIR="$LAZ_DIR/ESP8266_RTOS_SDK"
DEFAULTS_DIR="$LAZ_DIR/cross/defaults"

ESPTOOL="$SDK_DIR/components/esptool_py/esptool/esptool.py"

BOOTLOADER="$DEFAULTS_DIR/bootloader.bin"
PARTITION="$DEFAULTS_DIR/partition-table.bin"

PORT="/dev/ttyUSB0"
BAUD="115200"

# ============================================================
# Zieldatei von Lazarus übernehmen
# ============================================================

TARGET_FILE="$1"

if [ -z "$TARGET_FILE" ]; then
    echo "Fehler: Keine Zieldatei übergeben!"
    exit 1
fi

# Endung .bin ergänzen
TARGET_BIN="${TARGET_FILE}.bin"

# ============================================================
# Dateien prüfen
# ============================================================

for FILE in "$ESPTOOL" "$BOOTLOADER" "$PARTITION" "$TARGET_BIN"; do
    if [ ! -f "$FILE" ]; then
        echo "Fehler: Datei nicht gefunden:"
        echo "$FILE"
        exit 1
    fi
done

# ============================================================
# Flashen
# ============================================================

echo "========================================"
echo "ESP8266 Flashen"
echo "========================================"

echo "Zieldatei: $TARGET_BIN"
echo "Port:      $PORT"
echo "Baudrate:  $BAUD"
echo

python3 "$ESPTOOL" \
    --chip esp8266 \
    --port "$PORT" \
    --baud "$BAUD" \
    --before "default_reset" \
    --after "hard_reset" \
    write_flash -z \
    --flash_mode "dio" \
    --flash_freq "40m" \
    --flash_size "4MB" \
    0x0 "$BOOTLOADER" \
    0x10000 "$TARGET_BIN" \
    0x8000 "$PARTITION"

RESULT=$?

echo
if [ $RESULT -eq 0 ]; then
    echo "ESP8266 erfolgreich geflasht."
else
    echo "Fehler beim Flashen! Fehlercode: $RESULT"
fi

exit $RESULT

