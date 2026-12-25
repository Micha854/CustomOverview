# CustomOverview v0.8.1 – optionaler SolarWatchdog

- Ohne installiertes SolarWatchdog-Paket werden Schild und Statuszeile
  vollständig ausgeblendet. Die PV-Kachel und der Ertragschart nutzen den
  normalen Platz; der Tagesertrag unten bleibt.
- Sobald SolarWatchdog installiert ist oder sein D-Bus-Dienst vorhanden
  ist, wird der Status eingeblendet. Wenn der installierte Dienst nicht
  erreichbar ist, zeigt die GUI Offline. Störungen behalten den farbigen
  Rahmen. Bei Deinstallation werden die Anzeigen wieder ausgeblendet.
- Der Installationsstatus wird nur lesend über PackageManager und Settings
  geprüft (Paketname und InstalledVersion, nicht heruntergeladene Version).
  Die Paketnummer wird dynamisch ermittelt. Bei kurzzeitigem Ausfall des
  PackageManagers bleibt der letzte bestätigte Status im GUI-Prozess
  erhalten. Falls nach einem GUI-Neustart weder PackageManager noch
  SolarWatchdog einen Status liefern, bleibt die Anzeige bis zur nächsten
  bestätigten Meldung ausgeblendet.
- SolarWatchdog v0.1 und BatteryGuard werden nicht verändert. Keine
  zusätzliche harte Paketabhängigkeit.

Git-Update im bestehenden CustomOverview-Repository: Inhalt dieses Ordners
übernehmen (bestehenden .git-Ordner behalten), danach:

```sh
git add .
git update-index --chmod=+x setup
git commit -m "v0.8.1 - SolarWatchdog nur bei Installation anzeigen"
git tag -a v0.8.1 -m "CustomOverview v0.8.1"
git push origin main
git push origin v0.8.1
```

Danach CustomOverview im PackageManager herunterladen und installieren.
Der Installationsstatus basiert auf den dokumentierten D-Bus-Pfaden von
SetupHelper: https://github.com/kwindrem/SetupHelper/blob/main/PackageManager.py .
Die reale QML-Ausführung auf Venus OS und die Statuswechsel müssen nach
Installation geprüft werden. Der vorherige v0.8-Abschnitt ist Referenz.

---

# CustomOverview v0.8 – SolarWatchdog

Neu: SolarWatchdog (separates optionales Paket) direkt in der PV-Kachel,
farbiger Rahmen bei Warnung/Störung, antippbare Statuszeile in der
Solarhistorie, Geräteansicht und scrollbares Ereignisprotokoll. Kein
Watchdog-Steuermenü; die Anzeige ist vollständig lesend. Bei fehlendem
oder veraltetem Status steht Offline. Die Neustartlogik läuft allein im
separaten Paket SolarWatchdog. Es ist optional und hat keine harte
Abhängigkeit zur GUI.

Die Hauptübersicht zeigt unten den aktuellen Regler-Tagesertrag aus
dynamisch entdeckten DC-MPPTs (kein AC-PV-Ertrag; Reglertag kann vom
Kalendertag abweichen; * = bekannte Teilsumme). SOC-Differenz wird auf
Wunsch als % dargestellt; intern bleiben es absolute Prozentpunkte.
Die SOC-Zahlen im Ring wurden um 3 logische Pixel nach unten versetzt.
Die bisherigen Speicher-, Solar-, Netz-, Verbrauchs- und BatteryGuard-
Detailseiten bleiben verfügbar. Keine Änderungen an Batterieparametern.

Aktualisierung: den Inhalt des Ordners CustomOverview in das bestehende
Repository kopieren (vorher Sicherung/sauberer Arbeitsbaum), version v0.8
committen, Tag v0.8 setzen und pushen. PackageManager: Download und
Install/Update. Die SolarWatchdog-Installationsanleitung separat beachten.

```sh
git add .
git update-index --chmod=+x setup
git commit -m "CustomOverview v0.8: SolarWatchdog und Feinschliff"
git tag -a v0.8 -m "CustomOverview v0.8"
git push origin main
git push origin v0.8
```

