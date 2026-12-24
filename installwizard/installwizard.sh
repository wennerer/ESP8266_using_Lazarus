#!/bin/bash
set -Eeuo pipefail

# ============================================================
# Lazarus + FPC + Xtensa-LX106-Crosscompiler + AnchorDocking
# Installation im Homeverzeichnis
# ============================================================

# ============================================================
# 1. Farbvariablen für Terminal-Ausgaben
# ============================================================
if [ -t 1 ]; then
    RED=$(tput setaf 1 2>/dev/null || printf '\033[31m')
    YELLOW=$(tput setaf 3 2>/dev/null || printf '\033[33m')
    GREEN_LIGHT=$(tput setaf 10 2>/dev/null || printf '\033[92m')
    COLOR_RESET=$(tput sgr0 2>/dev/null || printf '\033[0m')
else
    RED=""
    YELLOW=""
    GREEN_LIGHT=""
    COLOR_RESET=""
fi



# ============================================================
# 2. Installationsverzeichnis abfragen
# ============================================================

DEFAULT_LAZ_DIR="$HOME/Programme/ESP8266_using_Lazarus"

printf '%s' "$YELLOW"
echo
echo "============================================"
echo " Lazarus ESP8266 Installation"
echo "============================================"
echo
echo "Installationsverzeichnis:"
echo "Vorgabe: $DEFAULT_LAZ_DIR"
echo "Lazarus wird immer in den Ordner ESP8266_using_Lazarus installiert"
echo

