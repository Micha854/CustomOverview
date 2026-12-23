# CustomOverview v0.5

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
    for d in 0 1 2 3 4 5 6; do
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

## Update von v0.4

Inhalt des ZIP in das bestehende Repository übernehmen. Danach:

```sh
git add -A
git update-index --chmod=+x setup
git commit -m "v0.5 Battery and Solar Details"
git tag -a v0.5 -m "Battery and Solar Details"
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
git commit -m "Initial release CustomOverview v0.5"
git tag -a v0.5 -m "Battery and Solar Details"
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