Die QML-Einbindung wurde nicht auf echtem Venus OS ausgeführt. Bei einem
GUI-Fehler zuerst den normalen SetupHelper-Rückbau nutzen; SSH/GUI v2
vorher sicherstellen. Die v0.7-Dokumentation folgt als Referenz.

---

# CustomOverview v0.7

## Neu in v0.7 – Feinschliff und MPPT-Details

- Energiefluss: kontrastreichere animierte Zweige und Richtungspfeile,
  nur bei tatsächlich vorliegender Leistung oberhalb von 5 W.
- Einheitliche Farben für Netzbezug, Einspeisung, Laden und Entladen.
  SOC unter der Freigabegrenze ist orange; dies bedeutet nicht zwingend
  einen aktiven Entladeschutz. Beim Gesamt-SOC gilt diese Markierung
  nur, wenn alle überwachten Systeme dieselbe Freigabegrenze besitzen.
- Solar: unten einen erkannten MPPT antippen. Einzelansicht mit
  PV-Leistung, PV-Spannung, PV-Strom, Batteriespannung, Ladestrom,
  Ladezustand, Fehlercode, Tagesertrag, Tagesmaximum und 7/14/30 Tagen.
  Kein fest hinterlegter Gerätename oder USB-Port. PV-Strom wird nur
  bei fehlendem Messwert aus PV-Leistung / PV-Spannung geschätzt (≈).
  Bei ungültigen Werten bleibt die Anzeige offen. Datum bleibt geschätzt.
- Netz: orange für Bezug, grün für Einspeisung. Verbrauch: Phasenbalken
  relativ zur stärksten gemessenen Phase (keine Auslastung in Prozent).
- Speicher: schmalere Zellbalken, besser lesbare Beschriftung.
- BatteryGuard: bekannte Schutzgründe auf Deutsch; bisheriges und aktuell
  gesetztes ESS-Entladelimit separat und ausschließlich lesend.
- Keine Änderungen an der Touchkonfiguration oder der Schutzlogik.

## Neu in v0.6 – Alle Kacheln interaktiv

- Solar: 7/14/30 Reglertage, gestapelte MPPT-Balken in Gerätefarben,
  antippbare Tagesbalken mit Aufteilung, aktueller und voriger Reglertag,
  Zeitraum-Summe (inkl. aktuellem Tag), Durchschnitt und bester Tag.
  Durchschnitt/Bestwert verwenden nur abgeschlossene, vollständig bekannte
  Reglertage, ohne den aktuellen Tag. Lücken bleiben sichtbar; eine fehlende
  Quelle wird nicht durch Null ersetzt. Die beiden vorhandenen Laderegler
  liefern nachweislich Daten bis Index 29.
- Die MPPTs besitzen keine verlässlich kalendertaggenaue Historie.
  Das Datum ist deshalb mit ≈ markiert und anhand des GX-Datums und
  des Reglerindex angenähert. Ein zurückgesetzter aktueller Reglertag
  mit 0 kWh ist gültig; es erfolgt keine automatische Tagesverschiebung.
  Für streng kalendertaggenaue Werte wäre eine andere Datenquelle
  oder eine separate Aufzeichnung erforderlich.
- Batterie: Zellwerte direkt am Balken, gemeldete niedrigste und höchste
  Einzelzellen farblich hervorgehoben. Wenn keine Einzelzellen verfügbar
  sind, aber Min/Max vorhanden sind, zeigt die Ansicht eine skalierte
  Spanne mit echten Min-/Max-Werten und Differenz. Modulzahl, Ah sowie
  eindeutig bezeichnete BMS-Lade-/Entladestromlimits bleiben sichtbar.
- Netz: Phasenleistung aus SystemCalc, Spannung und Strom je Phase
  von einem eindeutig erkannten, verbundenen Netzzähler. Keine feste
  USB-Nummer. Bei mehreren Netzzählern oder fehlenden Daten bleiben
  Spannung/Strom offen. Netzbezug positiv, Einspeisung negativ.
