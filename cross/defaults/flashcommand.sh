
#!/bin/bash

#Flashaufruf in Lazarus:
#bash /home/user/Programme/ESP8266_using_Lazarus/cross/defaults/flashcommand.sh "$(ProjPath)"  

if [[ -z "$1" ]]; then
    echo "Error: No ProjPath has been passed!"
    exit 1
fi

PORT="${2:-/dev/ttyUSB0}"

if [[ ! -c "$PORT" ]]; then
    echo "Error: Serial port $PORT not found!"
    exit 1
fi


Project_Path="$1"
Project_Path="${Project_Path%/*}"
LAZ_DIR="$HOME/Programme/ESP8266_using_Lazarus"
IDF_PATH="$LAZ_DIR/ESP8266_RTOS_SDK"

export IDF_PATH
export PATH="$LAZ_DIR/venv/bin:$HOME/.local/bin:$PATH"

cd "$Project_Path/espconfig" || exit 1

# Prüfen, ob der erste ESP-IDF-Build bereits vorbereitet wurde
if [[ ! -f "main/CMakeLists.txt" ]]; then
    echo "Error: main/CMakeLists.txt has not yet been generated."
    echo "Please create the required libraries first!"
    exit 1
fi

"$LAZ_DIR/venv/bin/python" -u \
    "$IDF_PATH/tools/idf.py" \
    -p "$PORT" \
    -v \
    flash

RC=$?
echo
if [[ $RC -eq 0 ]]; then
    echo "Flashing completed successfully."
else
    echo "Error during flashing! Exit code: $RC"
fi

exit "$RC"
