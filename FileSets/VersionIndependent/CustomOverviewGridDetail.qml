import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

Rectangle {
    id: detail
    color: "#0c141e"
    signal dismissed()
    property var totalPower: null
    property var phasePowers: [null, null, null]
    property var meterRows: []
    // Refuse to arbitrarily choose between multiple grid meters.
    readonly property var meter: meterRows.length === 1 ? meterRows[0] : null
    readonly property bool meterOnline: meter !== null && meter.connected
    function queueRefresh() { if (refresh) refresh.restart() }
    function rebuild() {
        var list = []
        for (var i = 0; i < meters.count; i++) {
            var r = meters.itemAt(i)
            if (r) list.push(r)
        }
        meterRows = list
    }
    function meterField(path) { return detail.meterOnline ? [detail.meter.entryUid, path] : "" }
    function meterValue(item) { return detail.meterOnline ? Fmt.number(item) : null }
    Component.onCompleted: queueRefresh()
    Timer { id: refresh; interval: 100; onTriggered: detail.rebuild() }
    Item {
        visible: false; width: 0; height: 0
        Repeater {
            id: meters
            model: VeQItemSortTableModel {
                filterFlags: VeQItemSortTableModel.FilterOffline
                dynamicSortFilter: true; filterRole: VeQItemTableModel.UniqueIdRole
                filterRegExp: "^dbus/com\\.victronenergy\\.grid\\."
                model: DBusServices
            }
            delegate: Item {
                id: meterRow
                property string entryUid: String(model.uid)
                property string label: Fmt.text(custom, Fmt.text(product, "Netzzähler"))
                property bool connected: Fmt.number(connection) === 1
                VBusItem { id: custom; bind: [meterRow.entryUid, "/CustomName"] }
                VBusItem { id: product; bind: [meterRow.entryUid, "/ProductName"] }
                VBusItem { id: connection; bind: [meterRow.entryUid, "/Connected"] }
            }
            onItemAdded: detail.queueRefresh()
            onItemRemoved: { detail.meterRows = []; detail.queueRefresh() }
        }
    }

    CustomOverviewDetailHeader {
        x: 6; y: 5; width: 468; height: 34
        title: "Netz"
        subtitle: detail.totalPower === null ? "Netzleistung nicht verfügbar" :
                  detail.totalPower < 0 ? "Einspeisung" : detail.totalPower > 0 ? "Netzbezug" : "Ausgeglichen"
        reading: Fmt.grouped(detail.totalPower,0,"W",true)
        accent: Fmt.gridColor(detail.totalPower)
        onDismissed: detail.dismissed()
    }
    Row {
        x: 6; y: 45; width: 468; height: 166; spacing: 6
        Repeater {
            model: 3
            delegate: Rectangle {
                id: phase
                width: (468-12)/3; height: 166
                color: "#192633"; radius: 7; border.color: "#293b4a"; border.width: 1
                readonly property string name: "L" + (index + 1)
                readonly property var p: detail.phasePowers[index]
                readonly property var v: detail.meterValue(voltage)
                readonly property var a: detail.meterValue(current)
                VBusItem { id: voltage; bind: detail.meterField("/Ac/" + phase.name + "/Voltage") }
                VBusItem { id: current; bind: detail.meterField("/Ac/" + phase.name + "/Current") }
                Text { x: 9; y: 7; width: 120; height: 16; text: phase.name; color: "#91a6b8"; font.pixelSize: 13; font.weight: Font.DemiBold }
                Text { x: 9; y: 27; width: parent.width - 18; height: 29
                    text: Fmt.grouped(phase.p,0,"W",true); color: Fmt.gridColor(phase.p)
                    font.pixelSize: 22; fontSizeMode: Text.Fit; minimumPixelSize: 13; font.weight: Font.DemiBold }
                Rectangle { x: 9; y: 59; width: parent.width - 18; height: 1; color: "#354655" }
                Text { x: 9; y: 65; width: 120; height: 13; text: "SPANNUNG"; color: "#91a6b8"; font.pixelSize: 10 }
                Text { x: 9; y: 79; width: parent.width-18; height: 24; text: Fmt.format(phase.v,1,"V"); color: "#e5edf5"; font.pixelSize: 18 }
                Text { x: 9; y: 112; width: 120; height: 13; text: "STROM"; color: "#91a6b8"; font.pixelSize: 10 }
                Text { x: 9; y: 126; width: parent.width-18; height: 24; text: Fmt.format(phase.a,2,"A"); color: "#e5edf5"; font.pixelSize: 18 }
            }
        }
    }
    Rectangle {
        x: 6; y: 217; width: 468; height: 49; radius: 7; color: "#192633"
        border.width: 1; border.color: "#293b4a"
        Text { x: 8; y: 5; width: 452; height: 17; color: "#e5edf5"; font.pixelSize: 12; elide: Text.ElideRight
            text: detail.meterOnline ? "Netzzähler: " + detail.meter.label :
                  detail.meterRows.length > 1 ? "Mehrere Netzzähler · keine eindeutige Auswahl" : "Netzzähler nicht verfügbar" }
        Text { x: 8; y: 25; width: 452; height: 16; text: "+ Netzbezug (orange)   ·   − Einspeisung (grün)   ·   – fehlt"; color: "#91a6b8"; font.pixelSize: 10 }
    }
}