- Verbrauch: AC-IN/AC-OUT und Gesamtverbrauch pro Phase, direkt aus
  der SystemCalc-Live-Werten. Fehlende Pfade bleiben „–“.
- BatteryGuard: Live-Status, Netzstatus, überwachte Systeme,
  Auslösegrund, letzte Aktivierung, vorheriges Entladelimit und individuelle
  Grenzwerte. Alle Werte stammen vom vorhandenen Statusdienst, nur lesend.
- Gesamtspeicher: individuelle SOC-Balken, nominale Kapazität,
  geschätzte Energie und Summe der echten Batterieleistungen. Aus
  der Aufteilung kann eine weitere Batterie-Detailansicht geöffnet werden.
  Aggregate und virtuelle Duplikate werden nicht zusätzlich gezählt.
- Die neuen Detailansichten werden nur bei Bedarf geladen. Kein neuer
  Dienst, keine Änderungen an BatteryGuard, BMS, ESS oder VRM.

## Neu in v0.5 – Interaktive Details

- Alle realen Speicherkarten sind antippbar. Die Detailseite zeigt SOC,
  Leistung, Spannung, Temperatur, Zellspannungsdifferenz, Modulzahl,
  gemeldete Einzelzellen sowie BatteryGuard-Grenzen, BMS-Freigaben und
  Stromlimits. Bei fehlenden Einzelzellspannungen (z. B. Pylontech CAN)
  werden nur die tatsächlich gelieferten Min-/Max-Werte angezeigt.
- Die PV-Karte öffnet eine animierte 7-Tage-Ansicht (heute plus sechs
  zurückliegende Reglertage). Heute, gestern und die Summe stehen oberhalb
  des Diagramms. Einen Balken antippen, um den Ertrag auf die erkannten
  Laderegler aufzuteilen. Bei mehr als zwei Reglern kann die Aufteilung
  durchgeblättert werden.
- Solarladeregler werden dynamisch über DBusServices erkannt, ohne feste
  USB-Nummern oder Gerätenamen. Die Erträge stammen direkt aus
  `/History/Daily/<Tag>/Yield` der MPPTs, in kWh. Kein eigener Logger,
  keine VRM-API und keine zusätzliche Aufzeichnung erforderlich.
- Nur die Historie der aktuell erkannten MPPTs wird summiert; eine
  nicht erkannte oder abgezogene Quelle kann deshalb fehlen. Bestehende
  AC-PV-Erzeugung ist weiterhin in der Live-Leistung enthalten, nicht
  in der MPPT-Historie. Die Tage folgen der Historie der Laderegler,
  nicht einem vom GX nachträglich berechneten Kalendertag.
- Ungültige bzw. fehlende Tage sind „–“; gültige 0 kWh bleiben 0.
  Unvollständige Summen sind mit * bzw. „Teilsumme“ gekennzeichnet.
  Der Umfang der gelieferten Historie ist modell-/firmwareabhängig.
- Der lokale Zurück-Pfeil schließt jede Detailansicht; die übrigen
  Venus-Übersichtsseiten bleiben unberührt. Kartenwechsel und Animationen
  der Übersicht pausieren bei geöffneten Details.
- Tausendertrennzeichen bei Leistungswerten und konfigurierten
  Schutz-/Freigabe-SOC-Markierungen am Ring.

Zum Prüfen, ob ein Laderegler seine Tageshistorie liefert:

```sh
for s in $(dbus -y | grep '^com\.victronenergy\.solarcharger\.'); do
    echo "$s"
    for d in 0 1 7 13 29; do
        echo "Reglertag $d"
        dbus -y "$s" "/History/Daily/$d/Yield" GetValue
    done
done
```

Der Befehl liest nur Werte; ein nicht verfügbarer Pfad ist kein
Schreib- oder Konfigurationsfehler.

## Änderungen v0.4
Dezente Symbole, Status-Pills, Ladeimpuls im SOC-Ring, Warnakzent und Fortschrittsbalken in der Gesamtspeicher-Kachel. Detailansichten sind noch nicht enthalten. QML-Laufzeittest auf dem Zielgerät erforderlich.


