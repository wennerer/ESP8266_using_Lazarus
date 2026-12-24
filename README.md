**Please note that the repository is still under construction!**

The ESP8266_using_Lazarus repository
covers the installation and programming of an ESP8266 using Lazarus on Linux Mint. It is important to note that you only need to download the `installwizard.sh` script! To do this, simply run the following in the terminal

wget -O installwizard.sh \"https://raw.githubusercontent.com/wennerer/ESP8266_using_Lazarus/main/installwizard/installwizard.sh" 

oder

curl -L -o installwizard.sh \
"https://raw.githubusercontent.com/wennerer/ESP8266_using_Lazarus/main/installwizard/installwizard.sh"

Run the script in the terminal and enter the installation path. The wizard sets up FPC and Lazarus with an Extensa cross-compiler so that you can start programming straight away. In the script’s directory, there is a ReadMe.txt file which specifies which Linux distribution it has been tested on.
The ‘DemoProjects’ folder contains simple example projects. In the ‘help’ directory, you will find tips on installing the software in VirtualBox and brief descriptions of the demo projects, including guidance on how to use the IDE.

I found a great deal of information in the repository https://github.com/ccrause/fpc-esp-freertos/tree/master. I have taken some units from there. Please read the ReadMe file in the ‘units’ folder for details regarding the licence! The ‘installwizard.sh’ script and the ‘laz_to_esp8266’ package are licensed under the modified LGPL-2.

**Achtung das Repository befindet sich noch im Aufbau!**

Das Repository ESP8266_using_Lazarus
behandelt die Installation und Programmierung eines ESP8266 mit Lazarus unter Linux Mint. Wichtig ist das nur das Skript installwizard.sh heruntergeladen werden muss! Dazu im Terminal einfach 

wget -O installwizard.sh \"https://raw.githubusercontent.com/wennerer/ESP8266_using_Lazarus/main/installwizard/installwizard.sh" 

oder

curl -L -o installwizard.sh \
"https://raw.githubusercontent.com/wennerer/ESP8266_using_Lazarus/main/installwizard/installwizard.sh"

ausführen. Das Skript im Terminal starten und Installationspfad eingeben. Der Wizard richtet FPC und Lazarus mit einem extensa-crosscompiler ein so das sofort mit dem Programmieren begonnen werden kann. Im Verzeichnis des Skriptes befindet sich eine ReadMe.txt in der steht mit welcher Linux-Distribution er getestet wurde. 
Im Ordner DemoProjects befinden sich einfache Beispiel-Projekte. Im Verzeichnis help findet man Tipps zur Installation unter VirtualBox und kleine Beschreibungen der Demo-Projekte mit Hinweisen zur Bedienung der IDE.

Sehr viele Informationen fand ich im Repository https://github.com/ccrause/fpc-esp-freertos/tree/master . Einige Units habe ich von dort übernommen. Bitte im Ordner units die ReadMe Datei für Hinweise zur Lizens lesen! Die installwizard.sh und das Package laz_to_esp8266 stehen unter der modified LGPL-2.


![](images/esp8266usinglaz.png)

The IDE Coolbar contains the buttons ‘Erase Chip’, ‘Read Chip’, ‘Generate SDKConfig’, ‘Compile Only’, ‘Generate Build’ and ‘Flash’. The button for starting a new ESP8266 project is located at the far left of the top row. The same commands can also be found under the ‘ESP8266’ menu item.

In der IDE-Coolbar befinden sich die Buttons Chip löschen, Chip lesen, SDKConfig erzeugen, Nur kompilieren, Build erzeugen und Flashen. In der oberen Reihe ganz links sitzt der Button um ein neues ESP8266 Projekt zu starten. Die gleichen Befehle findet man auch in dem Menüpunkt ESP8266. 

![](images/coolbar.png)


Please excuse me for customising the Lazarus IDE to suit my own tastes.

Bitte entschuldigt das ich die Lazarus IDE nach meinen Geschmack gestaltet habe. 