# Installationspfad wiederholt abfragen, bis er gültig ist
while true; do

    read -r -p "Pfad eingeben oder keine Eingabe übernimmt die Vorgabe (mit Enter bestätigen): " LAZ_DIR

    # Bei leerer Eingabe Vorgabe übernehmen
    LAZ_DIR="${LAZ_DIR:-$HOME/Programme}"

    # ~ und ~/... auflösen
    if [[ "$LAZ_DIR" == "~" ]]; then
        LAZ_DIR="$HOME"
    elif [[ "$LAZ_DIR" == "~/"* ]]; then
        LAZ_DIR="$HOME/${LAZ_DIR#~/}"
    fi

    # Abschließende Schrägstriche entfernen
    LAZ_DIR="${LAZ_DIR%/}"

    # Prüfen auf problematische Zeichen
    # Erlaubt: Buchstaben, Ziffern, _, -, ., /
    if [[ "$LAZ_DIR" =~ [^a-zA-Z0-9_./-] ]]; then

        echo
        printf '%s%s%s\n' "$RED" \
            "Fehler: Der Pfad enthält unzulässige Zeichen!" \
            "$COLOR_RESET" >&2

        echo "Erlaubt sind:"
        echo "  Buchstaben (A-Z, a-z)"
        echo "  Ziffern (0-9)"
        echo "  Unterstrich (_)"
        echo "  Bindestrich (-)"
        echo "  Punkt (.)"
        echo "  Schrägstrich (/)"
        echo
        echo "Beispiel: $HOME/Programme"
        echo

        continue
    fi

    # Relativen Pfad in absoluten Pfad umwandeln
    if [[ "$LAZ_DIR" != /* ]]; then
        LAZ_DIR="$HOME/$LAZ_DIR"
    fi

    # Installationsverzeichnis ergänzen
    LAZ_DIR="$LAZ_DIR/ESP8266_using_Lazarus"

    # Pfad normalisieren
    LAZ_DIR="$(realpath -m "$LAZ_DIR")"

    # Prüfen, ob Verzeichnis existiert
    if [[ ! -d "$LAZ_DIR" ]]; then
        echo
        echo "Das Verzeichnis existiert noch nicht:"
        echo "$LAZ_DIR"
        echo

        read -r -p "Soll das Verzeichnis angelegt werden? (j/n): " ANTWORT

        if [[ "$ANTWORT" =~ ^[Jj]$ ]]; then
            if ! mkdir -p "$LAZ_DIR"; then
                printf '%s%s%s\n' "$RED" \
                    "Fehler: Verzeichnis konnte nicht angelegt werden!" \
                    "$COLOR_RESET" >&2

                continue
            fi

            printf '%s%s%s\n' "$GREEN_LIGHT" \
                "Verzeichnis wurde angelegt." \
                "$COLOR_RESET"

        else
            echo "Bitte einen anderen Installationspfad eingeben."
            continue
        fi
    fi

    # Absoluten Pfad verwenden
    LAZ_DIR="$(realpath "$LAZ_DIR")"

    # Erfolgreiche Eingabe: Schleife verlassen
    break

done

printf '%s\n' "$COLOR_RESET"
printf '%s' "$GREEN_LIGHT"
echo
echo "Verwendetes Installationsverzeichnis:"
echo "$LAZ_DIR"
echo

printf '%s\n' "$COLOR_RESET"

# Exakte Versionsstände
FPC_VERSION="3.3.1"
BOOTSTRAP_VERSION="3.2.2"

SNAPSHOT_DATE="2025-05-29 23:59"
SHALLOW_SINCE="2025-05-20"

# Espressif Xtensa LX106 Toolchain (FreeRTOS / ESP8266)
XTENSA_URL="https://dl.espressif.com/dl/xtensa-lx106-elf-gcc8_4_0-esp-2020r3-linux-amd64.tar.gz"

# Espressif ESP8266 RTOS SDK
SDK_VERSION="v3.4"
#SDK_REPO_URL="https://github.com/espressif/ESP8266_RTOS_SDK.git"
SDK_DIR="$LAZ_DIR/ESP8266_RTOS_SDK"

# Anzahl CPU-Kerne
CPU_CORES=$(nproc)
JOBS="${JOBS:-$(nproc)}"

# Verzeichnisse
Target_Dir="$LAZ_DIR/cross/bin"
FPC_DIR="$LAZ_DIR/fpc"
FPC_SRC="$LAZ_DIR/fpcsrc"
BOOT_DIR="$LAZ_DIR/fpcbootstrap"
LAZARUS_DIR="$LAZ_DIR/lazarus"
CONFIG_DIR="$LAZ_DIR/config_lazarus"


# ============================================================
# 3. Fehlerbehandlung
# ============================================================

error_handler() {
    local line_no="$1"
    printf '\n%sFEHLER in Zeile %s!%s\n' "$RED" "$line_no" "$COLOR_RESET" >&2
    printf '%sInstallation wurde abgebrochen.%s\n' "$RED" "$COLOR_RESET" >&2
    exit 1
}

trap 'error_handler $LINENO' ERR

printf '%s' "$GREEN_LIGHT"
echo
echo "================================================"
echo " Lazarus / FPC / Xtensa-LX106 Installation"
echo "================================================"
echo
echo "Installationsverzeichnis: $LAZ_DIR"
echo "Xtensa Toolchain-Ziel:   $Target_Dir"
echo "FPC-Version:             $FPC_VERSION"
echo "Lazarus-Snapshot:        $SNAPSHOT_DATE"
echo "CPU-Kerne:               $CPU_CORES"
echo
printf '%s\n' "$COLOR_RESET"


# ============================================================
# 4. Systemabhängigkeiten
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== Systemabhängigkeiten installieren ===" "$COLOR_RESET"

sudo apt-get update

sudo apt-get install -y \
    build-essential \
    gcc \
    git \
    make \
    binutils \
    gdb \
    wget \
    curl \
    bzip2 \
    xz-utils \
    tar \
    libncurses-dev \
    flex \
    bison \
    gperf \
    python3 \
    python3-serial \
    libgtk2.0-dev \
    libx11-dev \
    libgdk-pixbuf2.0-dev \
    libcairo2-dev \
    libpango1.0-dev \
    libatk1.0-dev \
    libglib2.0-dev \
    freeglut3-dev \
    subversion \
    ca-certificates \
    python3-venv \
    python3-pip \
    unzip \
    cmake \
    fp-utils

# ==================================================================
# 4a. Benutzer zur Gruppe dialout hinzufügen (USB-Seriell / ESP8266)
# ==================================================================

printf '%s%s%s\n' "$YELLOW" "=== Gruppe dialout prüfen/setzen ===" "$COLOR_RESET"

if id -nG "$USER" | grep -qw "dialout"; then
    echo "Benutzer '$USER' ist bereits in der Gruppe 'dialout'."
else
    sudo usermod -a -G dialout "$USER"
    echo "Benutzer '$USER' zur Gruppe 'dialout' hinzugefügt (wirkt nach erneutem Login)."
fi


# ============================================================
# 5. Verzeichnisse anlegen
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== Verzeichnisse anlegen ===" "$COLOR_RESET"

mkdir -p \
    "$Target_Dir" \
    "$FPC_DIR" \
    "$FPC_SRC" \
    "$BOOT_DIR" \
    "$LAZARUS_DIR" \
    "$CONFIG_DIR" 

# Nicht versehentlich vorhandene Quellen überschreiben
for DIR in "$FPC_SRC" "$LAZARUS_DIR"; do
    if [ -n "$(find "$DIR" -mindepth 1 -maxdepth 1 -print -quit)" ]; then
        printf '%s%s%s\n' "$RED" "FEHLER: $DIR ist nicht leer." "$COLOR_RESET" >&2
        printf '%s%s%s\n' "$RED" "Bitte vorhandene Installation vorher sichern, umbenennen oder löschen." "$COLOR_RESET" >&2
        exit 1
    fi
done

# ============================================================
# 6. Xtensa-LX106-Toolchain herunterladen, entpacken & ~/.profile setzen
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== Xtensa-LX106-Toolchain herunterladen und entpacken ===" "$COLOR_RESET"

TMP_TOOLCHAIN_ARCHIVE="$(mktemp --suffix=.tar.gz)"
wget -q --show-progress -O "$TMP_TOOLCHAIN_ARCHIVE" "$XTENSA_URL"
tar -xzf "$TMP_TOOLCHAIN_ARCHIVE" -C "$Target_Dir"
rm -f "$TMP_TOOLCHAIN_ARCHIVE"

XTENSA_BIN_DIR="$Target_Dir/xtensa-lx106-elf/bin"

if [ ! -x "$XTENSA_BIN_DIR/xtensa-lx106-elf-gcc" ]; then
    printf '%s%s%s\n' "$RED" "FEHLER: xtensa-lx106-elf-gcc nicht unter $XTENSA_BIN_DIR gefunden!" "$COLOR_RESET" >&2
    exit 1
fi

# Xtensa-Toolchain für das gesamte Installationsskript bekannt machen
export PATH="$XTENSA_BIN_DIR:$PATH"

# Kontrolle
echo "Xtensa-Assembler: $(command -v xtensa-lx106-elf-as)"

# ============================================================
# 7. ESP8266_RTOS_SDK herunterladen (inkl. Submodule)
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== ESP8266_RTOS_SDK herunterladen ===" "$COLOR_RESET"

cd "$LAZ_DIR"
if [ ! -d "$LAZ_DIR/ESP8266_RTOS_SDK/.git" ]; then
    git clone -b v3.4 https://github.com/espressif/ESP8266_RTOS_SDK.git
fi

git -C "$LAZ_DIR/ESP8266_RTOS_SDK" config \
    url."https://github.com/eclipse/tinydtls.git".insteadOf \
    "https://git.eclipse.org/r/tinydtls/org.eclipse.tinydtls"
git -C "$LAZ_DIR/ESP8266_RTOS_SDK" submodule sync --recursive
git -C "$LAZ_DIR/ESP8266_RTOS_SDK" submodule update --init --recursive || true

# ============================================================
# 8. Bootstrap-Compiler extrahieren
# ============================================================


printf '%s%s%s\n' "$YELLOW" "=== Bootstrap-Compiler (FPC 3.2.2) extrahieren ===" "$COLOR_RESET"

mkdir -p "$LAZ_DIR/fpcbootstrap"
TMP_DIR=$(mktemp -d)

# Hintergrund-Heartbeat starten (alle 5 Sekunden ein Lebenszeichen)
(
    while true; do
        sleep 5
        echo "   ... arbeite noch (Bootstrap-Extraktion läuft) [$(date +%H:%M:%S)]"
    done
) &
HEARTBEAT_PID=$!
trap 'kill "$HEARTBEAT_PID" 2>/dev/null || true' RETURN

echo "Lade FPC 3.2.2 Archiv von SourceForge..."
wget --progress=bar:force:noscroll -O "$TMP_DIR/fpc.tar" \
    "https://sourceforge.net/projects/freepascal/files/Linux/3.2.2/fpc-3.2.2.x86_64-linux.tar/download"

echo "Entpacke Hauptarchiv..."
tar -xf "$TMP_DIR/fpc.tar" -C "$TMP_DIR"

BINARY_TAR=$(find "$TMP_DIR" -name "binary*-linux.tar" | head -n 1)
if [ -n "$BINARY_TAR" ]; then
  echo "Entpacke Binary-Archiv..."
  tar -xf "$BINARY_TAR" -C "$TMP_DIR"
fi

BASE_TGZ=$(find "$TMP_DIR" -name "base*-linux.tar.gz" | head -n 1)
if [ -n "$BASE_TGZ" ]; then
  echo "Entpacke Base-Archiv..."
  tar -xzf "$BASE_TGZ" -C "$TMP_DIR"
fi

echo "Suche ppcx64..."
PPC_BIN=$(find "$TMP_DIR" -type f -name "ppcx64" | head -n 1)

kill "$HEARTBEAT_PID" 2>/dev/null || true
wait "$HEARTBEAT_PID" 2>/dev/null || true
trap - RETURN

if [ -f "$PPC_BIN" ]; then
  cp "$PPC_BIN" "$LAZ_DIR/fpcbootstrap/ppcx64"
  chmod +x "$LAZ_DIR/fpcbootstrap/ppcx64"
  printf '%s' "$GREEN_LIGHT" "Bootstrap-Compiler erfolgreich gefunden und kopiert." "$COLOR_RESET"
else
  printf '%s%s%s\n' "$RED" "FEHLER: ppcx64 konnte im Archiv nicht gefunden werden!" "$COLOR_RESET" >&2
  rm -rf "$TMP_DIR"
  exit 1
fi

rm -rf "$TMP_DIR"
echo 
# ============================================================
# 9. FPC 3.3.1 herunterladen
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== FPC $FPC_VERSION herunterladen ===" "$COLOR_RESET"

git clone \
    --shallow-since="$SHALLOW_SINCE" \
    --single-branch \
    --branch main \
    https://gitlab.com/freepascal.org/fpc/source.git \
    "$FPC_SRC"

cd "$FPC_SRC"

FPC_COMMIT=$(git rev-list -n 1 \
    --before="$SNAPSHOT_DATE" main)

if [ -z "$FPC_COMMIT" ]; then
    printf '%s%s%s\n' "$RED" "FEHLER: FPC-Commit nicht gefunden!" "$COLOR_RESET" >&2
    exit 1
fi

git checkout "$FPC_COMMIT"

echo "FPC Commit:"
git log -1 --format="%H%n%ci"

# ============================================================
# 10. FPC 3.3.1 (x86_64-linux) kompilieren & installieren
# ============================================================

printf '%s%s%s\n' "$YELLOW""=== FPC $FPC_VERSION kompilieren ===" "$COLOR_RESET"

cd "$FPC_SRC"

printf '%s%s%s\n' "$YELLOW" "Bootstrap-Compiler: $BOOT_DIR/ppcx64" "$COLOR_RESET"

JOBS=2

make all \
    CPU_SOURCE=x86_64 \
    OS_SOURCE=linux \
    CPU_TARGET=x86_64 \
    OS_TARGET=linux \
    PP="$BOOT_DIR/ppcx64" \
    -j"$JOBS"

printf '%s%s%s\n' "$YELLOW" "=== FPC installieren ===" "$COLOR_RESET"

make install \
    INSTALL_PREFIX="$FPC_DIR" \
    PP="$FPC_SRC/compiler/ppcx64"

PPC_BIN="$FPC_DIR/lib/fpc/$FPC_VERSION/ppcx64"

# ============================================================
# 11. Serial-Unit herunterladen und installieren
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== Serial-Unit mit Unterstützung für 74880 Baud installieren ===" "$COLOR_RESET"

FPC_LIB="$FPC_DIR/lib/fpc/$FPC_VERSION"
PPC_BIN="$FPC_LIB/ppcx64"

SERIAL_SRC="$FPC_SRC/packages/rtl-extra/src/unix/serial.pp"
SERIAL_UNITS="$FPC_LIB/units/x86_64-linux/rtl-extra"

SERIAL_URL="https://raw.githubusercontent.com/wennerer/ESP8266_using_Lazarus/main/laz_to_esp8266/serial.pp"

# ------------------------------------------------------------
# 11a. Originaldatei sichern
# ------------------------------------------------------------

if [ ! -f "$SERIAL_SRC" ]; then
    printf '%s%s%s\n' "$RED" "FEHLER: Originale serial.pp nicht gefunden!" "$COLOR_RESET" >&2
    exit 1
fi

cp "$SERIAL_SRC" "$SERIAL_SRC.original"

# ------------------------------------------------------------
# 11b. Angepasste serial.pp herunterladen
# ------------------------------------------------------------

printf '%s%s%s\n' "$YELLOW" "=== Angepasste serial.pp herunterladen ===" "$COLOR_RESET"

if ! curl -fL "$SERIAL_URL" -o "$SERIAL_SRC.tmp"; then
    rm -f "$SERIAL_SRC.tmp"
    printf '%s%s%s\n' "$RED" "FEHLER: serial.pp konnte nicht heruntergeladen werden!" "$COLOR_RESET" >&2
    exit 1
fi

# Prüfen, ob die neue Datei vollständig und plausibel ist
if [ "$(grep -c 'function SerSetCustomBaudrate' "$SERIAL_SRC.tmp")" -ne 2 ]; then
    rm -f "$SERIAL_SRC.tmp"
    printf '%s%s%s\n' "$RED" "FEHLER: SerSetCustomBaudrate fehlt oder ist nicht korrekt vorhanden!" "$COLOR_RESET" >&2
    exit 1
fi

mv "$SERIAL_SRC.tmp" "$SERIAL_SRC"


# ------------------------------------------------------------
# 11c. Native Serial-Unit neu kompilieren
# ------------------------------------------------------------

printf '%s%s%s\n' "$YELLOW" "=== Linux-Serial-Unit neu kompilieren ===" "$COLOR_RESET"

if [ ! -x "$PPC_BIN" ]; then
    printf '%s%s%s\n' "$RED" "FEHLER: Nativer FPC-Compiler nicht gefunden!" "$COLOR_RESET" >&2
    exit 1
fi

if [ ! -d "$SERIAL_UNITS" ]; then
    printf '%s%s%s\n' "$RED" "FEHLER: rtl-extra-Installationsverzeichnis nicht gefunden!" "$COLOR_RESET" >&2
    exit 1
fi

# Verzeichnis der bereits kompilierten Linux-RTL
RTL_UNITS="$LAZ_DIR/fpc/lib/fpc/3.3.1/units/x86_64-linux/rtl"

if [ ! -f "$RTL_UNITS/system.ppu" ]; then
    printf '%s%s%s\n' "$RED" "FEHLER: system.ppu nicht gefunden: $RTL_UNITS" "$COLOR_RESET" >&2
    exit 1
fi

"$PPC_BIN" \
    -B \
    -Fu"$RTL_UNITS" \
    -Fu"$SERIAL_UNITS" \
    -FU"$SERIAL_UNITS" \
    -FE"$SERIAL_UNITS" \
    "$SERIAL_SRC"

if [ $? -ne 0 ]; then
    printf '%s%s%s\n' "$RED" "FEHLER: Serial-Unit konnte nicht kompiliert werden!" "$COLOR_RESET" >&2
    exit 1
fi


# ------------------------------------------------------------
# 11d. Ergebnis kontrollieren
# ------------------------------------------------------------

if [ ! -f "$SERIAL_UNITS/serial.ppu" ]; then
    printf '%s%s%s\n' "$RED" "FEHLER: serial.ppu wurde nicht erzeugt!" "$COLOR_RESET" >&2
    exit 1
fi

printf '%s%s%s\n' "$GREEN_LIGHT" "Serial-Unit erfolgreich heruntergeladen und installiert." "$COLOR_RESET"



# ============================================================
# 12. Cross-Compiler ppcrossxtensa + RTL (xtensa-freertos, lx106) bauen
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== Cross-Compiler ppcrossxtensa und RTL (xtensa-freertos / lx106) bauen ===" "$COLOR_RESET"


NATIVE_PPC="$FPC_LIB/ppcx64"
XTENSA_BUILD_PPC="$FPC_SRC/compiler/ppcxtensa"

# Verhindert, dass OPT/FPCOPT/CROSSOPT (z. B. -Cplx106) den Host-Compiler ppcx64 stört
unset OPT FPCOPT CROSSOPT || true

printf '%s%s%s\n' "$YELLOW" "=== Cross-Compiler (ppcxtensa) bauen ===" "$COLOR_RESET"
if [ -d "$FPC_SRC/.git" ]; then
    git -C "$FPC_SRC" checkout -- compiler/xtensa
fi
rm -rf "$FPC_SRC/compiler/xtensa/units" "$FPC_SRC/compiler/xtensa/bin"

env -i PATH="$PATH" HOME="$HOME" \
    make -C "$FPC_SRC/compiler" xtensa \
    FPC="$NATIVE_PPC" \
    PP="$NATIVE_PPC" \
    -j"$JOBS"

if [ ! -x "$XTENSA_BUILD_PPC" ]; then
    printf '%s%s%s\n' "$RED" "FEHLER: $XTENSA_BUILD_PPC wurde nicht erstellt." "$COLOR_RESET" >&2
    exit 1
fi

mkdir -p "$FPC_LIB"
cp "$XTENSA_BUILD_PPC" "$FPC_LIB/ppcrossxtensa"
chmod +x "$FPC_LIB/ppcrossxtensa"

printf '%s%s%s\n' "$YELLOW" "=== RTL für xtensa-freertos (lx106) mit -Cplx106 bauen & installieren ===" "$COLOR_RESET"
env -i PATH="$PATH" HOME="$HOME" \
    make -C "$FPC_SRC/rtl" clean \
    CPU_TARGET=xtensa \
    OS_TARGET=freertos \
    SUBARCH=lx106 \
    BINUTILSPREFIX=xtensa-lx106-elf- \
    FPC="$XTENSA_BUILD_PPC" \
    PP="$XTENSA_BUILD_PPC" || true

env -i PATH="$PATH" HOME="$HOME" \
    make -C "$FPC_SRC/rtl" \
    CPU_TARGET=xtensa \
    OS_TARGET=freertos \
    SUBARCH=lx106 \
    BINUTILSPREFIX=xtensa-lx106-elf- \
    OPT="-Cplx106" \
    FPC="$XTENSA_BUILD_PPC" \
    PP="$XTENSA_BUILD_PPC" \
    -j"$JOBS"

# FPCMAKE suchen
FPCMAKE_BIN=$(find \
    "$FPC_SRC/utils" \
    "$FPC_DIR" \
    -type f -name "fpcmake" -executable \
    2>/dev/null | head -n 1)

if [[ -z "$FPCMAKE_BIN" ]]; then
    echo printf '%s%s%s\n' "$RED" "FEHLER: fpcmake wurde nicht gefunden!" "$COLOR_RESET" >&2
    exit 1
fi

echo "FPCMAKE: $FPCMAKE_BIN"

env -i PATH="$FPC_DIR/bin:$PATH" HOME="$HOME" \
    make -C "$FPC_SRC/rtl" install \
    INSTALL_PREFIX="$FPC_DIR" \
    CPU_TARGET=xtensa \
    OS_TARGET=freertos \
    SUBARCH=lx106 \
    BINUTILSPREFIX=xtensa-lx106-elf- \
    OPT="-Cplx106" \
    FPC="$XTENSA_BUILD_PPC" \
    PP="$XTENSA_BUILD_PPC" \
   FPCMAKE="$FPCMAKE_BIN"


mkdir -p "$FPC_LIB"
PPC_XTENSA="$FPC_LIB/ppcrossxtensa"
cp "$XTENSA_BUILD_PPC" "$PPC_XTENSA"
chmod +x "$PPC_XTENSA"

if [ ! -x "$PPC_XTENSA" ]; then
    printf '%s%s%s\n' "$RED" "FEHLER: ppcrossxtensa wurde nicht unter $PPC_XTENSA erzeugt!" "$COLOR_RESET" >&2
    exit 1
fi

# ============================================================
# 13. FPC konfigurieren
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== FPC konfigurieren ===" "$COLOR_RESET"

#PPC_BIN="$FPC_LIB/ppcx64"

if [ ! -x "$PPC_BIN" ]; then
    printf '%s%s%s\n' "$RED" "FEHLER: Installierter ppcx64 nicht gefunden!" "$COLOR_RESET" >&2
    exit 1
fi

FPC_VER=$("$PPC_BIN" -iV)

if [ "$FPC_VER" != "$FPC_VERSION" ]; then
    printf '%s%s%s\n' "$RED" "FEHLER: Falsche FPC-Version: $FPC_VER" "$COLOR_RESET" >&2
    exit 1
fi

export FPC_DIR
export FPC="$PPC_BIN"
export FPCDIR="$FPC_LIB"
#export PATH="$FPC_DIR/bin:$FPC_LIB:$XTENSA_BIN_DIR:$PATH"

FPCMKCFG="$FPC_DIR/bin/fpcmkcfg"

if [ ! -x "$FPCMKCFG" ]; then
    FPCMKCFG=$(find "$FPC_DIR" -type f \
        -name "fpcmkcfg" -executable | head -n 1)
fi

if [ -z "$FPCMKCFG" ] || [ ! -x "$FPCMKCFG" ]; then
    printf '%s%s%s\n' "$RED" "FEHLER: fpcmkcfg nicht gefunden!" "$COLOR_RESET" >&2
    exit 1
fi

mkdir -p "$FPC_DIR/lib/fpc/etc"

"$FPCMKCFG" \
    -d basepath="$FPC_LIB" \
    -o "$FPC_DIR/lib/fpc/etc/fpc.cfg"

FPC_STARTER="$FPC_DIR/bin/fpc"
# Verzeichnis des nativen FPC-Compilers in PATH aufnehmen
export PATH="$FPC_LIB:$FPC_DIR/bin:$PATH"
FPC_STARTER_VER=$("$FPC_STARTER" -iV)

if [ "$FPC_STARTER_VER" != "$FPC_VERSION" ]; then
    printf '%s%s%s\n' "$RED" "FEHLER: FPC-Programmstarter funktioniert nicht!" "$COLOR_RESET" >&2
    exit 1
fi

printf '%s' "$GREEN_LIGHT"
echo "FPC-Version:     $FPC_VER"
echo "FPC-Compiler:    $PPC_BIN"
echo "Xtensa-Compiler: $PPC_XTENSA"
echo "FPC-Starter:     $FPC_STARTER"
echo "FPC-Konfiguration erfolgreich!"
printf '%s\n' "$COLOR_RESET"

# ============================================================
# 14. Lazarus herunterladen
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== Lazarus herunterladen ===" "$COLOR_RESET"

git clone \
    --shallow-since="$SHALLOW_SINCE" \
    --single-branch \
    --branch main \
    https://gitlab.com/freepascal.org/lazarus/lazarus.git \
    "$LAZARUS_DIR"

cd "$LAZARUS_DIR"

LAZ_COMMIT=$(git rev-list -n 1 \
    --before="$SNAPSHOT_DATE" main)

if [ -z "$LAZ_COMMIT" ]; then
    printf '%s%s%s\n' "$RED" "FEHLER: Lazarus-Commit nicht gefunden!" "$COLOR_RESET" >&2
    exit 1
fi

git checkout "$LAZ_COMMIT"

echo "Lazarus Commit:"
git log -1 --format="%H%n%ci"

# ============================================================
# 15. Lazarus mit FPC 3.3.1 bauen
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== Lazarus kompilieren ===" "$COLOR_RESET"

export PATH="$FPC_DIR/bin:$FPC_LIB:$XTENSA_BIN_DIR:$PATH"
export FPC="$PPC_BIN"
export FPCDIR="$FPC_LIB"

cd "$LAZARUS_DIR"

make clean

make bigide \
    -j1 \
    PP="$PPC_BIN"


# ============================================================
# 16. IDE Search Panel herunterladen
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== IDE Search Panel herunterladen ===" "$COLOR_RESET"

COMPONENTS_DIR="$LAZARUS_DIR/components"
PACKAGE_DIR="$COMPONENTS_DIR/laz_idesearchpanel"

ZIP_URL="https://github.com/theo222/laz_idesearchpanel/archive/refs/heads/main.zip"

TMP_DIR=$(mktemp -d) || exit 1

# ZIP-Archiv herunterladen
if ! curl -fL "$ZIP_URL" -o "$TMP_DIR/laz_idesearchpanel.zip"; then
    printf '%s%s%s\n' "$RED" "Fehler beim Herunterladen des IDE Search Panels!" "$COLOR_RESET" >&2
    rm -rf "$TMP_DIR"
    exit 1
fi

# ZIP-Archiv entpacken
if ! unzip -q "$TMP_DIR/laz_idesearchpanel.zip" -d "$TMP_DIR"; then
    printf '%s%s%s\n' "$RED" "Fehler beim Entpacken!" "$COLOR_RESET" >&2
    rm -rf "$TMP_DIR"
    exit 1
fi

# Vorhandenes Verzeichnis ersetzen
if [[ -d "$PACKAGE_DIR" ]]; then
    rm -rf "$PACKAGE_DIR"
fi

# Paket kopieren
if [[ -d "$TMP_DIR/laz_idesearchpanel-main" ]]; then
    mv "$TMP_DIR/laz_idesearchpanel-main" "$PACKAGE_DIR"
else
    printf '%s%s%s\n' "$RED"  "Fehler: Paketverzeichnis im ZIP nicht gefunden!" "$COLOR_RESET" >&2
    rm -rf "$TMP_DIR"
    exit 1
fi

trap - EXIT
rm -rf "$TMP_DIR"

printf '%s' "$GREEN_LIGHT"
echo "IDE Search Panel erfolgreich heruntergeladen."
echo "Installationsverzeichnis: $PACKAGE_DIR"
printf '%s\n' "$COLOR_RESET"



# ============================================================
# 17. GitWizard herunterladen
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== GitWizard herunterladen ===" "$COLOR_RESET"

COMPONENTS_DIR="$LAZARUS_DIR/components"
PACKAGE_DIR="$COMPONENTS_DIR/gitwizard"

ZIP_URL="https://github.com/wennerer/Gitwizard/archive/refs/heads/main.zip"

TMP_DIR=$(mktemp -d) || exit 1
trap 'rm -rf "$TMP_DIR"' EXIT

# Download
if ! curl -fL "$ZIP_URL" -o "$TMP_DIR/gitwizard.zip"; then
     printf '%s%s%s\n' "$RED" "Fehler beim Herunterladen von GitWizard!" "$COLOR_RESET" >&2
    exit 1
fi

# Entpacken
if ! unzip -q "$TMP_DIR/gitwizard.zip" -d "$TMP_DIR"; then
     printf '%s%s%s\n' "$RED" "Fehler beim Entpacken von GitWizard!" "$COLOR_RESET" >&2
    exit 1
fi

# Prüfen, ob das Paket vorhanden ist
if [[ ! -d "$TMP_DIR/Gitwizard-main" ]]; then
    printf '%s%s%s\n' "$RED" "Fehler: Paketverzeichnis im ZIP nicht gefunden!" "$COLOR_RESET" >&2
    exit 1
fi

# Vorhandenes Verzeichnis ersetzen
rm -rf "$PACKAGE_DIR"

# Paket verschieben
if ! mv "$TMP_DIR/Gitwizard-main" "$PACKAGE_DIR"; then
    printf '%s%s%s\n' "$RED" "Fehler beim Installieren der GitWizard-Dateien!" "$COLOR_RESET"
    exit 1
fi


trap - EXIT
rm -rf "$TMP_DIR"

printf '%s' "$GREEN_LIGHT"
echo "GitWizard erfolgreich heruntergeladen."
echo "Installationsverzeichnis: $PACKAGE_DIR"
printf '%s\n' "$COLOR_RESET"




# ============================================================
# 18. Package laz_to_esp8266 herunterladen
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== Package laz_to_esp8266 herunterladen ===" "$COLOR_RESET"

COMPONENTS_DIR="$LAZARUS_DIR/components"
PACKAGE_DIR="$COMPONENTS_DIR/laz_to_esp8266"

ZIP_URL="https://github.com/wennerer/ESP8266_using_Lazarus/archive/refs/heads/main.zip"

TMP_DIR=$(mktemp -d) || exit 1
trap 'rm -rf "$TMP_DIR"' EXIT

# Download
if ! curl -fL "$ZIP_URL" -o "$TMP_DIR/repository.zip"; then
     printf '%s%s%s\n' "$RED" "Fehler beim Herunterladen von laz_to_esp8266!" "$COLOR_RESET" >&2
    exit 1
fi

# Entpacken
if ! unzip -q "$TMP_DIR/repository.zip" -d "$TMP_DIR"; then
    printf '%s%s%s\n' "$RED" "Fehler beim Entpacken von laz_to_esp8266!" "$COLOR_RESET" >&2
    exit 1
fi

# Prüfen, ob das Package vorhanden ist
SOURCE_DIR="$TMP_DIR/ESP8266_using_Lazarus-main/laz_to_esp8266"

if [[ ! -d "$SOURCE_DIR" ]]; then
    printf '%s%s%s\n' "$RED" "Fehler: Packageverzeichnis im Repository nicht gefunden!" "$COLOR_RESET" >&2
    exit 1
fi

# Vorhandenes Verzeichnis ersetzen
rm -rf "$PACKAGE_DIR"

# Package kopieren
if ! cp -a "$SOURCE_DIR" "$PACKAGE_DIR"; then
    printf '%s%s%s\n' "$RED" "Fehler beim Installieren der laz_to_esp8266-Dateien!" "$COLOR_RESET" >&2
    exit 1
fi

printf '%s' "$GREEN_LIGHT"
echo "laz_to_esp8266 erfolgreich heruntergeladen."
echo "Installationsverzeichnis: $PACKAGE_DIR"
printf '%s\n' "$COLOR_RESET"

# ============================================================
# 19. AnchorDocking und diverse Packages registrieren
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== AnchorDocking und Search Panel registrieren ===" "$COLOR_RESET"

cd "$LAZARUS_DIR" || exit 1

ANCHOR="$LAZARUS_DIR/components/anchordocking"
DOCKED="$LAZARUS_DIR/components/dockedformeditor"
SEARCHPANEL="$LAZARUS_DIR/components/laz_idesearchpanel"
GITWIZARD="$LAZARUS_DIR/components/gitwizard"
LAZTOESP8266="$LAZARUS_DIR/components/laz_to_esp8266"

for PKG in \
    "$ANCHOR/anchordocking.lpk" \
    "$ANCHOR/design/anchordockingdsgn.lpk" \
    "$DOCKED/dockedformeditor.lpk" \
    "$SEARCHPANEL/idesearchpanelp.lpk"\
    "$GITWIZARD/laz_gitwizard.lpk"\
    "$LAZTOESP8266/laz_to_esp8266.lpk"
do
    if [[ ! -f "$PKG" ]]; then
        printf '%s%s%s\n' "$RED" "FEHLER: Paket nicht gefunden: $PKG" "$COLOR_RESET" >&2
        exit 1
    fi

    printf '%s\n' "Registriere: $PKG"

    ./lazbuild \
        --pcp="$CONFIG_DIR" \
        --compiler="$PPC_BIN" \
        --add-package "$PKG" || exit 1
done



# ============================================================
# 20. Lazarus IDE mit den registrierten Packages neu bauen
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== Lazarus IDE neu bauen ===" "$COLOR_RESET"

./lazbuild \
    --pcp="$CONFIG_DIR" \
    --compiler="$PPC_BIN" \
    --build-ide="-dKeepInstalledPackages"

# AnchorDocking-Einstellungen erstellen

cat > "$CONFIG_DIR/anchordockingoptions.xml" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<CONFIG>
  <MainConfig ShowHeaders="True" AllowDocking="True"/>
  <EnableAnchorDock Value="True"/>
  <DoneAskUserEnableAnchorDock Value="True"/>
</CONFIG>
EOF

# ============================================================
# 21. Python Anforderungen installieren
# ============================================================
printf '%s%s%s\n' "$YELLOW" "=== Python Anforderungen installieren ===" "$COLOR_RESET"

VENV_DIR="$LAZ_DIR/venv"
REQ_FILE="$LAZ_DIR/ESP8266_RTOS_SDK/requirements.txt"

rm -rf "$VENV_DIR"
python3 -m venv "$VENV_DIR"
"$VENV_DIR/bin/pip" install --upgrade pip
"$VENV_DIR/bin/pip" install -r "$REQ_FILE"
#Symlink anlegen
if [ ! -e "$VENV_DIR/bin/python" ] && [ -e "$VENV_DIR/bin/python3" ]; then
    ln -sf python3 "$VENV_DIR/bin/python"
fi
mkdir -p "$HOME/.local/bin"
ln -sf "$VENV_DIR/bin/python" "$HOME/.local/bin/python"
export PATH="$VENV_DIR/bin:$HOME/.local/bin:$PATH"


# ============================================================
# 21a. Setuptools-Version für ESP8266 RTOS SDK festlegen
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== Setuptools installieren ===" "$COLOR_RESET"

"$LAZ_DIR/venv/bin/python" -m pip install --upgrade pip

"$LAZ_DIR/venv/bin/python" -m pip install \
    --force-reinstall "setuptools==80.9.0"

if ! "$LAZ_DIR/venv/bin/python" -c "import pkg_resources"; then
    printf '%s%s%s\n' "$RED" "FEHLER: pkg_resources fehlt!" "$COLOR_RESET"
    exit 1
fi

"$LAZ_DIR/venv/bin/python" -m pip install \
    -r "$LAZ_DIR/ESP8266_RTOS_SDK/requirements.txt"

# ============================================================
# 22. Startskript erstellen
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== 16. Startskript erstellen ===" "$COLOR_RESET"

cat > "$LAZ_DIR/start_lazarus.sh" <<EOF
#!/bin/bash



# ------------------------------------------------------------
# Umgebungsvariablen
# ------------------------------------------------------------

export LAZ_DIR="$LAZ_DIR"


# Xtensa-Toolchain und Python-Umgebung
export PATH="\$LAZ_DIR/venv/bin:\$HOME/.local/bin:\$LAZ_DIR/fpc/bin:\$LAZ_DIR/fpc/lib/fpc/3.3.1:\$XTENSA_BIN_DIR:\$PATH"


# ESP8266 RTOS SDK
export IDF_PATH="\$LAZ_DIR/ESP8266_RTOS_SDK"

# ------------------------------------------------------------
# Lazarus starten
# ------------------------------------------------------------

exec "\$LAZ_DIR/lazarus/startlazarus" \\
    --pcp="\$LAZ_DIR/config_lazarus" "\$@"

EOF

chmod +x "$LAZ_DIR/start_lazarus.sh"



# ============================================================
# 23. Desktop-Starter
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== 17. Desktop-Starter erstellen ===" "$COLOR_RESET"

APPLICATION_DIR="$HOME/.local/share/applications"
mkdir -p "$APPLICATION_DIR"

APPLICATION_FILE="$APPLICATION_DIR/lazarusesp.desktop"

cat > "$APPLICATION_FILE" <<EOF
[Desktop Entry]
Version=1.0
Name=ESP8266 using Lazarus
Comment=Lazarus IDE mit FPC 3.3.1, Xtensa-LX106 und AnchorDocking
Exec="$LAZ_DIR/start_lazarus.sh"
Icon=$LAZ_DIR/lazarus/images/general_purpose/Chip_01_64.png
Terminal=false
Type=Application
Categories=Development;IDE;
StartupNotify=true
EOF

chmod 755 "$APPLICATION_FILE"

if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$APPLICATION_DIR"
fi

# Desktop-Verzeichnis ermitteln
DESKTOP_DIR=$(xdg-user-dir DESKTOP 2>/dev/null || true)

if [[ -n "$DESKTOP_DIR" && -d "$DESKTOP_DIR" ]]; then

    DESKTOP_FILE="$DESKTOP_DIR/lazarusesp.desktop"

    cp "$APPLICATION_FILE" "$DESKTOP_FILE"
    chmod 755 "$DESKTOP_FILE"

    # Starter als vertrauenswürdig markieren
    if command -v gio >/dev/null 2>&1; then
        gio set "$DESKTOP_FILE" metadata::trusted true
    fi

    printf '%s\n'printf '%s%s%s\n' "$GREEN_LIGHT" "Desktop-Starter wurde erstellt: $DESKTOP_FILE" "$COLOR_RESET"
fi



# ============================================================
# 24. In FPC.CFG, ppcrossxtensa und Lazarus einrichten
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== in FPC.CFG und Xtensa-Compiler einrichten ===" "$COLOR_RESET"

LOCAL_CFG="$FPC_DIR/lib/fpc/etc/fpc.cfg"
XTENSA_UNITS="$FPC_LIB/units/xtensa-freertos"
PPC_XTENSA="$FPC_LIB/ppcrossxtensa"
GCC_LIB_DIR=$(ls -d "$XTENSA_BIN_DIR/../lib/gcc/xtensa-lx106-elf/"* 2>/dev/null | sort -V | tail -n 1)

mkdir -p "$(dirname "$LOCAL_CFG")" "$FPC_LIB/etc" "$FPC_DIR/bin"

# ------------------------------------------------------------
# 24a. ESP8266 Pascal Units eintragen
# ------------------------------------------------------------

ESP8266_UNITS="-Fu$LAZ_DIR/cross/units"

if ! grep -Fqx "$ESP8266_UNITS" "$LOCAL_CFG" 2>/dev/null; then
    if grep -q '^# searchpath for fppkg user-specific packages$' "$LOCAL_CFG"; then
        awk -v path="$ESP8266_UNITS" '
            {
                print
            }
            /^# searchpath for fppkg user-specific packages$/ {
                print path
            }
        ' "$LOCAL_CFG" > "$LOCAL_CFG.tmp" || exit 1

        mv "$LOCAL_CFG.tmp" "$LOCAL_CFG" || exit 1
    else
        printf '%s%s%s\n' "$RED" "FEHLER: Einfügeposition in fpc.cfg nicht gefunden!" "$COLOR_RESET" >&2
        exit 1
    fi
fi

# ------------------------------------------------------------
# 24b. Xtensa-Crosscompiler einrichten
# ------------------------------------------------------------

if [ -x "$PPC_XTENSA" ]; then
    ln -sf "$PPC_XTENSA" "$FPC_DIR/bin/ppcrossxtensa"
fi

if ! grep -q "# begin local xtensa-freertos" "$LOCAL_CFG" 2>/dev/null; then
    cat >> "$LOCAL_CFG" <<EOF

# begin local xtensa-freertos
#IFDEF FPC_CROSSCOMPILING
#IFDEF FREERTOS
#IFDEF CPUXTENSA
-FD$XTENSA_BIN_DIR
-XPxtensa-lx106-elf-
-Wpesp8266
-WP3.4
-Xd
-Ff$SDK_DIR
-Fl$SDK_DIR/components/esp8266/ld
-Fl$XTENSA_BIN_DIR/../xtensa-lx106-elf/lib
EOF
    if [ -n "$GCC_LIB_DIR" ]; then
        echo "-Fl$GCC_LIB_DIR" >> "$LOCAL_CFG"
    fi
    cat >> "$LOCAL_CFG" <<EOF
-Fu$XTENSA_UNITS/rtl
#ENDIF CPUXTENSA
#ENDIF FREERTOS
#ENDIF FPC_CROSSCOMPILING
# end local xtensa-freertos
EOF
fi

# ------------------------------------------------------------
# 24c. FPC-Konfigurationsdateien verknüpfen
# ------------------------------------------------------------

ln -sf "$LOCAL_CFG" "$FPC_LIB/fpc.cfg"
ln -sf "$LOCAL_CFG" "$FPC_LIB/etc/fpc.cfg"
ln -sf "$LOCAL_CFG" "$FPC_DIR/bin/fpc.cfg"


# ============================================================
# 25. Lazarus einrichten projectoptions.xml
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== Projektoptionen erstellen ===" "$COLOR_RESET"

mkdir -p "$CONFIG_DIR"

cat <<EOF > "$CONFIG_DIR/projectoptions.xml"
<?xml version="1.0" encoding="UTF-8"?>
<CONFIG>
<ProjectOptions>
<Version Value="12"/>
<General>
  <Flags>
    <MainUnitHasCreateFormStatements Value="False"/>
    <MainUnitHasTitleStatement Value="False"/>
    <MainUnitHasScaledStatement Value="False"/>
  </Flags>
  <SessionStorage Value="InProjectDir"/>
  <Title Value="project1"/>
  <UseAppBundle Value="False"/>
  <ResourceType Value="res"/>
</General>
<BuildModes>
  <Item Name="ESP8266" Default="True"/>
</BuildModes>
<PublishOptions>
  <Version Value="2"/>
  <UseFileFilters Value="True"/>
</PublishOptions>
<RunParams>
  <FormatVersion Value="2"/>
</RunParams>
<Units>
  <Unit>
    <Filename Value="project1.lpr"/>
    <IsPartOfProject Value="True"/>
  </Unit>
</Units>
</ProjectOptions>
<CompilerOptions>
<Version Value="11"/>
<Target>
  <Filename Value="project1"/>
</Target>
<SearchPaths>
  <IncludeFiles Value="\$(ProjOutDir)"/>
  <UnitOutputDirectory Value="lib/\$(TargetCPU)-\$(TargetOS)"/>
</SearchPaths>
<CodeGeneration>
  <TargetProcessor Value="lx106"/>
  <TargetCPU Value="xtensa"/>
  <TargetOS Value="freertos"/>
</CodeGeneration>
<Linking>
  <Debugging>
    <GenerateDebugInfo Value="False"/>
    <RunWithoutDebug Value="True"/>
    <UseLineInfoUnit Value="False"/>
  </Debugging>
</Linking>
<Other>
  <CustomOptions Value="-Cn"/>
  <CompilerPath Value="ppcrossxtensa"/>
  <ExecuteAfter>
    <Command Value="bash $LAZ_DIR/cross/defaults/flashcommand.sh &quot;\$(ProjPath)&quot; &quot;/dev/ttyUSB0&quot; &quot;\$(LAZ_DIR)&quot;"/>
    <CompileReasons Build="False" Run="False"/>
  </ExecuteAfter>
</Other>
</CompilerOptions>
<Debugging>
<Exceptions>
  <Item>
    <Name Value="EAbort"/>
  </Item>
  <Item>
    <Name Value="ECodetoolError"/>
  </Item>
  <Item>
    <Name Value="EFOpenError"/>
  </Item>
</Exceptions>
</Debugging>
</CONFIG>
EOF


# ============================================================
# 26. ESP8266 Dateien aus GitHub übernehmen
# ============================================================

repo_url="https://github.com/wennerer/ESP8266_using_Lazarus.git"
tmp_dir="$(mktemp -d)" || exit 1

trap 'rm -rf "$tmp_dir"' EXIT

printf '%s%s%s\n' "$YELLOW" "=== ESP8266 Dateien aus GitHub herunterladen ===" "$COLOR_RESET"

# Repository einmalig herunterladen
git clone --filter=blob:none --no-checkout --depth 1 \
    "$repo_url" "$tmp_dir" || exit 1

git -C "$tmp_dir" sparse-checkout init --cone || exit 1


# ============================================================
# 27. ESP8266 Pascal Units kopieren
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== ESP8266 Pascal Units kopieren ===" "$COLOR_RESET"

git -C "$tmp_dir" sparse-checkout set cross/units || exit 1
git -C "$tmp_dir" checkout main || exit 1

mkdir -p "$LAZ_DIR/cross" || exit 1

rm -rf "$LAZ_DIR/cross/units"

cp -a "$tmp_dir/cross/units" "$LAZ_DIR/cross/" || exit 1

printf '%s%s%s\n' "$GREEN_LIGHT"  "ESP8266 Pascal Units erfolgreich kopiert." "$COLOR_RESET"


# ============================================================
# 28. ESP8266 defaults kopieren
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== ESP8266 defaults kopieren ===" "$COLOR_RESET"

git -C "$tmp_dir" sparse-checkout set cross/defaults || exit 1

mkdir -p "$LAZ_DIR/cross" || exit 1

rm -rf "$LAZ_DIR/cross/defaults"

cp -a "$tmp_dir/cross/defaults" "$LAZ_DIR/cross/" || exit 1

printf '%s%s%s\n' "$GREEN_LIGHT"  "ESP8266 defaults erfolgreich kopiert." "$COLOR_RESET"


# ============================================================
# 29. ESP8266 DemoProjects kopieren
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== ESP8266 DemoProjects kopieren ===" "$COLOR_RESET"

git -C "$tmp_dir" sparse-checkout set DemoProjects || exit 1
git -C "$tmp_dir" checkout main || exit 1

mkdir -p "$LAZ_DIR/DemoProjects" || exit 1

rm -rf "$LAZ_DIR/DemoProjects"

cp -a "$tmp_dir/DemoProjects" "$LAZ_DIR/" || exit 1

printf '%s%s%s\n' "$GREEN_LIGHT" "ESP8266 DemoProjects erfolgreich kopiert." "$COLOR_RESET"



# ============================================================
# 30. projectdescriptortypes.pas übernehmen
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== Vorlage erzeugen und registrieren ===" "$COLOR_RESET"

SOURCE_URL="https://raw.githubusercontent.com/wennerer/ESP8266_using_Lazarus/main/ide/projectdescriptortypes.pas"
TARGET="$LAZ_DIR/lazarus/ide/projectdescriptortypes.pas"
TEMP_FILE="${TARGET}.download"

# Zielverzeichnis prüfen
if [[ ! -d "$LAZ_DIR/lazarus/ide" ]]; then
    printf '%s%s%s\n' "$RED" "FEHLER: Lazarus-IDE-Verzeichnis nicht gefunden!" "$COLOR_RESET" >&2
    exit 1
fi

# Quelldatei herunterladen
if ! curl -fL --retry 3 "$SOURCE_URL" -o "$TEMP_FILE"; then
    printf '%s%s%s\n' "$RED" "FEHLER: Download der Quelldatei fehlgeschlagen!" "$COLOR_RESET" >&2
    rm -f "$TEMP_FILE"
    exit 1
fi

# Prüfen, ob die erwartete ESP8266-Klasse enthalten ist
if ! grep -q 'TSimpleESP8266ProgrammDescriptor' "$TEMP_FILE"; then
    printf '%s%s%s\n' "$RED" "FEHLER: Die heruntergeladene Datei enthält nicht den ESP8266-Deskriptor!" "$COLOR_RESET" >&2
    rm -f "$TEMP_FILE"
    exit 1
fi

# Vorhandene Datei sichern
if [[ -f "$TARGET" ]]; then
    BACKUP="${TARGET}.backup_$(date +%Y%m%d_%H%M%S)"
    cp -a "$TARGET" "$BACKUP" || exit 1
    echo "Sicherung erstellt: $BACKUP"
fi

# Neue Datei übernehmen
if mv "$TEMP_FILE" "$TARGET"; then
    echo "ESP8266-Projektdeskriptor erfolgreich installiert."
else
    printf '%s%s%s\n' "$RED" "FEHLER: Datei konnte nicht ersetzt werden!" "$COLOR_RESET" >&2
    rm -f "$TEMP_FILE"
    exit 1
fi


# ============================================================
# 31. ESP8266-Projektdeskriptor in main.pp registrieren
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== ESP8266-Projektdeskriptor registrieren ===" "$COLOR_RESET"

MAIN_FILE="$LAZ_DIR/lazarus/ide/main.pp"
REGISTER_LINE="RegisterProjectDescriptor(TSimpleESP8266ProgrammDescriptor.Create);"
ANCHOR_LINE="LazProjectDescriptors:=TLazProjectDescriptors.Create;"

if [[ ! -f "$MAIN_FILE" ]]; then
    printf '%s%s%s\n' "$RED" "FEHLER: main.pp nicht gefunden!" "$COLOR_RESET" >&2
    exit 1
fi

if grep -Fq "$REGISTER_LINE" "$MAIN_FILE"; then
    echo "ESP8266-Projektdeskriptor ist bereits registriert."
else
    if grep -Fq "$ANCHOR_LINE" "$MAIN_FILE"; then
        sed -i "/$(printf '%s' "$ANCHOR_LINE" | sed 's/[][\/.^$*]/\\&/g')/a\\
  $REGISTER_LINE
" "$MAIN_FILE"

        echo "ESP8266-Projektdeskriptor wurde registriert."
    else
        printf '%s%s%s\n' "$RED" "FEHLER: Einfügeposition in main.pp nicht gefunden!" "$COLOR_RESET" >&2
        exit 1
    fi
fi

# ============================================================
# 32. environmentoptions.xml downloaden
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== ESP8266-Startvorlage und IDE-Coolbar konfigurieren ===" "$COLOR_RESET"
printf '%s%s%s\n' "$YELLOW" "=== Lazarus-Desktop-Konfiguration installieren ===" "$COLOR_RESET"

CONFIG_DIR="$LAZ_DIR/config_lazarus"
CONFIG="$CONFIG_DIR/environmentoptions.xml"
CONFIG_URL="https://raw.githubusercontent.com/wennerer/ESP8266_using_Lazarus/main/ide/environmentoptions.xml"

# Konfigurationsverzeichnis anlegen
mkdir -p "$CONFIG_DIR" || exit 1

# Vorhandene Konfiguration sichern
if [[ -f "$CONFIG" ]]; then
    cp "$CONFIG" "$CONFIG.backup_$(date +%Y%m%d_%H%M%S)" || exit 1
fi

# XML herunterladen
if curl -fL "$CONFIG_URL" -o "$CONFIG.tmp"; then
    mv "$CONFIG.tmp" "$CONFIG"
    printf '%s\n' "Lazarus-Desktop-Konfiguration erfolgreich installiert."
else
    rm -f "$CONFIG.tmp"
    printf '%s%s%s\n' "$RED" "Fehler beim Herunterladen der Lazarus-Konfiguration!" "$COLOR_RESET" >&2
    exit 1
fi

# ============================================================
# 33. Lazarus-Verzeichnisse in environmentoptions.xml eintragen
# ============================================================

# LAZ_DIR ohne abschließenden Slash
LAZ_DIR="${LAZ_DIR%/}"

# Pfade für XML vorbereiten
XML_BLOCK=$(cat <<EOF
    <CompilerFilename Value="$LAZ_DIR/fpc/lib/fpc/3.3.1/ppcx64"/>
    <LazarusDirectory Value="../lazarus">
      <History Count="1">
        <Item1 Value="$LAZ_DIR/lazarus/"/>
      </History>
    </LazarusDirectory>
    <FPCSourceDirectory Value="$LAZ_DIR/fpcsrc"/>
    <MakeFilename>
      <History Count="1">
        <Item1 Value="/usr/bin/make"/>
      </History>
    </MakeFilename>
EOF
)

# XML-Block nach </FormEditor> einfügen
awk -v block="$XML_BLOCK" '
    /<\/FormEditor>/ {
        print
        print block
        next
    }
    { print }
' "$CONFIG" > "$CONFIG.tmp" || exit 1

mv "$CONFIG.tmp" "$CONFIG" || exit 1

printf '%s%s%s\n' "$GREEN_LIGHT"   "Pfade in environmentoptions.xml erfolgreich eingetragen." "$COLOR_RESET"



# ============================================================
# 34. dockedformeditoroptions.xml downloaden
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== dockedformeditor aktivieren ===" "$COLOR_RESET"

CONFIG_DIR="$LAZ_DIR/config_lazarus"
CONFIG="$CONFIG_DIR/dockedformeditoroptions.xml"
CONFIG_URL="https://raw.githubusercontent.com/wennerer/ESP8266_using_Lazarus/refs/heads/main/ide/dockedformeditoroptions.xml"

# Konfigurationsverzeichnis anlegen
mkdir -p "$CONFIG_DIR" || exit 1

# Vorhandene Konfiguration sichern
if [[ -f "$CONFIG" ]]; then
    cp "$CONFIG" "$CONFIG.backup_$(date +%Y%m%d_%H%M%S)" || exit 1
fi

# XML herunterladen
if curl -fL "$CONFIG_URL" -o "$CONFIG.tmp"; then
    mv "$CONFIG.tmp" "$CONFIG"
    printf '%s\n' "Lazarus-Desktop-Konfiguration erfolgreich installiert."
else
    rm -f "$CONFIG.tmp"
    printf '%s%s%s\n' "$RED" "Fehler beim Herunterladen der Lazarus-Konfiguration!" "$COLOR_RESET" >&2
    exit 1
fi


# ============================================================
# 35. Lazarus einrichten Editoroptions.xml erstellen
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== Editor-Einstellungen konfigurieren ===" "$COLOR_RESET"

CONFIG="$LAZ_DIR/config_lazarus/editoroptions.xml"

# Sicherung anlegen, falls Datei bereits existiert
if [[ -f "$CONFIG" ]]; then
    cp "$CONFIG" "$CONFIG.backup_$(date +%Y%m%d_%H%M%S)"
fi

cat <<'EOF' > "$CONFIG"
<?xml version="1.0" encoding="UTF-8"?>
<CONFIG>
  <EditorOptions Version="13">
    <Misc TabFontSize="10">
      <ScrollOnEditLeftOptions KeepBorderDistance="2" KeepBorderDistancePercent="0" ScrollExtraColumns="5" ScrollExtraPercent="20" ScrollExtraMax="10"/>
      <ScrollOnEditRightOptions KeepBorderDistance="0" KeepBorderDistancePercent="0" ScrollExtraColumns="10" ScrollExtraPercent="30" ScrollExtraMax="25"/>
    </Misc>
    <Display DoNotWarnForFont="DejaVu Sans Mono"/>
    <KeyMapping>
      <default>
        <Version Value="6"/>
      </default>
    </KeyMapping>
    <Mouse>
      <Default Version="1"/>
    </Mouse>
    <Color Version="13">
      <LangDisassembler_Window Version="13">
        <SchemeDefault>
          <ahaMouseLink FrameColor="clBlue" Style=""/>
        </SchemeDefault>
        <SchemeDelphi>
          <ahaMouseLink FrameColor="clBlue" Style=""/>
        </SchemeDelphi>
      </LangDisassembler_Window>
    </Color>
    <CodeFolding UseMarkupOutline="True"/>
  </EditorOptions>
</CONFIG>
EOF

# ============================================================
# 36. Menüeinträge in Lazarus anpassen
# ============================================================

printf '%s%s%s\n' "$YELLOW" "=== Lazarus-Beschriftungen anpassen ===" "$COLOR_RESET"

LAZ_STRINGS="$LAZ_DIR/lazarus/ide/lazarusidestrconsts.pas"

if [[ ! -f "$LAZ_STRINGS" ]]; then
    printf '%s%s%s\n' "$RED" "Fehler: $LAZ_STRINGS nicht gefunden!" "$COLOR_RESET" >&2
    exit 1
fi

# Sicherheitskopie anlegen
cp "$LAZ_STRINGS" "$LAZ_STRINGS.backup"

# Resourcestrings ändern
sed -i \
    -e "s/lisCompile = 'Compile';/lisCompile = 'Compile and Flash';/" \
    -e "s/lisBuild = 'Build';/lisBuild = 'Only Compile';/" \
    "$LAZ_STRINGS"

printf '%s%s%s\n' "$GREEN_LIGHT"  "Beschriftungen wurden angepasst." "$COLOR_RESET"


# ============================================================
# 37. Lazarus nach ESP8266-Anpassungen neu kompilieren
# ============================================================

 printf '%s%s%s\n' "$YELLOW" "=== Lazarus neu kompilieren ===" "$COLOR_RESET"

cd "$LAZ_DIR/lazarus" || exit 1

./lazbuild \
    --pcp="$CONFIG_DIR" \
    --compiler="$PPC_BIN" \
    --build-ide="-dKeepInstalledPackages"


# ============================================================
# 38. Abschluss
# ============================================================


printf '%s' "$GREEN_LIGHT"
echo
echo "================================================"
echo " Installation abgeschlossen!"
echo "================================================"
echo
echo "FPC-Version:     $FPC_VER"
echo "FPC-Compiler:    $PPC_BIN"
echo "Xtensa-Compiler: $PPC_XTENSA"
echo "Xtensa-Toolchain:$XTENSA_BIN_DIR"
echo "Lazarus:         $LAZARUS_DIR"
echo "Konfiguration:   $CONFIG_DIR"
echo
echo "FPC-Commit:      $FPC_COMMIT"
echo "Lazarus-Commit:  $LAZ_COMMIT"
echo
echo "Starten mittels:"
echo "Desktop-Starter"
echo "oder"
echo "$LAZ_DIR/start_lazarus.sh"
printf '%s\n' "$COLOR_RESET"