Eine zusätzliche, eigenständige Energieübersicht für die klassische Venus OS GUI v1.
Die beiden vorhandenen Übersichten bleiben erhalten. Die dritte Seite wird über
die normale Übersichts-Navigation erreicht.

## Neu in v0.4 – Modern Energy

- Größere, durchgehende SOC-Ringe mit separatem Prozentzeichen und
  animiertem SOC-Bogen.
- Spannung und Strom in separaten, rechtsbündigen Zeilen.
- Kompakte BatteryGuard-Karte und neue Gesamtspeicher-Karte.
- Bei identischen Schutzgrenzen zeigt BatteryGuard die Werte einmal.
  Unterschiedliche Grenzen werden weiterhin in jeder betroffenen
  Batterie-Karte angegeben (Schutz / Freigabe).
- Fünf gerichtete Energieflusszweige; Richtung und Geschwindigkeit
  entsprechen den verfügbaren Leistungswerten (ab mehr als 5 W).
  Die Verbindungsleiste zeigt die gemeinsame Energiebilanz, aber keine
  separat gemessenen Punkt-zu-Punkt-Flüsse.
- Flussindikatoren aktualisieren mit 25 Hz und nur bei sichtbarer,
  aktiver Übersicht und mindestens einem fließenden Leistungswert.
  SOC-Ringe animieren nur bei Änderungen.

### Berechnung der Energieschätzung

Die Gesamtkapazität wird aus der installierten Kapazität aller über
BatteryGuard erkannten und verfügbaren realen Speichersysteme berechnet,
ohne virtuelle Batterie oder Aggregator doppelt zu zählen. Pro Batterie
gilt Kapazität in Ah × 48 V / 1000 = nominale kWh. Geschätzte gespeicherte
Energie = Summe der nominalen kWh × jeweiligem Batterie-SOC / 100.
Die 48 V entsprechen der Nominalspannung der hier vorhandenen 15S-LiFePO4-
Speicher (15 × 3,2 V). Das ist ausdrücklich keine nutzbare Restenergie und
keine Messung des Energieinhalts. ESS-SOC kommt unverändert vom Venus OS,
daher können die Prozentanzeige und die Energieschätzung voneinander abweichen.

Die Schätzung ist für diese 48-V-Anlage ausgelegt: Jeder erfasste reale
Speicher muss online sein, eine positive installierte Kapazität und
eine plausible aktuelle Spannung von 40 bis 60 V melden. Doppelte
Servicekennungen oder fehlende Angaben verhindern eine irreführende
Teilsumme. Eine fehlende SOC-Angabe verhindert die Restenergie-Schätzung,
nicht die nominale Kapazität. Andere Batterie-Nennspannungen sind nicht
automatisch kalibriert. Die Schätzung umfasst die von BatteryGuard
bekannten realen Systeme, nicht unbekannte oder unregistrierte Geräte.

Beispiel: zwei Speicher zu 200 Ah, 24 % und 56,7 %:
19,2 kWh nominal und rund 7,75 kWh geschätzt.

## Update von v0.6

Inhalt des ZIP in das bestehende Repository übernehmen. Danach:

```sh
git add -A
git update-index --chmod=+x setup
git commit -m "v0.7 Dashboard Polish and MPPT Details"
git tag -a v0.7 -m "Dashboard Polish and MPPT Details"
git push origin main --follow-tags
```

Danach das Paket im PackageManager wie gewohnt herunterladen/installieren.
Bereits bestehende Git-Tags nicht verschieben oder überschreiben.

## Anzeige

- Netzbezug/Einspeisung in W mit L1, L2, L3.
- AC-Verbrauch mit AC-in und AC-out.
- PV-Leistung (Summe der verfügbaren DC- und AC-PV-Leistungen). Nicht
  vorhandene oder ungültige Teilwerte werden als „–“ angezeigt; wenn nur
  Teilwerte verfügbar sind, zeigt die Summe nur diese bekannten Leistungen.
