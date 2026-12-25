import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

Rectangle {
    id: page
    color: "#0c141e"
    property var wd
    signal dismissed()
    signal logsRequested()
    function frac(a,b) { return Fmt.format(a,0,"") + " / " + Fmt.format(b,0,"") }
    CustomOverviewDetailHeader {
        x: 6; y: 5; width: 468; height: 34
        title: "SolarWatchdog"; subtitle: "Überwachung der Solarladeregler"
        reading: page.wd.armed ? "Aktiv" : page.wd.online ? "Test" : "Offline"
        accent: page.wd.accent; onDismissed: page.dismissed()
    }
    Rectangle {
        x: 6; y: 44; width: 468; height: 43; radius: 7
        color: "#192633"; border.color: page.wd.accent; border.width: 1
        CustomOverviewShield { x: 9; y: 8; width: 26; height: 26; accent: page.wd.accent }
        Text { x: 43; y: 5; width: 321; height: 17; text: page.wd.headline; color: page.wd.accent; font.pixelSize: 14; font.bold: true; elide: Text.ElideRight }
        Text { x: 43; y: 25; width: 338; height: 14; text: page.wd.message; color: "#a5b7c8"; font.pixelSize: 10; elide: Text.ElideRight }
        Text { x: 373; y: 5; width: 87; height: 14; text: "Letzte Prüfung"; color: "#91a6b8"; font.pixelSize: 9; horizontalAlignment: Text.AlignRight }
        Text { x: 372; y: 21; width: 88; height: 18; text: page.wd.lastCheck; color: "#e5edf5"; font.pixelSize: 14; font.bold: true; horizontalAlignment: Text.AlignRight }
    }
    Row {
        x: 6; y: 93; width: 468; height: 39; spacing: 6
        CustomOverviewMetric { width: 152; height: parent.height; caption: "REGLER ONLINE"; reading: page.frac(page.wd.onlineCount,page.wd.expected); accent: page.wd.accent }
        CustomOverviewMetric { width: 152; height: parent.height; caption: "FEHLERZÄHLER"; reading: page.frac(page.wd.hits,page.wd.required); accent: page.wd.accent }
        CustomOverviewMetric { width: 152; height: parent.height; caption: "AUTO-NEUSTART"; reading: page.wd.armed ? "Aktiv" : page.wd.online ? "Aus" : "–"; accent: page.wd.accent }
    }
    Rectangle {
        x: 6; y: 138; width: 468; height: 77; radius: 7; color: "#192633"; border.color: "#293b4a"
        Text { x: 8; y: 5; text: "ÜBERWACHTE REGLER"; color: "#91a6b8"; font.pixelSize: 9 }
        Flickable {
            x: 8; y: 19; width: 452; height: 54; contentHeight: devices.height; clip: true
            Column {
                id: devices; spacing: 3
                Repeater {
                    model: page.wd.online ? Math.max(0,Math.min(32,page.wd.expected || 0)) : 0
                    delegate: Rectangle {
                        id: device; width: 452; height: 24; radius: 4; color: "#243442"
                        property string base: page.wd.prefix + "/Devices/" + index
                        property string deviceStatus: Fmt.text(deviceState,"OFFLINE")
                        property var code: Fmt.number(deviceError)
                        property color shade: deviceStatus === "ONLINE" && code === 0 ? "#78c6a1" : deviceStatus === "ONLINE" && code === 67 ? "#df786c" : "#e4ae65"
                        VBusItem { id: nameItem; bind: device.base + "/Name" }
                        VBusItem { id: devicePort; bind: device.base + "/Port" }
                        VBusItem { id: deviceState; bind: device.base + "/State" }
                        VBusItem { id: deviceError; bind: device.base + "/Error" }
                        Rectangle { x: 7; y: 9; width: 6; height: 6; radius: 3; color: device.shade }
                        Text { x: 20; y: 4; width: 128; height: 16; text: Fmt.text(nameItem,"–"); color: "#e5edf5"; font.pixelSize: 11; font.bold: true; elide: Text.ElideRight }
                        Text { x: 152; y: 5; width: 97; height: 15; text: Fmt.text(devicePort,"–"); color: "#91a6b8"; font.pixelSize: 10; elide: Text.ElideRight }
                        Text { x: 250; y: 5; width: 115; height: 15; text: device.deviceStatus === "ONLINE" ? "Online" : device.deviceStatus === "DUPLICATE" ? "Name doppelt" : device.deviceStatus === "UNREADABLE" ? "Nicht lesbar" : "Offline"; color: device.shade; font.pixelSize: 10; elide: Text.ElideRight }
                        Text { x: 367; y: 5; width: 78; height: 15; text: device.code === null ? "–" : "Fehler " + device.code; color: device.shade; font.pixelSize: 10; horizontalAlignment: Text.AlignRight }
                    }
                }
            }
        }
        Text { visible: !page.wd.online; x: 8; y: 30; text: "Keine aktuellen Watchdog-Daten"; font.pixelSize: 11; color: "#91a6b8" }
    }
    Rectangle {
        x: 6; y: 221; width: 468; height: 45; radius: 7; color: "#192633"; border.color: "#293b4a"
        Text { x: 8; y: 4; text: "Ereignisprotokoll"; color: "#e5edf5"; font.pixelSize: 12; font.bold: true }
        Text { x: 444; y: 3; width: 15; text: "›"; color: "#91a6b8"; font.pixelSize: 18 }
        VBusItem { id: lastMessage; bind: page.wd.field("/Logs/0/Message") }
        Text { x: 8; y: 19; width: 452; height: 12; text: page.wd.online ? Fmt.text(lastMessage,"Keine Ereignisse") : "Nicht verfügbar"; color: "#91a6b8"; font.pixelSize: 9; elide: Text.ElideRight }
        Text { x: 8; y: 32; width: 452; height: 12; text: "Letzter Neustartversuch: " + page.wd.lastReboot + " · " + page.frac(page.wd.attempts,page.wd.maxAttempts); color: "#91a6b8"; font.pixelSize: 9; elide: Text.ElideRight }
        MouseArea { anchors.fill: parent; preventStealing: false; onClicked: page.logsRequested() }
    }
}
