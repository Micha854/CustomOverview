import QtQuick 2
import "CustomOverviewFormat.js" as Fmt

Rectangle {
    id: detail
    color: "#0c141e"
    signal dismissed()
    signal batteryRequested(var battery)
    property bool bridgeOnline: false
    property var batteries: []
    property var systemSoc: null
    property real referenceVoltage: 48
    readonly property var energy: Fmt.energyTotals(bridgeOnline ? batteries : [], referenceVoltage)
    readonly property var totalPower: Fmt.signedTotal(bridgeOnline ? batteries : [])
    property int batteryPage: 0
    readonly property int pages: Math.max(1, Math.ceil(batteries.length / 2))
    readonly property var visibleRows: batteries.slice(batteryPage * 2, batteryPage * 2 + 2)
    onPagesChanged: if (batteryPage >= pages) batteryPage = 0
    CustomOverviewDetailHeader {
        x: 6; y: 5; width: 468; height: 34
        title: "Gesamtspeicher"
        subtitle: "ESS-SOC · " + detail.batteries.length + " reale Systeme"
        reading: Fmt.format(detail.systemSoc,1,"%")
        accent: Fmt.aggregateSocColor(detail.systemSoc, Fmt.commonLimits(detail.bridgeOnline ? detail.batteries : []), detail.totalPower)
        onDismissed: detail.dismissed()
    }
    Row {
        x: 6; y: 44; width: 468; height: 43; spacing: 6
        CustomOverviewMetric {
            width: 152; height: parent.height
            caption: "NOMINALKAPAZITÄT"; reading: Fmt.format(detail.energy.capacity,2,"kWh")
        }
        CustomOverviewMetric {
            width: 152; height: parent.height
            caption: "GESCHÄTZTE ENERGIE"; reading: detail.energy.stored === null ? "–" : "≈ " + Fmt.format(detail.energy.stored,2,"kWh")
        }
        CustomOverviewMetric {
            width: 152; height: parent.height
            caption: "BATTERIELEISTUNG"; reading: Fmt.grouped(detail.totalPower,0,"W",true)
        }
    }
    Rectangle {
        x: 6; y: 93; width: 468; height: 147; radius: 7; color: "#192633"
        border.width: 1; border.color: "#293b4a"
        Text { x: 8; y: 5; width: 340; height: 13; text: "REALE SPEICHER · INDIVIDUELLER SOC"; color: "#91a6b8"; font.pixelSize: 10 }
        Rectangle {
            visible: detail.pages > 1
            x: 374; y: 3; width: 86; height: 20; color: "#293b49"; radius: 3
            Text { anchors.centerIn: parent; text: (detail.batteryPage+1) + "/" + detail.pages + " ›"; font.pixelSize: 10; color: "#e5edf5" }
            MouseArea { anchors.fill: parent; preventStealing: false; onClicked: detail.batteryPage = (detail.batteryPage+1)%detail.pages }
        }
        Text { visible: detail.visibleRows.length === 0; x: 8; y: 51; width: 452; height: 25; text: "Keine realen Speicher verfügbar"; color: "#91a6b8"; font.pixelSize: 13; horizontalAlignment: Text.AlignHCenter }
        Column {
            x: 8; y: 24; width: 452; height: 115; spacing: 5
            Repeater {
                model: detail.visibleRows
                delegate: Rectangle {
                    id: row
                    width: 452; height: 55; radius: 5; color: "#243442"
                    property var b: modelData
                    readonly property var e: Fmt.energyTotals(detail.bridgeOnline && b ? [b] : [],detail.referenceVoltage)
                    readonly property var soc: detail.bridgeOnline && b ? b.liveSoc : null
                    readonly property color socColor: Fmt.socColor(soc, b && b.monitored, b ? b.resume : null, b ? b.livePower : null)
                    Text { x: 7; y: 4; width: 280; height: 15; text: row.b ? row.b.label : "–"; font.pixelSize: 12; font.weight: Font.DemiBold; color: "#e5edf5"; elide: Text.ElideRight }
                    Text { x: 287; y: 3; width: 143; height: 19; horizontalAlignment: Text.AlignRight; text: Fmt.format(row.soc,1,"%"); font.pixelSize: 16; color: row.socColor }
                    Rectangle {
                        x: 7; y: 22; width: 423; height: 6; radius: 3; color: "#425563"
                        Rectangle { width: Fmt.validSoc(row.soc) ? parent.width * row.soc / 100 : 0; height: parent.height; radius: 3; color: row.socColor
                            Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } } }
                    }
                    Text { x: 7; y: 33; width: 267; height: 16; color: "#a5b7c8"; font.pixelSize: 11; elide: Text.ElideRight
                        text: (row.e.stored === null ? "–" : "≈ " + Fmt.format(row.e.stored,2,"kWh")) + " / " + Fmt.format(row.e.capacity,2,"kWh") }
                    Text { x: 280; y: 33; width: 150; height: 16; horizontalAlignment: Text.AlignRight; text: Fmt.grouped(row.b && detail.bridgeOnline ? row.b.livePower : null,0,"W",true); color: "#a5b7c8"; font.pixelSize: 11 }
                    Text { x: 434; y: 18; width: 14; height: 20; text: "›"; font.pixelSize: 17; color: "#a5b7c8" }
                    MouseArea { anchors.fill: parent; enabled: !!row.b; preventStealing: false; onClicked: detail.batteryRequested(row.b) }
                }
            }
        }
    }
    Text {
        x: 6; y: 247; width: 468; height: 18; text: "≈ Ah × " + detail.referenceVoltage + " V × SOC · keine Messung nutzbarer Restenergie."
        font.pixelSize: 10; color: "#91a6b8"; elide: Text.ElideRight
    }
}