- Je realem Batteriesystem: benutzerdefinierter Gerätename, Kapazität in Ah,
  SOC, Lade-/Entladeleistung, Spannung, Strom, Zellspannungsdifferenz in mV,
  Temperatur und konfigurierte Schutz-/Freigabe-SOC-Werte.
- BatteryGuard-Status, Gesamt-SOC des aktiven Batteriesystems, SOC-Differenz
  der überwachten Batterien und Datum/Uhrzeit (lokale GUI-Zeit).
- Reale Batterien werden über die vorhandene dynamische BatteryGuard-Geräteliste
  identifiziert. Virtuelle Batterien/Aggregatoren erscheinen nicht als eigene
  Karten. Nicht überwachte physische Batterien bleiben sichtbar mit entsprechendem
  Vermerk. Bei mehr als zwei realen Batterien wechselt die Anzeige alle acht
  Sekunden zwischen den Kartenpaaren; der Seitenindikator zeigt die Gruppe an.

**Nur Anzeige:** Es werden keine ESS-Grenzwerte, BMS-Einstellungen, Alarmregeln
oder BatterieGuard-Parameter geschrieben. Das Paket startet keinen eigenen
Hintergrunddienst und ersetzt weder BatteryGuard noch BatteryGuardGui.

## Voraussetzungen

- Venus OS mit aktiver klassischer GUI v1, auf Grundlage des Main.qml-Modells
  von v3.86 (Raspberry Pi 3 B+). GUI v2 wird nicht unterstützt.
- SetupHelper mit PackageManager (auf Grundlage von v9.7).
- BatteryGuard v0.43 sowie BatteryGuardGui v0.23 oder mit den entsprechenden
  dynamischen Statuspfaden kompatible neuere Releases.
- Funktionierende Remote Console GUI v2 als Notfallzugang und/oder SSH-Zugang,
  da der GUI-v1-Prozess bei der Installation neu gestartet werden kann.

Vor Installation an deinem System prüfen:

```sh
cat /opt/victronenergy/version
cat /data/BatteryGuard/version
cat /data/BatteryGuardGui/version
dbus -y com.victronenergy.batteryguard /Connected GetValue
svstat /service/gui
```

Der letzte D-Bus-Wert soll 1 sein. Die Anzeige selbst greift auf den vorhandenen
Statusdienst zu; bei fehlendem oder veraltetem Status werden keine alten
BatteryGuard-Zahlen als aktuell dargestellt.

## Neues GitHub-Repository anlegen

Lege ein leeres öffentliches Repository namens `CustomOverview` unter
`Micha854` an. Das Repo muss die Dateien aus dem entpackten Verzeichnis
direkt auf oberster Ebene enthalten (kein zusätzlicher Unterordner).
Die Datei `gitHubInfo` ist bereits auf `Micha854:main` eingestellt.

Entpacke das ZIP und führe im Ordner CustomOverview aus:

```sh
git init -b main
git add .
git update-index --chmod=+x setup
git commit -m "Initial release CustomOverview v0.7"
git tag -a v0.7 -m "Dashboard Polish and MPPT Details"
git remote add origin https://github.com/Micha854/CustomOverview.git
git push -u origin main --follow-tags
```

Wenn Git noch keine Autorenidentität kennt, zuerst lokal im Repository
`git config user.name "Dein Name"` und
`git config user.email "Deine GitHub E-Mail"` ausführen.
`git ls-files -s setup` muss als Dateimodus 100755 anzeigen.

## Installation über PackageManager

In der klassischen GUI unter Einstellungen > Package Manager > Add package:

- Package name: **CustomOverview**
- GitHub user: **Micha854**
- GitHub branch: **main**

Danach herunterladen, Patch-Prüfung abwarten und installieren. Bei einem
Patch-Fehler nicht erzwingen. PackageManager/SetupHelper übernehmen die
Dateiinstallation, den notwendigen GUI-Neustart und den Rückbau.
Nach einer Installation wechsle wie gewohnt zur Übersichten-Seite und blättere
zur dritten Ansicht. Falls die Anzeige nicht sofort auftaucht, prüfe erst
das GUI-Log, statt die Anlage neu zu starten.

