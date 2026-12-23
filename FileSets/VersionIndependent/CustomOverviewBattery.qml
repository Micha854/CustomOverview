import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

Rectangle {
    id: card
    property var battery: null
    property bool bridgeOnline: false
    property color accent: "#147c97"
    property string prefix: battery && bridgeOnline && battery.available ? battery.service : ""
    property bool online: prefix !== "" && Fmt.number(connected) === 1
    property var charge: online && Fmt.validSoc(Fmt.number(soc)) ? Fmt.number(soc) : null
    property var watts: online ? Fmt.number(power) : null
    property var cap: online ? Fmt.number(capacity) : null
    property var cellDelta: online ? Fmt.delta(Fmt.number(cellMin), Fmt.number(cellMax)) : null
    radius: 5
    color: battery && online ? accent : "#637684"
    clip: true

    function field(path) { return prefix ? prefix + path : "" }

    VBusItem { id: connected; bind: card.field("/Connected") }
    VBusItem { id: soc; bind: card.field("/Soc") }
    VBusItem { id: power; bind: card.field("/Dc/0/Power") }
    VBusItem { id: voltage; bind: card.field("/Dc/0/Voltage") }
    VBusItem { id: current; bind: card.field("/Dc/0/Current") }
    VBusItem { id: temperature; bind: card.field("/Dc/0/Temperature") }
    VBusItem { id: capacity; bind: card.field("/InstalledCapacity") }
    VBusItem { id: cellMin; bind: card.field("/System/MinCellVoltage") }
    VBusItem { id: cellMax; bind: card.field("/System/MaxCellVoltage") }

    Text {
        x: 8; y: 5; width: parent.width - 70; height: 14
        text: card.battery ? card.battery.label : "Kein Speicher erkannt"
        font.pixelSize: 12; font.bold: true; color: "white"
        elide: Text.ElideRight
    }
    Text {
        x: parent.width - 60; y: 5; width: 52; height: 14
        horizontalAlignment: Text.AlignRight
        text: Fmt.format(card.cap, 0, "Ah")
        font.pixelSize: 10; color: "#e1f4f6"
    }

    // Functional battery symbol: fill corresponds solely to valid SOC.
    Item {
        x: 11; y: 26; width: 39; height: 65
        Rectangle { x: 13; y: 0; width: 13; height: 4; radius: 1; color: "white" }
        Rectangle {
            x: 0; y: 5; width: 39; height: 60; radius: 4
            border.width: 2; border.color: "white"; color: "transparent"
            Rectangle {
                x: 4; width: parent.width - 8
                height: card.charge === null ? 0 : (parent.height - 8) * card.charge / 100
                y: parent.height - 4 - height
                radius: 2
                color: card.battery && card.battery.monitored && card.battery.minimum !== null &&
                       card.charge !== null && card.charge <= card.battery.minimum ? "#ffcc7c" : "#e5f7f5"
            }
            Text {
                anchors.centerIn: parent
                visible: card.charge === null
                text: "–"; color: "white"; font.pixelSize: 22
            }
        }
    }
    Text {
        x: 57; y: 20; width: parent.width - 65; height: 34
        color: "white"; font.bold: true; font.pixelSize: 30
        horizontalAlignment: Text.AlignHCenter
        text: Fmt.format(card.charge, 1, "%")
    }
    Text {
        x: 57; y: 54; width: parent.width - 65; height: 17
        color: "white"; font.bold: true; font.pixelSize: 16
        horizontalAlignment: Text.AlignHCenter
        text: Fmt.signed(card.watts, 0, "W") +
              (card.watts === null ? "" : (card.watts > 0 ? "  Laden" : (card.watts < 0 ? "  Entladen" : "  Ruhe")))
        fontSizeMode: Text.Fit; minimumPixelSize: 10
    }
    Text {
        x: 57; y: 73; width: parent.width - 65; height: 15
        color: "#e5f7f5"; font.pixelSize: 11
        horizontalAlignment: Text.AlignHCenter
        text: Fmt.format(card.online ? Fmt.number(voltage) : null, 2, "V") + "  ·  " +
              Fmt.signed(card.online ? Fmt.number(current) : null, 1, "A")
    }
    Rectangle { x: 8; y: 94; width: parent.width - 16; height: 1; color: "#70ffffff" }
    Text {
        x: 8; y: 98; width: parent.width / 2 - 8; height: 12
        color: "white"; font.pixelSize: 10
        text: "Δ Zelle " + Fmt.format(card.cellDelta, 0, "mV")
        elide: Text.ElideRight
    }
    Text {
        x: parent.width / 2; y: 98; width: parent.width / 2 - 8; height: 12
        horizontalAlignment: Text.AlignRight
        color: "white"; font.pixelSize: 10
        text: "Temp. " + Fmt.format(card.online ? Fmt.number(temperature) : null, 1, "°C")
        elide: Text.ElideRight
    }
    Text {
        x: 8; y: 111; width: parent.width - 16; height: 10
        text: !card.battery || !card.online ? "Nicht verfügbar" :
              (!card.battery.monitored ? "Nicht überwacht" :
               "Schutz / Freigabe: " + Fmt.format(card.battery.minimum, 0, "%") + " / " +
               Fmt.format(card.battery.resume, 0, "%"))
        color: "#e5f7f5"; font.pixelSize: 9; elide: Text.ElideRight
    }
}
