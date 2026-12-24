import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

Rectangle {
    id: detail
    color: "#0c141e"
    signal dismissed()
    property bool online: false
    property var guardActive: null
    property var simulated: null
    property string status: ""
    property string gridStatus: ""
    property string reason: ""
    property var batteries: []
    readonly property string prefix: "com.victronenergy.batteryguard"
    readonly property color stateColor: !online ? "#91a6b8" : /Fehler/i.test(status) ? "#df786c" : guardActive === 1 || simulated === 1 ? "#e5b969" :
        status === "Normalbetrieb" ? "#78c6a1" : "#91a6b8"
    property int batteryPage: 0
    readonly property int pages: Math.max(1, Math.ceil(batteries.length / 2))
    readonly property var visibleRows: batteries.slice(batteryPage * 2, batteryPage * 2 + 2)
    function val(item) { return detail.online ? Fmt.number(item) : null }
    function txt(item, fallback) { return detail.online ? Fmt.text(item, fallback) : fallback }
    onPagesChanged: if (batteryPage >= pages) batteryPage = 0
    VBusItem { id: lastProtection; bind: detail.prefix + "/LastProtection" }
    VBusItem { id: rawState; bind: detail.prefix + "/Detail" }
    VBusItem { id: monitored; bind: detail.prefix + "/MonitoredCount" }
    VBusItem { id: essLimit; bind: "com.victronenergy.settings/Settings/CGwacs/MaxDischargePower" }
    VBusItem { id: previousLimit; bind: detail.prefix + "/PreviousLimit" }
    VBusItem { id: versionItem; bind: detail.prefix + "/Version" }
    VBusItem { id: difference; bind: detail.prefix + "/SocDifference" }

    CustomOverviewDetailHeader {
        x: 6; y: 5; width: 468; height: 34
        title: "BatteryGuard"
        subtitle: detail.online ? "Version " + detail.txt(versionItem,"–") + " · nur Anzeige" : "Statusdienst nicht verfügbar"
        reading: !detail.online || detail.guardActive === null ? "–" :
                  detail.guardActive === 1 ? "Schutz aktiv" : detail.simulated === 1 ? "Simulation" : detail.status
        accent: detail.stateColor
        onDismissed: detail.dismissed()
    }
    Row {
        x: 6; y: 45; width: 468; height: 43; spacing: 6
        CustomOverviewMetric {
            width: 152; height: parent.height
            caption: "NETZSTATUS"; reading: detail.online ? detail.gridStatus || "Unbekannt" : "–"
        }
        CustomOverviewMetric {
            width: 152; height: parent.height
            caption: "ÜBERWACHT"; reading: Fmt.format(detail.val(monitored),0,"Systeme")
        }
        CustomOverviewMetric {
            width: 152; height: parent.height
            caption: "SOC-DIFFERENZ"; reading: Fmt.format(detail.val(difference),1,"PP")
        }
    }
    Rectangle {
        x: 6; y: 94; width: 468; height: 96; radius: 7; color: "#192633"
        border.width: 1; border.color: detail.guardActive === 1 && detail.online ? "#70573d" : "#293b4a"
        Text { x: 8; y: 4; width: 452; height: 13; text: "SCHUTZSTATUS · " + (detail.online ? detail.status : "Nicht verfügbar"); color: detail.stateColor; font.pixelSize: 11; elide: Text.ElideRight }
        Text {
            x: 8; y: 20; width: 452; height: 34
            text: {
                if (!detail.online) return "Kein aktueller Status"
                var raw = detail.txt(rawState,"Kein Auslösegrund gemeldet")
                var translated = Fmt.guardReason(raw)
                if (detail.reason.length && detail.guardActive === 1 && /waiting for resume SOC|recovery /.test(raw))
                    return Fmt.guardReason(detail.reason) + " · " + translated
                return Fmt.guardReason(detail.reason.length ? detail.reason : raw)
            }
            color: "#e5edf5"; font.pixelSize: 12; wrapMode: Text.Wrap
            maximumLineCount: 2; elide: Text.ElideRight
        }
        Text {
            x: 8; y: 55; width: 452; height: 12
            text: "Letzte Schutzaktivierung: " + detail.txt(lastProtection,"–"); color: "#a5b7c8"; font.pixelSize: 10; elide: Text.ElideRight
        }
        Text {
            x: 8; y: 68; width: 452; height: 12
            property var limit: detail.val(previousLimit)
            text: "Vorheriges Entladelimit: " + Fmt.limitText(limit)
            color: "#a5b7c8"; font.pixelSize: 10
        }
        Text {
            x: 8; y: 81; width: 452; height: 12
            text: "Aktuelles ESS-Entladelimit: " + Fmt.limitText(Fmt.number(essLimit))
            color: Fmt.number(essLimit) === 0 ? "#e4ae65" : "#e5edf5"; font.pixelSize: 11
        }
    }
    Rectangle {
        x: 6; y: 196; width: 468; height: 70; radius: 7; color: "#192633"
        border.width: 1; border.color: "#293b4a"
        Text { x: 8; y: 4; width: 320; height: 13; text: "REALE SPEICHER · SOC / SCHUTZ / FREIGABE"; font.pixelSize: 10; color: "#91a6b8" }
        Rectangle {
            visible: detail.pages > 1
            x: 372; y: 2; width: 88; height: 16; color: "#293b49"; radius: 3
            Text { anchors.centerIn: parent; text: (detail.batteryPage+1) + "/" + detail.pages + " ›"; font.pixelSize: 10; color: "#e5edf5" }
            MouseArea { anchors.fill: parent; preventStealing: false; onClicked: detail.batteryPage = (detail.batteryPage+1)%detail.pages }
        }
        Text { visible: detail.visibleRows.length === 0; x: 8; y: 26; width: 452; height: 25; text: "Keine realen Speicher verfügbar"; color: "#91a6b8"; font.pixelSize: 12 }
        Column {
            x: 8; y: 20; width: 452; height: 46; spacing: 2
            Repeater {
                model: detail.visibleRows
                delegate: Rectangle {
                    id: row
                    width: 452; height: 22; radius: 4; color: "#243442"
                    property var b: modelData
                    property bool watched: detail.online && b && b.monitored
                    Text { x: 6; width: 191; height: 22; verticalAlignment: Text.AlignVCenter; text: row.b ? row.b.label : "–"; font.pixelSize: 12; color: "#e5edf5"; elide: Text.ElideRight }
                    Text { x: 198; width: 72; height: 22; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignRight
                        text: Fmt.format(row.b && detail.online ? row.b.liveSoc : null,1,"%")
                        color: Fmt.socColor(row.b && detail.online ? row.b.liveSoc : null, row.watched, row.b ? row.b.resume : null, row.b ? row.b.livePower : null); font.pixelSize: 13 }
                    Text { x: 276; width: 170; height: 22; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignRight
                        text: !row.watched ? "Nicht überwacht" : Fmt.format(row.b.minimum,0,"%") + " / " + Fmt.format(row.b.resume,0,"%")
                        color: "#a5b7c8"; font.pixelSize: 11; elide: Text.ElideRight }
                }
            }
        }
    }
}