Über SSH kannst du die Installation prüfen:

```sh
grep -n 'OverviewCustom.qml' /opt/victronenergy/gui/qml/Main.qml
ls -l /opt/victronenergy/gui/qml/CustomOverview* /opt/victronenergy/gui/qml/OverviewCustom.qml
tail -n 60 /var/log/gui/current
grep -i CustomOverview /var/log/PackageManager/current | tail -n 30
```

Insbesondere sollte im GUI-Log nach dem Neustart `loading QML files succeeded`
stehen. Die beiden ursprünglichen Übersichten sollen weiterhin funktionieren.
Die GUI kann im Normalbetrieb unabhängig vom aktiven Entladeschutz neu starten.

## Firmware-Updates und Rückbau

SetupHelper verwaltet die dateibasierten Änderungen. Die dauerhafte
Paketkopie bleibt unter /data/CustomOverview; dadurch kann der
PackageManager das Paket bei der Firmware-Neuinstallation wiederherstellen.
Das Paket ersetzt Main.qml nicht komplett: Es fügt ausschließlich eine
ListElement-Definition am bekannten overviewModel ein. Bei neuer Firmware mit
anders aufgebautem Modell muss zuerst ein kompatibler Patch bereitgestellt
werden. Das Setup enthält eine zusätzliche lesende Prüfung, die absichtlich
auch ein zuvor durch andere Pakete erweitertes overviewModel ablehnt.

Der separate VenusOverlayGuard bleibt wichtig, damit alte Overlay-Dateien
nach dem Update nicht die neue GUI überdecken. CustomOverview verändert den
OverlayGuard und die Overlay-Mounts nicht.

Für eine normale Deinstallation PackageManager > CustomOverview > Uninstall
verwenden. BatteryGuard und BatteryGuardGui bleiben installiert. Alternativ
über SSH die offizielle Paket-Deinstallation auslösen:

```sh
/data/CustomOverview/setup uninstall
```

Falls die GUI nach Installation nicht startet, zuerst die Log-Ausgabe prüfen
und deinstallieren. GUI v2 oder SSH als Notfallzugang nutzen. Nur als temporäre
Notfallmaßnahme, wenn die Deinstallation nicht hilft und tatsächlich ein
Overlay auf dem GUI-Verzeichnis gemountet ist, lässt sich die zuvor an dieser
Anlage erfolgreich verwendete Original-GUI ohne dieses Overlay starten:

```sh
mount | grep ' on /opt/victronenergy/gui '
# Nur wenn ein Overlay für genau diesen Pfad angezeigt wird:
svc -d /service/gui
sleep 3
umount /opt/victronenergy/gui
svc -u /service/gui
```

Das Entfernen des GUI-Overlay-Mounts blendet vorübergehend auch weitere
GUI-Erweiterungen aus (PackageManager-Menü, SerialBattery-Menüs etc.).
Nicht als reguläre Deinstallation benutzen; keine Overlay-Dateien löschen.
Falls das Unmount fehlschlägt, GUI-Dienst mit svc -u /service/gui wieder starten
und Fehlermeldung prüfen. Kein Batterie-/ESS-Dienst muss dafür gestoppt werden.

## Prüfungen und Stand

Die Einbindung wurde anhand der vom Anlagenbetreiber gelieferten QML-Modell-
und D-Bus-Ausgaben erstellt. Die Tests prüfen die Patch-Anwendung und
Rücknahme für Tab- und Leerzeichen-Einrückung, die Dateilisten, die
ausführbare Setup-Datei und die Anzeige-Hilfsfunktionen (auch ungültige
Werte und 0 als echten Messwert).

Lokale Tests (Linux mit Python 3, patch, bash, Node.js):

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -v
node tests/test_format.js
```

Die realen Venus-OS-QML-Komponenten, die Touch-Navigation und die
SetupHelper-Installation wurden nicht auf einem echten GX-Gerät ausgeführt.
Dies ist eine erweiterte Testversion. Bitte nach Installation auf echtes
Rendering, Datendarstellung und unveränderte Standardübersichten prüfen.
