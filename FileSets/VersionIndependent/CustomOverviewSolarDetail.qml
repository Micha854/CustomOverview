import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

Rectangle {
    id: detail
    color: "#0c141e"
    property var pvPower: null
    property var acPower: null
    signal dismissed()
    property var watchdog
    readonly property bool showWatchdog: watchdog ? watchdog.showWatchdog : false
    signal watchdogRequested()
    property var sources: []
    property int period: 7
    property int selectedDay: 0
    property int sourcePage: 0
    property string mpptUid: ""
    property string mpptLabel: ""
    property color mpptShade: "#78c6a1"
    readonly property var chosenSource: {
        for (var i = 0; i < sources.length; i++)
            if (sources[i].uid === mpptUid) return sources[i]
        return null
    }
    function openMppt(source) {
        if (!Fmt.solarUid(source.uid)) return
        mpptLabel = source.label
        mpptShade = source.shade
        mpptUid = source.uid
    }
    property date referenceDate: new Date()
    readonly property var allDays: Fmt.solarDays(sources, 30)
    readonly property var days: allDays.slice(0, period)
    readonly property var totals: Fmt.solarWeek(days)
    readonly property var stats: Fmt.solarStats(days)
    readonly property real peak: {
        var m = 0
        for (var i = 0; i < days.length; i++)
            if (Fmt.validYield(days[i].value)) m = Math.max(m, days[i].value)
        return Math.max(0.1, m)
    }
    readonly property int sourcePages: Math.max(1, Math.ceil(sources.length / 2))
    readonly property var sourceSlice: sources.slice(sourcePage * 2, sourcePage * 2 + 2)
    function queueRefresh() { if (refresh) refresh.restart() }
    function rebuild() {
        var rows = []
        for (var i = 0; i < sourceRows.count; i++) {
            var r = sourceRows.itemAt(i)
            if (r) rows.push({uid: r.entryUid, label: r.label, days: r.days, online: r.online})
        }
        rows.sort(function(a,b) { return a.label.localeCompare(b.label) || a.uid.localeCompare(b.uid) })
        for (var j = 0; j < rows.length; j++) rows[j].shade = Fmt.solarColor(j)
        sources = rows
        if (sourcePage >= sourcePages) sourcePage = 0
    }
    function dateLabel(d) {
        var t = new Date(referenceDate.getTime())
        t.setDate(t.getDate() - d)
        return Qt.formatDate(t, "dd.MM.")
    }
    function reading(d) {
        var p = allDays[d]
        return Fmt.format(p.value, 2, "") + (p.partial ? "*" : "") +
               (p.value === null ? "" : " kWh")
    }
    function setPeriod(n) {
        period = n
        if (selectedDay >= n) selectedDay = 0
    }
    function segmentBefore(sourceIndex, offset) {
        var sum = 0
        for (var j = 0; j < sourceIndex; j++) {
            var n = sources[j].days[offset]
            if (Fmt.validYield(n)) sum += n
        }
        return sum
    }

    Component.onCompleted: queueRefresh()
    Timer { id: refresh; interval: 120; onTriggered: detail.rebuild() }
    Timer { interval: 60000; repeat: true; running: true
        onTriggered: detail.referenceDate = new Date() }

    Item {
        visible: false; width: 0; height: 0
        Repeater {
            id: sourceRows
            model: VeQItemSortTableModel {
                filterFlags: VeQItemSortTableModel.FilterOffline
                dynamicSortFilter: true
                filterRole: VeQItemTableModel.UniqueIdRole
                filterRegExp: "^dbus/com\\.victronenergy\\.solarcharger\\."
                model: DBusServices
            }
            delegate: CustomOverviewSolarSource {
                entryUid: String(model.uid)
                onDaysChanged: detail.queueRefresh()
                onLabelChanged: detail.queueRefresh()
                onOnlineChanged: detail.queueRefresh()
                onEntryUidChanged: detail.queueRefresh()
            }
            onItemAdded: detail.queueRefresh()
            onItemRemoved: { detail.sources = []; detail.queueRefresh() }
        }
    }

    Item {
        anchors.fill: parent
        visible: detail.mpptUid === ""
    CustomOverviewDetailHeader {
        x: 6; y: 5; width: 468; height: 34
        title: "Solarertrag"
        subtitle: detail.sources.length + " MPPTs · DC-Reglerhistorie"
        reading: Fmt.grouped(detail.pvPower, 0, "W")
        accent: "#e5b969"
        onDismissed: detail.dismissed()
    }
    Row {
        x: 6; y: 43; width: 468; height: 39; spacing: 6
        CustomOverviewMetric {
            width: (parent.width - 24) / 5; height: parent.height
            caption: "AKTUELLER TAG"; reading: detail.reading(0); accent: "#e5b969"
        }
        CustomOverviewMetric {
            width: (parent.width - 24) / 5; height: parent.height
            caption: "VORIGER TAG"; reading: detail.reading(1)
        }
        CustomOverviewMetric {
            width: (parent.width - 24) / 5; height: parent.height
            caption: detail.period + " TAGE" + (detail.totals.partial ? " · TEIL" : "")
            reading: Fmt.format(detail.totals.value, 2, "kWh")
        }
        CustomOverviewMetric {
            width: (parent.width - 24) / 5; height: parent.height
            caption: "Ø " + detail.stats.count + " VOLLE TAGE"
            reading: Fmt.format(detail.stats.average, 2, "kWh")
        }
        CustomOverviewMetric {
            width: (parent.width - 24) / 5; height: parent.height
            caption: detail.stats.bestDay < 0 ? "BESTER TAG" : "MAX ≈ " + detail.dateLabel(detail.stats.bestDay).slice(0,-1)
            reading: Fmt.format(detail.stats.best, 2, "kWh")
        }
    }
    Rectangle {
        id: chart
        x: 6; y: 88; width: 468; height: detail.showWatchdog ? 100 : 122; radius: 7; color: "#192633"
        border.width: 1; border.color: "#293b4a"
        Text {
            x: 8; y: 7; width: 240; height: 13
            text: "Tagesertrag (kWh) · Datum ≈"; color: "#e5edf5"; font.pixelSize: 10
        }
        Row {
            x: 282; y: 3; width: 178; height: 23; spacing: 3
            Repeater {
                model: [7, 14, 30]
                delegate: Rectangle {
                    width: 56; height: 23; radius: 5
                    color: detail.period === modelData ? "#38566c" : "#26394a"
                    Text { anchors.centerIn: parent; text: modelData + " T"; color: "#e5edf5"; font.pixelSize: 11 }
                    MouseArea { anchors.fill: parent; preventStealing: false; onClicked: detail.setPeriod(modelData) }
                }
            }
        }
        Rectangle { x: 9; y: detail.showWatchdog ? 78 : 97; width: 450; height: 1; color: "#354655" }
        Row {
            x: 9; y: 27; width: 450; height: detail.showWatchdog ? 72 : 94
            Repeater {
                model: detail.period
                delegate: Item {
                    id: day
                    width: 450 / detail.period; height: detail.showWatchdog ? 72 : 94
                    readonly property real barHeight: detail.showWatchdog ? 30 : 49
                    readonly property real barBottom: detail.showWatchdog ? 51 : 70
                    property int offset: detail.period - 1 - index
                    property var point: detail.days[offset] || {value:null,partial:false}
                    property bool chosen: detail.selectedDay === offset
                    property real barWidth: Math.min(28, Math.max(5, width - 5))
                    Rectangle {
                        x: 1; y: 0; width: parent.width - 2; height: day.height - 2
                        color: day.chosen ? "#26394a" : "transparent"; radius: 4
                        border.color: day.chosen ? "#53758b" : "transparent"; border.width: 1
                    }
                    // Stack every reported MPPT value, not inferred splits.
                    Repeater {
                        model: detail.sources
                        delegate: Rectangle {
                            property var amount: modelData.days[day.offset]
                            width: day.barWidth
                            x: (day.width - width)/2
                            height: Fmt.validYield(amount) && amount > 0 ? day.barHeight * amount / detail.peak : 0
                            y: day.barBottom - day.barHeight * detail.segmentBefore(index, day.offset) / detail.peak - height
                            visible: height > 0
                            color: modelData.shade
                            Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                            Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        }
                    }
                    Rectangle {
                        visible: day.point.value === 0
                        x: (parent.width - day.barWidth)/2; y: day.barBottom - 2; width: day.barWidth; height: 2; color: "#91a6b8"
                    }
                    Text {
                        visible: detail.period <= 14 || day.point.value === null || day.point.partial
                        y: 1; width: parent.width; height: 16
                        text: day.point.value === null ? "–" : detail.period > 14 ? "*" :
                            Fmt.format(day.point.value, detail.period === 7 ? 2 : 1, "") + (day.point.partial ? "*" : "")
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: detail.period === 7 ? 10 : 9; fontSizeMode: Text.Fit; minimumPixelSize: 7
                        color: day.point.partial ? "#e5b969" : "#e5edf5"
                    }
                    Text {
                        // Sparse labels in 14/30 day views; tapping each bar reveals its date.
                        visible: detail.period === 7 || day.offset === 0 || day.offset % (detail.period === 14 ? 3 : 6) === 0
                        y: day.barBottom + (detail.showWatchdog ? 4 : 3); width: detail.period === 30 ? 34 : parent.width; height: 15
                        x: detail.period === 30 ? (day.offset === 0 ? parent.width - width : (parent.width-width)/2) : 0
                        text: detail.dateLabel(day.offset)
                        horizontalAlignment: Text.AlignHCenter
                        color: day.chosen ? "#e5b969" : "#91a6b8"
                        font.pixelSize: detail.period === 7 ? 10 : 8
                    }
                    MouseArea { anchors.fill: parent; preventStealing: false
                        onClicked: { detail.selectedDay = day.offset; detail.sourcePage = 0 } }
                }
            }
        }
    }
    Rectangle {
        x: 6; y: detail.showWatchdog ? 192 : 216; width: 468; height: detail.showWatchdog ? 43 : 50; radius: 7; color: "#192633"
        border.width: 1; border.color: "#293b4a"
        Text {
            x: 8; y: 3; width: 345; height: 13
            text: "≈ " + detail.dateLabel(detail.selectedDay) + " · " +
                  (detail.selectedDay === 0 ? "Aktueller Reglertag" : detail.selectedDay + " T. zurück") +
                  "  ·  " + detail.reading(detail.selectedDay)
            font.pixelSize: 11; color: "#e5edf5"; elide: Text.ElideRight
        }
        Text {
            x: 8; y: 17; width: 450; height: 15
            visible: detail.sources.length === 0
            text: "Keine Solarladeregler erkannt"; color: "#a5b7c8"; font.pixelSize: 11
        }
        Row {
            x: 8; y: 16; width: 452; height: 19; spacing: 6
            Repeater {
                model: detail.sourceSlice
                delegate: Rectangle {
                    id: sourceTile
                    width: (452 - 6) / 2; height: 19; radius: 4
                    color: sourceTap.pressed ? "#354655" : "#243442"
                    Rectangle { x: 5; y: 6; width: 8; height: 8; radius: 2; color: modelData.shade }
                    Text {
                        x: 17; width: parent.width - 31; height: parent.height
                        verticalAlignment: Text.AlignVCenter
                        text: modelData.label + "  " + Fmt.format(modelData.days[detail.selectedDay], 2, "kWh")
                        color: "#e5edf5"; font.pixelSize: 11; elide: Text.ElideRight
                    }
                    Text { x: parent.width - 13; width: 11; height: parent.height; verticalAlignment: Text.AlignVCenter
                        text: "›"; font.pixelSize: 15; color: "#a5b7c8" }
                    MouseArea {
                        id: sourceTap; anchors.fill: parent; preventStealing: false
                        onClicked: detail.openMppt(modelData)
                    }
                }
            }
        }
        Rectangle {
            visible: detail.sourcePages > 1
            x: 365; y: 1; width: 95; height: 15; radius: 3; color: "#293b49"
            Text { anchors.centerIn: parent; text: (detail.sourcePage+1) + "/" + detail.sourcePages + " ›"; font.pixelSize: 10; color: "#e5edf5" }
            MouseArea { anchors.fill: parent; preventStealing: false
                onClicked: detail.sourcePage = (detail.sourcePage+1) % detail.sourcePages }
        }
        Text {
            x: 8; y: detail.showWatchdog ? 34 : 36; width: 452; height: detail.showWatchdog ? 9 : 11
            text: "– fehlt · * Teilsumme · Datum geschätzt (Reglertage) · nur DC-MPPTs"
            font.pixelSize: detail.showWatchdog ? 8 : 9; color: "#91a6b8"; elide: Text.ElideRight
        }
    }
    }
    Rectangle {
        x: 6; y: 239; width: 468; height: 27; radius: 7
        visible: detail.showWatchdog && detail.mpptUid === ""
        color: "#192633"; border.color: detail.watchdog ? detail.watchdog.accent : "#91a6b8"
        CustomOverviewShield { x: 8; y: 6; width: 15; height: 15; accent: detail.watchdog.accent }
        Text { x: 29; y: 6; width: 162; height: 16; text: "SolarWatchdog"; color: "#e5edf5"; font.pixelSize: 11; font.bold: true }
        Text { x: 196; y: 6; width: 248; height: 15; horizontalAlignment: Text.AlignRight
            text: detail.watchdog.online ? detail.watchdog.shortText + " · " +
                  Fmt.format(detail.watchdog.onlineCount,0,"") + "/" + Fmt.format(detail.watchdog.expected,0,"") + " online · " +
                  Fmt.format(detail.watchdog.hits,0,"") + "/" + Fmt.format(detail.watchdog.required,0,"") + " Treffer" : "Offline"
            color: detail.watchdog.accent; font.pixelSize: 10; elide: Text.ElideRight }
        Text { x: 449; y: 3; text: "›"; font.pixelSize: 16; color: detail.watchdog.accent }
        MouseArea { anchors.fill: parent; preventStealing: false; onClicked: detail.watchdogRequested() }
    }
    // Keep source history and selection alive when opening one regulator.
    Loader {
        anchors.fill: parent
        active: detail.mpptUid !== ""
        visible: active
        z: 10
        sourceComponent: Component {
            CustomOverviewMpptDetail {
                uid: detail.mpptUid
                label: detail.chosenSource ? detail.chosenSource.label : detail.mpptLabel
                shade: detail.mpptShade
                sourceOnline: detail.chosenSource !== null && detail.chosenSource.online
                history: detail.chosenSource ? detail.chosenSource.days : []
                referenceDate: detail.referenceDate
                onDismissed: detail.mpptUid = ""
            }
        }
    }
}
