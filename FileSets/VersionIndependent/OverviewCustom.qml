import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

OverviewPage {
    id: root
    title: "Energieübersicht"
    focus: active

    // HubData is the same context object used by the original overviews.
    property var sys: theSystem
    CustomOverviewWatchdogSource {
        id: solarWd
        onShowWatchdogChanged: if (!showWatchdog && (root.detailKind === "watchdog" ||
            root.detailKind === "watchdogLogs")) root.dismissWatchdog()
    }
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

    // 15S LiFePO4 parallel installation: 48 V nominal reference.
    readonly property real referenceVoltage: 48
    readonly property var energy: Fmt.energyTotals(guardOnline ? batteryRows : [], referenceVoltage)
    readonly property var sharedLimits: Fmt.commonLimits(batteryRows)
    readonly property bool flowRunning: active && visible && detailKind === "" &&
        (Fmt.flowActive(gridPower) || Fmt.flowActive(loadPower) || Fmt.flowActive(pvPower) ||
         Fmt.flowActive(firstBattery ? firstBattery.livePower : null) ||
         Fmt.flowActive(secondBattery ? secondBattery.livePower : null))
    // Current controller-day yields only. Keep the 30-day history on the
    // solar detail page, so the dashboard adds just two bindings per MPPT.
    property var todayPv: ({value: null, partial: false})
    function queuePvToday() { if (pvTodayRefresh) pvTodayRefresh.restart() }
    function rebuildPvToday() {
        var rows = []
        for (var i = 0; i < pvTodayRows.count; i++) {
            var r = pvTodayRows.itemAt(i)
            if (r) rows.push({days: [r.today]})
        }
        todayPv = Fmt.solarDays(rows, 1)[0]
    }

    property var batteryRows: []
    property string detailKind: ""
    property string selectedBatteryUid: ""
    property bool batteryFromStorage: false
    property bool watchdogFromSolar: false
    function openWatchdog(fromSolar) {
        if (!solarWd.showWatchdog) return
        watchdogFromSolar = fromSolar
        detailKind = "watchdog"
    }
    function dismissWatchdog() {
        detailKind = watchdogFromSolar ? "solar" : ""
    }
    readonly property var selectedBattery: {
        for (var i = 0; i < batteryRows.length; i++)
            if (batteryRows[i] && batteryRows[i].entryUid === selectedBatteryUid)
                return batteryRows[i]
        return null
    }
    function openBattery(b) {
        if (!b) return
        batteryFromStorage = detailKind === "storage"
        selectedBatteryUid = b.entryUid
        detailKind = "battery"
    }
    function closeDetail() {
        detailKind = ""
        selectedBatteryUid = ""
        batteryFromStorage = false
    }
    function dismissBattery() {
        if (batteryFromStorage) {
            detailKind = "storage"
            selectedBatteryUid = ""
            batteryFromStorage = false
        } else closeDetail()
    }
    onActiveChanged: if (!active) closeDetail()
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
    Component.onCompleted: { queueRefresh(); queuePvToday() }
    Timer { id: pvTodayRefresh; interval: 120; repeat: false; onTriggered: root.rebuildPvToday() }
    Item {
        visible: false; width: 0; height: 0
        Repeater {
            id: pvTodayRows
            model: VeQItemSortTableModel {
                filterFlags: VeQItemSortTableModel.FilterOffline
                dynamicSortFilter: true
                filterRole: VeQItemTableModel.UniqueIdRole
                filterRegExp: "^dbus/com\\.victronenergy\\.solarcharger\\."
                model: DBusServices
            }
            delegate: Item {
                id: pvTodaySource
                property string entryUid: String(model.uid)
                readonly property var yieldValue: Fmt.number(todayYield)
                readonly property var today: Fmt.number(todayConnected) === 1 &&
                    Fmt.validYield(yieldValue) ? yieldValue : null
                VBusItem { id: todayConnected; bind: [pvTodaySource.entryUid, "/Connected"] }
                VBusItem { id: todayYield; bind: [pvTodaySource.entryUid, "/History/Daily/0/Yield"] }
                onTodayChanged: root.queuePvToday()
                onEntryUidChanged: root.queuePvToday()
            }
            onItemAdded: root.queuePvToday()
            onItemRemoved: {
                root.todayPv = ({value: null, partial: false})
                root.queuePvToday()
            }
        }
    }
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
        running: root.active && root.visible && root.detailKind === "" && root.pageCount > 1
        onTriggered: root.batteryPage = (root.batteryPage + 1) % root.pageCount
    }
    Timer {
        interval: 30000
        repeat: true
        running: root.active && root.visible
        triggeredOnStart: true
        onTriggered: root.clockText = Qt.formatDateTime(new Date(), "dd.MM.yyyy  hh:mm")
    }

    function guardHeadline() {
        if (!guardOnline || guardActive === null) return "Nicht verfügbar"
        if (guardActive === 1) return "Entladeschutz aktiv"
        if (guardSimulated === 1) return "Simulation"
        return guardStatus
    }
    function guardDescription() {
        if (!guardOnline || guardActive === null) return "Kein aktueller Status"
        if (guardActive === 1 && /Inselbetrieb|Netzverlust/.test(gridStatus))
            return gridStatus
        // The pair is shown once only when all monitored devices agree.
        // Individual limits stay on each battery card in the mixed case.
        if (sharedLimits)
            return "Schutz " + Fmt.format(sharedLimits.minimum, 0, "%") +
                   " · Freigabe " + Fmt.format(sharedLimits.resume, 0, "%")
        for (var i = 0; i < batteryRows.length; i++)
            if (batteryRows[i] && batteryRows[i].monitored) return "Individuelle SOC-Grenzen"
        return "Keine überwachten Speicher"
    }

    Rectangle {
        anchors.fill: parent
        color: "#0c141e"
    }

    // Classic overview Loader uses 480 x 272; scale uniformly if the host
    // provides a different size. Do not intercept PageFlow swipe or toolbar.
    Item {
        id: canvas
        width: 480; height: 272
        anchors.centerIn: parent
        scale: Math.min(root.width / width, root.height / height)
        transformOrigin: Item.Center

        Item {
            id: dashboard
            anchors.fill: parent
            visible: root.detailKind === ""
        Row {
            x: 6; y: 6; width: 468; height: 51; spacing: 6
            CustomOverviewPower {
                width: (parent.width - 12) / 3; height: parent.height
                color: "#192633"
                clickable: true
                onActivated: root.detailKind = "grid"
                caption: !Fmt.flowActive(root.gridPower) ? "NETZ" : root.gridPower < 0 ? "EINSPEISUNG" : "NETZBEZUG"
                readingColor: Fmt.gridColor(root.gridPower)
                reading: Fmt.grouped(root.gridPower === null ? null : Math.abs(root.gridPower), 0, "W")
                detail: "L1 " + Fmt.format(Fmt.number(root.sys.grid.powerL1), 0, "") +
                        "  L2 " + Fmt.format(Fmt.number(root.sys.grid.powerL2), 0, "") +
                        "  L3 " + Fmt.format(Fmt.number(root.sys.grid.powerL3), 0, "") + " W"
            }
            CustomOverviewPower {
                width: (parent.width - 12) / 3; height: parent.height
                color: "#192633"; symbol: "house"; caption: "VERBRAUCH"
                clickable: true
                onActivated: root.detailKind = "load"
                reading: Fmt.grouped(root.loadPower, 0, "W")
                detail: "AC-in " + Fmt.format(Fmt.number(root.sys.acInLoad.power), 0, "") +
                        " · AC-out " + Fmt.format(Fmt.number(root.sys.acOutLoad.power), 0, "") + " W"
            }
            CustomOverviewPower {
                width: (parent.width - 12) / 3; height: parent.height
                color: "#192633"; symbol: "solar"; caption: "PV-ERZEUGUNG"
                watchdogVisible: solarWd.showWatchdog
                watchdogText: solarWd.shortText
                watchdogColor: solarWd.accent
                border.color: solarWd.showWatchdog && (solarWd.watchState === "WARN" || solarWd.watchState === "ERROR") ? solarWd.accent : "#293b4a"
                onWatchdogRequested: root.openWatchdog(false)
                readingColor: Fmt.flowActive(root.pvPower) ? "#78c6a1" : "#91a6b8"
                clickable: true
                onActivated: root.detailKind = "solar"
                reading: Fmt.grouped(root.pvPower, 0, "W")
                detail: "DC " + Fmt.format(root.dcPvPower, 0, "") + " · AC " +
                        Fmt.format(root.acPvPower, 0, "") + " W"
            }
        }

        // A shared neutral bus with directional indicators on each branch.
        // No arbitrary source-to-destination power allocation.
        Item {
            id: flows
            x: 6; y: 57; width: 468; height: 20
            Rectangle { x: 76; y: 9; width: 316; height: 2; color: "#354d60" }
            Timer {
                interval: 40; repeat: true; running: root.flowRunning
                onTriggered: {
                    for (var i = 0; i < branchRows.count; i++) {
                        var branch = branchRows.itemAt(i)
                        if (branch && Fmt.flowActive(branch.watts))
                            branch.phase = (branch.phase + Fmt.flowStep(branch.watts)) % 1
                    }
                }
            }
            Repeater {
                id: branchRows
                model: 5
                delegate: Item {
                    id: branch
                    x: index === 0 ? 76 : index === 1 ? 234 : index === 2 ? 392 :
                       index === 3 ? 115.5 : 352.5
                    y: index < 3 ? 0 : 10
                    width: 2; height: 10
                    property var watts: index === 0 ? root.gridPower :
                        index === 1 ? root.loadPower : index === 2 ? root.pvPower :
                        index === 3 ? (root.firstBattery ? root.firstBattery.livePower : null) :
                                      (root.secondBattery ? root.secondBattery.livePower : null)
                    property bool down: index === 0 ? watts > 0 : index === 1 ? watts < 0 :
                                        index === 2 ? watts > 0 : watts > 0
                    property real phase: 0
                    Rectangle {
                        width: 2; height: parent.height
                        color: Fmt.flowColor(index,branch.watts)
                    }
                    Rectangle {
                        x: -1.5; width: 5; height: 5; radius: 2.5
                        visible: Fmt.flowActive(branch.watts)
                        y: (branch.down ? branch.phase : 1 - branch.phase) * (branch.height - 5)
                        color: "#edf7ff"
                    }
                    Text {
                        visible: Fmt.flowActive(branch.watts)
                        x: 4; y: -2; width: 10; height: 13
                        text: branch.down ? "↓" : "↑"
                        font.pixelSize: 10; color: Fmt.flowColor(index,branch.watts)
                    }
                }
            }
        }

        Row {
            x: 6; y: 77; width: 468; height: 131; spacing: 6
            CustomOverviewBattery {
                width: (parent.width - 6) / 2; height: parent.height
                battery: root.firstBattery
                onDetailsRequested: root.openBattery(root.firstBattery)
                bridgeOnline: root.guardOnline
                accent: "#63b5ed"
                animate: root.active && root.visible && root.detailKind === ""
                individualLimits: root.sharedLimits === null
                referenceVoltage: root.referenceVoltage
            }
            CustomOverviewBattery {
                width: (parent.width - 6) / 2; height: parent.height
                battery: root.secondBattery
                onDetailsRequested: root.openBattery(root.secondBattery)
                bridgeOnline: root.guardOnline
                accent: "#63b5ed"
                animate: root.active && root.visible && root.detailKind === ""
                individualLimits: root.sharedLimits === null
                referenceVoltage: root.referenceVoltage
            }
        }

        Rectangle {
            id: guardCard
            x: 6; y: 211; width: 231; height: 43; radius: 7
            color: "#192633"
            border.width: 1
            border.color: root.guardActive === 1 ? "#665039" : "#293b4a"
            property color signalColor: !root.guardOnline || root.guardActive === null ? "#91a6b8" :
                root.guardActive === 1 || root.guardSimulated === 1 ? "#e4ae65" :
                /Fehler/i.test(root.guardStatus) ? "#df786c" : root.guardStatus === "Normalbetrieb" ? "#78c6a1" : "#91a6b8"
            Rectangle {
                x: 0; y: 7; width: 2; height: 29; radius: 1; color: guardCard.signalColor
                opacity: guardSymbol.opacity
            }
            Rectangle {
                id: guardSymbol
                x: 8; y: 9; width: 25; height: 25; radius: 12.5
                color: "transparent"; border.width: 1; border.color: guardCard.signalColor
                SequentialAnimation on opacity {
                    running: root.active && root.visible && root.detailKind === "" && root.guardOnline && root.guardActive === 1
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.6; duration: 900 }
                    NumberAnimation { to: 1; duration: 900 }
                    onRunningChanged: if (!running) guardSymbol.opacity = 1
                }
                Text {
                    anchors.centerIn: parent
                    text: !root.guardOnline || root.guardActive === null ? "?" :
                          root.guardActive === 1 ? "!" : root.guardSimulated === 1 ? "~" :
                          root.guardStatus === "Normalbetrieb" ? "✓" : "–"
                    color: guardCard.signalColor; font.pixelSize: 15; font.weight: Font.DemiBold
                }
            }
            Text {
                x: 41; y: 3; width: 166; height: 11
                color: "#91a6b8"; font.pixelSize: 9; text: "BATTERYGUARD"
            }
            Text {
                x: 41; y: 14; width: 166; height: 15; color: guardCard.signalColor
                font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight
                text: root.guardHeadline()
            }
            Text {
                x: 41; y: 29; width: 166; height: 12
                color: "#a5b7c8"; font.pixelSize: 9; elide: Text.ElideRight
                text: root.guardDescription()
            }
            Text { x: 216; y: 10; width: 10; height: 22; text: "›"; font.pixelSize: 17; color: "#91a6b8" }
            MouseArea { anchors.fill: parent; preventStealing: false; onClicked: root.detailKind = "guard" }
        }

        Rectangle {
            x: 243; y: 211; width: 231; height: 43; radius: 7
            color: "#192633"
            Text {
                x: 10; y: 3; width: parent.width - 20; height: 11
                text: "GESAMTSPEICHER · ESS-SOC"
                font.pixelSize: 9; color: "#91a6b8"
            }
            Text {
                x: 10; y: 13; width: 94; height: 23
                text: Fmt.format(root.systemSoc, 1, "%")
                font.pixelSize: 20; font.weight: Font.DemiBold
                fontSizeMode: Text.Fit; minimumPixelSize: 13; color: Fmt.aggregateSocColor(root.systemSoc, root.sharedLimits, Fmt.signedTotal(root.batteryRows))
            }
            Text {
                x: 106; y: 14; width: parent.width - 116; height: 15
                horizontalAlignment: Text.AlignRight
                text: root.energy.stored === null ? "–" : "≈ " + Fmt.format(root.energy.stored, 2, "kWh")
                font.pixelSize: 12; color: "#e5edf5"
                fontSizeMode: Text.Fit; minimumPixelSize: 10
            }
            Text {
                x: 106; y: 27; width: parent.width - 116; height: 10
                horizontalAlignment: Text.AlignRight
                text: root.energy.capacity === null ? "Kapazität: –" :
                      "von " + Fmt.format(root.energy.capacity, 1, "kWh")
                font.pixelSize: 9; color: "#91a6b8"
            }
            Text { x: 216; y: 0; width: 10; height: 13; text: "›"; font.pixelSize: 15; color: "#91a6b8" }
            MouseArea { anchors.fill: parent; preventStealing: false; onClicked: root.detailKind = "storage" }
        }

        Rectangle {
            x: 253; y: 249; width: 211; height: 4; radius: 2; color: "#354655"
            Rectangle {
                width: root.systemSoc === null ? 0 : parent.width * root.systemSoc / 100
                height: parent.height; radius: 2; color: Fmt.aggregateSocColor(root.systemSoc, root.sharedLimits, Fmt.signedTotal(root.batteryRows))
            }
        }
        Text {
            x: 6; y: 256; width: 148; height: 14
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: 9; color: "#91a6b8"; elide: Text.ElideRight
            // Display abbreviation only; the underlying value is a difference in percentage points.
            text: "SOC-Differenz: " + Fmt.format(root.guardOnline ? Fmt.number(socDifference) : null, 1, "%")
        }
        Text {
            x: 156; y: 256; width: root.pageCount > 1 ? 122 : 168; height: 14
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            font.pixelSize: 9; color: "#91a6b8"; elide: Text.ElideRight
            text: "PV heute: " + Fmt.format(root.todayPv.value, 2, "kWh") +
                  ((root.todayPv.partial || (solarWd.online && root.todayPv.value !== null && root.todayPv.count < solarWd.expected)) ? "*" : "")
        }
        Text {
            x: 279; y: 256; width: 66; height: 14
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            font.pixelSize: 8; color: "#91a6b8"
            text: root.pageCount > 1 ? "Speicher " + (root.batteryPage + 1) + "/" + root.pageCount : ""
        }
        Text {
            x: 345; y: 256; width: 129; height: 14
            horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
            font.pixelSize: 9; color: "#91a6b8"; text: root.clockText
            elide: Text.ElideRight
        }
        }

        Loader {
            anchors.fill: parent
            active: root.detailKind !== ""
            visible: active
            sourceComponent: root.detailKind === "battery" ? batteryDetails :
                             root.detailKind === "solar" ? solarDetails :
                             root.detailKind === "grid" ? gridDetails :
                             root.detailKind === "load" ? loadDetails :
                             root.detailKind === "guard" ? guardDetails :
                             root.detailKind === "storage" ? storageDetails :
                             root.detailKind === "watchdog" ? watchdogDetails :
                             root.detailKind === "watchdogLogs" ? watchdogLogs : null
        }
        Component {
            id: batteryDetails
            CustomOverviewBatteryDetail {
                battery: root.selectedBattery
                bridgeOnline: root.guardOnline
                onDismissed: root.dismissBattery()
            }
        }
        Component {
            id: solarDetails
            CustomOverviewSolarDetail {
                pvPower: root.pvPower
                acPower: root.acPvPower
                watchdog: solarWd
                onWatchdogRequested: root.openWatchdog(true)
                onDismissed: root.closeDetail()
            }
        }
        Component {
            id: watchdogDetails
            CustomOverviewWatchdogDetail {
                wd: solarWd
                onDismissed: root.dismissWatchdog()
                onLogsRequested: root.detailKind = "watchdogLogs"
            }
        }
        Component {
            id: watchdogLogs
            CustomOverviewWatchdogLogs {
                wd: solarWd
                onDismissed: root.detailKind = "watchdog"
            }
        }
        Component {
            id: gridDetails
            CustomOverviewGridDetail {
                totalPower: root.gridPower
                phasePowers: [Fmt.number(root.sys.grid.powerL1), Fmt.number(root.sys.grid.powerL2), Fmt.number(root.sys.grid.powerL3)]
                onDismissed: root.closeDetail()
            }
        }
        Component {
            id: loadDetails
            CustomOverviewLoadDetail {
                totalPower: root.loadPower
                inputPower: Fmt.number(root.sys.acInLoad.power)
                outputPower: Fmt.number(root.sys.acOutLoad.power)
                // Use canonical systemcalc paths directly on this detail page.
                VBusItem { id: loadL1; bind: "com.victronenergy.system/Ac/Consumption/L1/Power" }
                VBusItem { id: loadL2; bind: "com.victronenergy.system/Ac/Consumption/L2/Power" }
                VBusItem { id: loadL3; bind: "com.victronenergy.system/Ac/Consumption/L3/Power" }
                phasePowers: [Fmt.number(loadL1), Fmt.number(loadL2), Fmt.number(loadL3)]
                onDismissed: root.closeDetail()
            }
        }
        Component {
            id: guardDetails
            CustomOverviewGuardDetail {
                online: root.guardOnline
                guardActive: root.guardActive
                simulated: root.guardSimulated
                status: root.guardStatus
                gridStatus: root.gridStatus
                reason: Fmt.text(reasonItem, "")
                batteries: root.guardOnline ? root.batteryRows : []
                onDismissed: root.closeDetail()
            }
        }
        Component {
            id: storageDetails
            CustomOverviewStorageDetail {
                bridgeOnline: root.guardOnline
                batteries: root.guardOnline ? root.batteryRows : []
                systemSoc: root.systemSoc
                referenceVoltage: root.referenceVoltage
                onBatteryRequested: function(battery) { root.openBattery(battery) }
                onDismissed: root.closeDetail()
            }
        }
    }
}
