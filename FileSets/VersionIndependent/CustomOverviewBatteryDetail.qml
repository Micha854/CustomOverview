import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

Rectangle {
    id: detail
    color: "#0c141e"
    property var battery: null
    property bool bridgeOnline: false
    signal dismissed()
    readonly property string prefix: battery && bridgeOnline && battery.available ? battery.service : ""
    readonly property bool online: prefix !== "" && battery && battery.liveConnected
    readonly property var minV: online && Fmt.validCell(Fmt.number(minimum)) ? Fmt.number(minimum) : null
    readonly property var maxV: online && Fmt.validCell(Fmt.number(maximum)) ? Fmt.number(maximum) : null
    readonly property var reportedCount: online ? Fmt.number(cellCount) : null
    readonly property int probeCount: !online ? 0 : reportedCount !== null &&
        reportedCount > 0 && reportedCount <= 64 && Math.floor(reportedCount) === reportedCount ? reportedCount : 32
    property var cells: []
    property int cellPage: 0
    readonly property int pageCount: Math.max(1, Math.ceil(cells.length / 16))
    readonly property var pageCells: cells.slice(cellPage * 16, (cellPage + 1) * 16)
    readonly property var scaleValues: Fmt.cellScale(cells, minV, maxV)
    function field(path) { return prefix ? prefix + path : "" }
    function val(item) { return online ? Fmt.number(item) : null }
    function permission(item) {
        var n = val(item)
        return n === 1 ? "Ja" : n === 0 ? "Nein" : "–"
    }
    function queueRefresh() { if (refresh) refresh.restart() }
    function rebuild() {
        var result = []
        if (online) {
            for (var i = 0; i < cellSources.count; i++) {
                var cell = cellSources.itemAt(i)
                if (cell && Fmt.validCell(cell.voltageValue))
                    result.push({n: i + 1, v: cell.voltageValue})
            }
        }
        cells = result
        if (cellPage >= pageCount) cellPage = 0
    }
    onPrefixChanged: { cells = []; cellPage = 0; queueRefresh() }
    onOnlineChanged: { if (!online) cells = []; queueRefresh() }
    Component.onCompleted: queueRefresh()
    Timer { id: refresh; interval: 100; onTriggered: detail.rebuild() }
    VBusItem { id: current; bind: detail.field("/Dc/0/Current") }
    VBusItem { id: temperature; bind: detail.field("/Dc/0/Temperature") }
    VBusItem { id: minimum; bind: detail.field("/System/MinCellVoltage") }
    VBusItem { id: maximum; bind: detail.field("/System/MaxCellVoltage") }
    VBusItem { id: cellCount; bind: detail.field("/System/NrOfCellsPerBattery") }
    VBusItem { id: modules; bind: detail.field("/System/NrOfModulesOnline") }
    VBusItem { id: chargeAllowed; bind: detail.field("/Io/AllowToCharge") }
    VBusItem { id: dischargeAllowed; bind: detail.field("/Io/AllowToDischarge") }
    VBusItem { id: chargeLimit; bind: detail.field("/Info/MaxChargeCurrent") }
    VBusItem { id: dischargeLimit; bind: detail.field("/Info/MaxDischargeCurrent") }
    Item {
        visible: false; width: 0; height: 0
        Repeater {
            id: cellSources
            model: detail.probeCount
            delegate: Item {
                property var voltageValue: detail.val(cellVoltage)
                VBusItem { id: cellVoltage; bind: detail.field("/Voltages/Cell" + (index + 1)) }
                onVoltageValueChanged: detail.queueRefresh()
            }
            onItemAdded: detail.queueRefresh()
            onItemRemoved: detail.queueRefresh()
        }
    }

    CustomOverviewDetailHeader {
        x: 6; y: 5; width: 468; height: 34
        title: detail.battery ? detail.battery.label : "Speicher"
        subtitle: !detail.online ? "Nicht verfügbar" : (detail.battery.productName || "Batterie")
        reading: Fmt.format(detail.online ? detail.battery.liveSoc : null, 1, "%")
        onDismissed: detail.dismissed()
    }
    Row {
        x: 6; y: 44; width: 468; height: 40; spacing: 6
        CustomOverviewMetric {
            width: (parent.width - 18)/4; height: parent.height
            caption: "SPANNUNG"; reading: Fmt.format(detail.online ? detail.battery.liveVoltage : null, 2, "V")
        }
        CustomOverviewMetric {
            width: (parent.width - 18)/4; height: parent.height
            caption: "LEISTUNG"; reading: Fmt.grouped(detail.online ? detail.battery.livePower : null, 0, "W", true)
        }
        CustomOverviewMetric {
            width: (parent.width - 18)/4; height: parent.height
            caption: "TEMPERATUR"; reading: Fmt.format(detail.val(temperature), 1, "°C")
        }
        CustomOverviewMetric {
            width: (parent.width - 18)/4; height: parent.height
            caption: "ZELLDIFFERENZ"; reading: Fmt.format(Fmt.delta(detail.minV, detail.maxV), 0, "mV")
        }
    }
    Rectangle {
        id: cellPanel
        x: 6; y: 90; width: 468; height: 121; radius: 7; color: "#192633"
        border.width: 1; border.color: "#293b4a"
        Text {
            x: 8; y: 5; width: 220; height: 13
            color: "#e5edf5"; font.pixelSize: 11; font.weight: Font.DemiBold
            text: "Zellspannungen (V)"
        }
        Text {
            x: 233; y: 5; width: 226; height: 13
            horizontalAlignment: Text.AlignRight; color: "#91a6b8"; font.pixelSize: 10
            text: "Min " + Fmt.format(detail.minV, 3, "") + "  ·  Max " + Fmt.format(detail.maxV, 3, "")
        }
        Item {
            visible: detail.pageCells.length > 0
            x: 8; y: 20; width: 452; height: 83
            Text {
                x: 0; y: 8; width: 31; height: 12
                text: Fmt.format(detail.scaleValues.hi, 3, "")
                font.pixelSize: 8; color: "#91a6b8"
            }
            Text {
                x: 0; y: 54; width: 31; height: 12
                text: Fmt.format(detail.scaleValues.lo, 3, "")
                font.pixelSize: 8; color: "#91a6b8"
            }
            Rectangle { x: 32; y: 18; width: 420; height: 1; color: "#354655" }
            Rectangle { x: 32; y: 64; width: 420; height: 1; color: "#354655" }
            Row {
                x: 32; y: 0; width: 420; height: 83; spacing: 0
                Repeater {
                    model: detail.pageCells
                    delegate: Item {
                        width: 420 / Math.max(1, detail.pageCells.length); height: 83
                        property real fraction: Math.min(1, Math.max(0,
                            (modelData.v - detail.scaleValues.lo) / (detail.scaleValues.hi - detail.scaleValues.lo)))
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 64 - height; width: Math.min(18, parent.width - 5)
                            height: Math.max(2, parent.fraction * 46); radius: 2
                            color: detail.minV !== null && Math.abs(modelData.v - detail.minV) < 0.0005 ? "#e4ae65" : "#63b5ed"
                            Behavior on height { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 0; width: parent.width; height: 15
                            text: Fmt.format(modelData.v, 3, ""); color: "#e5edf5"
                            font.pixelSize: 9; fontSizeMode: Text.Fit; minimumPixelSize: 7
                            horizontalAlignment: Text.AlignHCenter
                        }
                        Text {
                            y: 66; width: parent.width; height: 13
                            text: modelData.n; color: "#91a6b8"; font.pixelSize: 9
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }
                }
            }
        }
        Text {
            visible: detail.pageCells.length === 0
            x: 12; y: 36; width: parent.width - 24; height: 54
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            text: !detail.online ? "Speicher nicht verbunden" :
                  detail.minV !== null || detail.maxV !== null ?
                  "BMS meldet nur Min-/Max-Zellspannung\nKeine Einzelzellspannungen verfügbar" :
                  "Keine Zellspannungen verfügbar"
            color: "#91a6b8"; font.pixelSize: 13
        }
        Text {
            x: 8; y: 104; width: 260; height: 13
            color: "#91a6b8"; font.pixelSize: 9
            text: "Module: " + Fmt.format(detail.val(modules), 0, "") +
                  "  ·  Zellen gemeldet: " + (detail.online ? detail.cells.length : "–")
        }
        Rectangle {
            visible: detail.pageCount > 1
            x: 323; y: 97; width: 137; height: 22; radius: 4; color: "#293b49"
            Text {
                anchors.centerIn: parent
                text: "Zellen " + (detail.cellPage + 1) + "/" + detail.pageCount + "  ›"
                color: "#e5edf5"; font.pixelSize: 11
            }
            MouseArea { anchors.fill: parent; preventStealing: false
                onClicked: detail.cellPage = (detail.cellPage + 1) % detail.pageCount }
        }
    }
    Rectangle {
        x: 6; y: 217; width: 468; height: 49; radius: 7; color: "#192633"
        border.width: 1; border.color: "#293b4a"
        Text {
            x: 8; y: 3; width: 452; height: 13
            text: "BatteryGuard: " + (!detail.bridgeOnline || !detail.battery ? "–" :
                  !detail.battery.monitored ? "Nicht überwacht" :
                  "Schutz " + Fmt.format(detail.battery.minimum, 0, "%") +
                  "  ·  Freigabe " + Fmt.format(detail.battery.resume, 0, "%"))
            color: "#a5b7c8"; font.pixelSize: 10; elide: Text.ElideRight
        }
        Text {
            x: 8; y: 17; width: 452; height: 13
            text: "BMS-Freigaben: Laden " + detail.permission(chargeAllowed) +
                  "   Entladen " + detail.permission(dischargeAllowed)
            color: "#e5edf5"; font.pixelSize: 11; elide: Text.ElideRight
        }
        Text {
            x: 8; y: 32; width: 452; height: 13
            text: "Strom: " + Fmt.signed(detail.val(current), 1, "A") +
                  "   ·   BMS-Limits: " + Fmt.format(detail.val(chargeLimit), 0, "A") +
                  " / " + Fmt.format(detail.val(dischargeLimit), 0, "A")
            color: "#a5b7c8"; font.pixelSize: 10; elide: Text.ElideRight
        }
    }
}
