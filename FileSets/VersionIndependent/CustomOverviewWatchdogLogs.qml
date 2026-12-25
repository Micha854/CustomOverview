import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt
Rectangle {
    id: page; color: "#0c141e"
    property var wd
    signal dismissed()
    CustomOverviewDetailHeader { x: 6; y: 5; width: 468; height: 34; title: "SolarWatchdog · Protokoll"; subtitle: "Letzte Ereignisse · GX-Ortszeit"; onDismissed: page.dismissed() }
    Rectangle {
        x: 6; y: 44; width: 468; height: 207; radius: 7; color: "#192633"; border.color: "#293b4a"
        Text { x: 8; y: 5; text: "ZEITPUNKT"; font.pixelSize: 9; color: "#91a6b8" }
        Text { x: 120; y: 5; text: "STATUS"; font.pixelSize: 9; color: "#91a6b8" }
        Text { x: 190; y: 5; text: "EREIGNIS"; font.pixelSize: 9; color: "#91a6b8" }
        ListView {
            x: 6; y: 20; width: 456; height: 181; clip: true; spacing: 3
            model: page.wd.logCount
            delegate: Rectangle {
                id: event; width: 456; height: Math.max(28,messageText.paintedHeight+8); radius: 4; color: "#243442"
                property string base: page.wd.prefix + "/Logs/" + index
                property string level: Fmt.text(eventLevel,"")
                VBusItem { id: eventTime; bind: event.base + "/Time" }
                VBusItem { id: eventLevel; bind: event.base + "/Level" }
                VBusItem { id: eventMessage; bind: event.base + "/Message" }
                Text { x: 6; y: 5; width: 109; text: Fmt.text(eventTime,"–"); font.pixelSize: 9; color: "#91a6b8"; wrapMode: Text.Wrap }
                Text { x: 114; y: 5; width: 68; text: event.level; font.pixelSize: 9; font.bold: true; color: event.level === "ERROR" ? "#df786c" : event.level === "WARN" || event.level === "REBOOT" ? "#e4ae65" : event.level === "OK" ? "#78c6a1" : "#63b5ed"; elide: Text.ElideRight }
                Text { id: messageText; x: 184; y: 4; width: 265; text: Fmt.text(eventMessage,""); font.pixelSize: 10; color: "#e5edf5"; wrapMode: Text.Wrap }
            }
        }
        Text { visible: page.wd.logCount === 0; x: 8; y: 29; text: "Keine aktuellen Protokolle verfügbar"; color: "#91a6b8"; font.pixelSize: 11 }
    }
    Text { x: 6; y: 256; width: 468; text: "Neueste zuerst · " + page.wd.logCount + " Einträge"; color: "#91a6b8"; font.pixelSize: 9 }
}
