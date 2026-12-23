import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

OverviewPage {
    id: root
    title: "Energieübersicht"
    focus: active

    // HubData is the same context object used by the original overviews.
    property var sys: theSystem
    readonly property string guardPrefix: "com.victronenergy.batteryguard"
    readonly property bool guardOnline: Fmt.number(guardConnected) === 1
    readonly property var guardActive: Fmt.number(activeHold)
    readonly property var guardSimulated: Fmt.number(simulated)
    readonly property string guardStatus: Fmt.text(statusItem, "Nicht verfügbar")
    readonly property string gridStatus: Fmt.text(gridStatusItem, "")
    readonly property var gridPower: Fmt.number(sys.grid.power)
    readonly property var loadPower: Fmt.number(sys.acLoad.power)
    readonly property var dcPvPower: Fmt.number(sys.pvCharger.power)
    readonly property var acPvPower: Fmt.sum([sys.pvOnAcIn1.power, sys.pvOnAcIn2.power, sys.pvOnAcOut.power])
    readonly property var pvPower: dcPvPower === null && acPvPower === null ? null :
                                               (dcPvPower === null ? 0 : dcPvPower) +
                                               (acPvPower === null ? 0 : acPvPower)
    readonly property var systemSoc: Fmt.validSoc(Fmt.number(sys.battery.soc)) ? Fmt.number(sys.battery.soc) : null

    property var batteryRows: []
    property int batteryPage: 0
    readonly property int pageCount: Math.max(1, Math.ceil(batteryRows.length / 2))
    readonly property var firstBattery: batteryRows.length > batteryPage * 2 ? batteryRows[batteryPage * 2] : null
    readonly property var secondBattery: batteryRows.length > batteryPage * 2 + 1 ? batteryRows[batteryPage * 2 + 1] : null
    property string clockText: Qt.formatDateTime(new Date(), "dd.MM.yyyy  hh:mm")

    VBusItem { id: guardConnected; bind: root.guardPrefix + "/Connected" }
    VBusItem { id: activeHold; bind: root.guardPrefix + "/GuardActive" }
    VBusItem { id: simulated; bind: root.guardPrefix + "/Simulated" }
    VBusItem { id: statusItem; bind: root.guardPrefix + "/Status" }
    VBusItem { id: detailItem; bind: root.guardPrefix + "/Detail" }
    VBusItem { id: gridStatusItem; bind: root.guardPrefix + "/GridStatus" }
    VBusItem { id: reasonItem; bind: root.guardPrefix + "/ProtectionReason" }
    VBusItem { id: socDifference; bind: root.guardPrefix + "/SocDifference" }

    function queueRefresh() { if (listRefresh) listRefresh.restart() }
    function rebuildList() {
        var items = []
        if (guardOnline) {
            for (var i = 0; i < sourceRows.count; i++) {
                var entry = sourceRows.itemAt(i)
                if (entry && entry.physical)
                    items.push(entry)
            }
        }
        // Physical Pylontech first, Daly second, other batteries by name.
        // Names and service identifiers are never hard-coded.
        items.sort(function(a,b) {
            var rank = Fmt.batteryOrder(a.productName) - Fmt.batteryOrder(b.productName)
            return rank || a.label.localeCompare(b.label) || a.entryUid.localeCompare(b.entryUid)
        })
        var same = items.length === batteryRows.length
        for (var j = 0; same && j < items.length; j++)
            same = items[j] === batteryRows[j]
        if (!same) {
            if (batteryPage >= Math.max(1, Math.ceil(items.length / 2)))
                batteryPage = 0
            batteryRows = items
        }
    }

    onGuardOnlineChanged: queueRefresh()
    Component.onCompleted: queueRefresh()
    Timer { id: listRefresh; interval: 120; repeat: false; onTriggered: root.rebuildList() }

    // Use the same dynamic D-Bus table model as BatteryGuardGui's device list.
    Item {
        visible: false
        width: 0; height: 0
        Repeater {
            id: sourceRows
            model: VeQItemSortTableModel {
                filterFlags: VeQItemSortTableModel.FilterOffline
                dynamicSortFilter: true
                model: VeQItemTableModel {
                    uids: ["dbus/com.victronenergy.batteryguard/Batteries"]
                    flags: VeQItemTableModel.AddChildren |
                           VeQItemTableModel.AddNonLeaves |
                           VeQItemTableModel.DontAddItem
                }
            }
            delegate: CustomOverviewBatterySource {
                entryUid: String(model.uid)
                onPhysicalChanged: root.queueRefresh()
                onLabelChanged: root.queueRefresh()
                onProductNameChanged: root.queueRefresh()
                onEntryUidChanged: root.queueRefresh()
            }
            onItemAdded: root.queueRefresh()
            onItemRemoved: {
                // Invalidate references immediately; the removed delegate
                // can be destroyed before the coalesced refresh.
                root.batteryRows = []
                root.batteryPage = 0
                root.queueRefresh()
            }
        }
    }

    Timer {
        interval: 8000
        repeat: true
        running: root.active && root.pageCount > 1
        onTriggered: root.batteryPage = (root.batteryPage + 1) % root.pageCount
    }
    Timer {
        interval: 30000
        repeat: true
        running: root.active
        triggeredOnStart: true
        onTriggered: root.clockText = Qt.formatDateTime(new Date(), "dd.MM.yyyy  hh:mm")
    }

    function guardHeadline() {
        if (!guardOnline || guardActive === null) return "BATTERYGUARD · NICHT VERFÜGBAR"
        if (guardActive === 1) return "BATTERYGUARD · ENTLADESCHUTZ AKTIV"
        if (guardSimulated === 1) return "BATTERYGUARD · SIMULATION"
        return "BATTERYGUARD · " + guardStatus.toUpperCase()
    }
    function guardDescription() {
        if (!guardOnline || guardActive === null) return "Kein aktueller Status vom Schutzdienst"
        var raw = Fmt.text(detailItem, "")
        if (guardActive === 1 && /Inselbetrieb|Netzverlust/.test(gridStatus))
            return "Schutzstatus aktiv · " + gridStatus
        if (guardActive === 1 && raw.indexOf("waiting for resume SOC") >= 0)
            return "Warte auf Wiederfreigabe-SOC"
        if (guardActive === 1) {
            var why = Fmt.text(reasonItem, "")
            if (why) return "Auslöser: " + why
        }
        return guardStatus
    }

    Rectangle {
        anchors.fill: parent
        color: "#101820"
    }

    // Classic overview Loader uses 480 x 272; scale uniformly if the host
    // provides a different size. Do not intercept PageFlow swipe or toolbar.
    Item {
        id: canvas
        width: 480; height: 272
        anchors.centerIn: parent
        scale: Math.min(root.width / width, root.height / height)
        transformOrigin: Item.Center

        Row {
            x: 6; y: 6; width: 468; height: 58; spacing: 5
            CustomOverviewPower {
                width: (parent.width - 10) / 3; height: parent.height
                color: "#1e2b37"
                caption: root.gridPower === null ? "NETZ" : root.gridPower < 0 ? "EINSPEISUNG" : "NETZBEZUG"
                reading: Fmt.format(root.gridPower === null ? null : Math.abs(root.gridPower), 0, "W")
                detail: "L1 " + Fmt.format(Fmt.number(root.sys.grid.powerL1), 0, "") +
                        "  L2 " + Fmt.format(Fmt.number(root.sys.grid.powerL2), 0, "") +
                        "  L3 " + Fmt.format(Fmt.number(root.sys.grid.powerL3), 0, "") + " W"
            }
            CustomOverviewPower {
                width: (parent.width - 10) / 3; height: parent.height
                color: "#1e2b37"; caption: "AC-VERBRAUCH"
                reading: Fmt.format(root.loadPower, 0, "W")
                detail: "AC-in " + Fmt.format(Fmt.number(root.sys.acInLoad.power), 0, "") +
                        " · AC-out " + Fmt.format(Fmt.number(root.sys.acOutLoad.power), 0, "") + " W"
            }
            CustomOverviewPower {
                width: (parent.width - 10) / 3; height: parent.height
                color: "#1e2b37"; caption: "PV-ERZEUGUNG"
                reading: Fmt.format(root.pvPower, 0, "W")
                detail: "DC " + Fmt.format(root.dcPvPower, 0, "") + " · AC " +
                        Fmt.format(root.acPvPower, 0, "") + " W"
            }
        }

        Item {
            x: 6; y: 64; width: 468; height: 22
            property real phase: 0
            Timer { interval: 40; repeat: true; running: root.active && root.visible
                onTriggered: parent.phase = (parent.phase + 0.025) % 1 }
            Repeater {
                model: 3
                delegate: Item {
                    x: 76 + index * 157; width: 1; height: 22
                    property var watts: index === 0 ? root.gridPower : index === 1 ? root.loadPower : root.pvPower
                    property bool outward: index === 1 || (index === 0 && watts !== null && watts < 0)
                    Rectangle { width: 1; height: 11; color: "#38566d" }
                    Rectangle { width: 4; height: 4; radius: 2; x: -1.5
                        visible: parent.watts !== null && Math.abs(parent.watts) > 5
                        y: 1 + 8 * (parent.outward ? 1 - parent.parent.phase : parent.parent.phase)
                        color: "#83c8f4" }
                }
            }
            Rectangle { x: 76; y: 11; width: 314; height: 1; color: "#38566d" }
        }

        Row {
            x: 6; y: 86; width: 468; height: 112; spacing: 5
            CustomOverviewBattery {
                width: (parent.width - 5) / 2; height: parent.height
                battery: root.firstBattery
                bridgeOnline: root.guardOnline
                accent: "#63b5ed"
                animate: root.active && root.visible
            }
            CustomOverviewBattery {
                width: (parent.width - 5) / 2; height: parent.height
                battery: root.secondBattery
                bridgeOnline: root.guardOnline
                accent: "#63b5ed"
                animate: root.active && root.visible
            }
        }

        Rectangle {
            x: 6; y: 203; width: 468; height: 43; radius: 5
            color: "#1e2b37"
            property color signalColor: !root.guardOnline || root.guardActive === null ? "#91a6b8" : root.guardActive === 1 || root.guardSimulated === 1 ? "#e8ad60" : root.guardStatus === "Normalbetrieb" ? "#78c6a1" : "#91a6b8"
            // Status symbol built from Qt primitives, no external assets.
            Rectangle {
                id: guardSymbol; x: 8; y: 7; width: 30; height: 30; radius: 15
                color: "transparent"; border.width: 1; border.color: parent.signalColor
                SequentialAnimation on opacity { running: root.active && root.visible && root.guardOnline && root.guardActive === 1; loops: Animation.Infinite; NumberAnimation { to: 0.55; duration: 900 } NumberAnimation { to: 1; duration: 900 } onRunningChanged: if (!running) guardSymbol.opacity = 1 }
                Text {
                    anchors.centerIn: parent
                    text: !root.guardOnline || root.guardActive === null ? "?" :
                          root.guardActive === 1 ? "!" : root.guardSimulated === 1 ? "~" :
                          root.guardStatus === "Normalbetrieb" ? "✓" : "–"
                    color: parent.parent.signalColor; font.pixelSize: 20; font.bold: true
                }
            }
            Text {
                x: 47; y: 5; width: 324; height: 17; color: parent.signalColor
                font.pixelSize: 13; font.bold: true; elide: Text.ElideRight
                text: root.guardHeadline()
            }
            Text {
                x: 47; y: 23; width: 324; height: 15
                color: "#ffffff"; font.pixelSize: 11; elide: Text.ElideRight
                text: root.guardDescription()
            }
            Rectangle { x: 381; y: 7; height: 34; width: 1; color: "#354655" }
            Text {
                x: 387; y: 4; width: 74; height: 13
                horizontalAlignment: Text.AlignHCenter; color: "#ffffff"
                font.pixelSize: 10; text: "ESS-SOC"
            }
            Text {
                x: 385; y: 17; width: 78; height: 24
                horizontalAlignment: Text.AlignHCenter; color: "white"
                font.pixelSize: 23; font.bold: true; fontSizeMode: Text.Fit; minimumPixelSize: 12
                text: Fmt.format(root.systemSoc, 1, "%")
            }
        }
        Text {
            x: 7; y: 250; width: 190; height: 16
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: 10; color: "#91a6b8"
            text: "SOC-Abweichung: " + Fmt.format(root.guardOnline ? Fmt.number(socDifference) : null, 1, "PP")
        }
        Text {
            x: 197; y: 250; width: 86; height: 16
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            font.pixelSize: 10; color: "#91a6b8"
            text: root.pageCount > 1 ? "Speicher " + (root.batteryPage + 1) + "/" + root.pageCount : ""
        }
        Text {
            x: 284; y: 250; width: 189; height: 16
            horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
            font.pixelSize: 10; color: "#91a6b8"; text: root.clockText
        }
    }
}
