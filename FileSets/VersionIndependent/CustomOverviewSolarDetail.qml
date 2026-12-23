import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

Rectangle {
    id: detail
    color: "#0c141e"
    property var pvPower: null
    property var acPower: null
    signal dismissed()
    property var sources: []
    readonly property var days: Fmt.solarDays(sources)
    readonly property var week: Fmt.solarWeek(days)
    readonly property real peak: {
        var m = 0
        for (var i = 0; i < days.length; i++)
            if (Fmt.validYield(days[i].value)) m = Math.max(m, days[i].value)
        return Math.max(0.1, m)
    }
    property int selectedDay: 0
    property int sourcePage: 0
    readonly property int sourcePages: Math.max(1, Math.ceil(sources.length / 2))
    readonly property var sourceSlice: sources.slice(sourcePage * 2, sourcePage * 2 + 2)
    function queueRefresh() { if (refresh) refresh.restart() }
    function rebuild() {
        var rows = []
        for (var i = 0; i < sourceRows.count; i++) {
            var r = sourceRows.itemAt(i)
            if (r) rows.push({uid: r.entryUid, label: r.label, days: r.days})
        }
        rows.sort(function(a,b) { return a.label.localeCompare(b.label) || a.uid.localeCompare(b.uid) })
        sources = rows
        if (sourcePage >= sourcePages) sourcePage = 0
    }
    function dayName(d) { return d === 0 ? "Heute" : d === 1 ? "Gestern" : "−" + d + " T." }
    function reading(d) {
        return Fmt.format(days[d].value, 2, "") + (days[d].partial ? "*" : "") +
               (days[d].value === null ? "" : " kWh")
    }

    Component.onCompleted: queueRefresh()
    Timer { id: refresh; interval: 120; onTriggered: detail.rebuild() }

    // Same native DBusServices model and filtering API as GUI v1's ESS page.
    // MPPT service names and USB ports are discovered when the page is opened.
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
                onEntryUidChanged: detail.queueRefresh()
            }
            onItemAdded: detail.queueRefresh()
            onItemRemoved: { detail.sources = []; detail.queueRefresh() }
        }
    }

    CustomOverviewDetailHeader {
        x: 6; y: 5; width: 468; height: 34
        title: "Solarertrag"
        subtitle: sources.length + " erkannte MPPTs · DC-Historie"
        reading: Fmt.grouped(detail.pvPower, 0, "W")
        accent: "#e5b969"
        onDismissed: detail.dismissed()
    }
    Row {
        x: 6; y: 44; width: 468; height: 39; spacing: 6
        CustomOverviewMetric {
            width: (parent.width - 12) / 3; height: parent.height
            caption: "HEUTE · BISHER"; reading: detail.reading(0); accent: "#e5b969"
        }
        CustomOverviewMetric {
            width: (parent.width - 12) / 3; height: parent.height
            caption: "GESTERN"; reading: detail.reading(1)
        }
        CustomOverviewMetric {
            width: (parent.width - 12) / 3; height: parent.height
            caption: detail.week.partial ? "7 TAGE · TEILSUMME" : "7 TAGE · INKL. HEUTE"
            reading: Fmt.format(detail.week.value, 2, "kWh")
        }
    }
    Rectangle {
        id: chart
        x: 6; y: 89; width: 468; height: 116; radius: 7; color: "#192633"
        border.width: 1; border.color: "#293b4a"
        Text {
            x: 8; y: 4; width: 230; height: 12
            text: "Tagesertrag (kWh)"; color: "#e5edf5"; font.pixelSize: 10
        }
        Text {
            x: 238; y: 4; width: 222; height: 12
            horizontalAlignment: Text.AlignRight
            text: "Tag antippen für Aufteilung"; color: "#91a6b8"; font.pixelSize: 9
        }
        Rectangle { x: 9; y: 88; width: 450; height: 1; color: "#354655" }
        Row {
            x: 9; y: 18; width: 450; height: 96
            Repeater {
                model: 7
                delegate: Item {
                    id: day
                    width: 450 / 7; height: 96
                    property int offset: 6 - index
                    property var point: detail.days[offset]
                    property bool chosen: detail.selectedDay === offset
                    Rectangle {
                        x: 3; y: 0; width: parent.width - 6; height: 95
                        color: day.chosen ? "#26394a" : "transparent"; radius: 5
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 70 - height; width: 25
                        height: day.point.value === null ? 0 : Math.max(2, 50 * day.point.value / detail.peak)
                        visible: day.point.value !== null
                        radius: 3; color: day.point.partial ? "#ad8353" : day.offset === 0 ? "#e5b969" : "#6999b8"
                        Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                    }
                    Text {
                        y: 3; width: parent.width; height: 15
                        text: Fmt.format(day.point.value, 2, "") + (day.point.partial ? "*" : "")
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: 10; fontSizeMode: Text.Fit; minimumPixelSize: 8
                        color: "#e5edf5"
                    }
                    Text {
                        y: 74; width: parent.width; height: 17
                        text: detail.dayName(day.offset); horizontalAlignment: Text.AlignHCenter
                        color: day.chosen ? "#e5b969" : "#91a6b8"; font.pixelSize: 10
                    }
                    MouseArea { anchors.fill: parent; preventStealing: false
                        onClicked: { detail.selectedDay = day.offset; detail.sourcePage = 0 } }
                }
            }
        }
    }
    Rectangle {
        x: 6; y: 211; width: 468; height: 55; radius: 7; color: "#192633"
        border.width: 1; border.color: "#293b4a"
        Text {
            x: 8; y: 3; width: 350; height: 12
            text: detail.dayName(detail.selectedDay) + " · MPPT-Aufteilung"
            font.pixelSize: 10; color: "#91a6b8"
        }
        Text {
            x: 8; y: 17; width: 450; height: 18
            visible: detail.sources.length === 0
            text: "Keine Solarladeregler erkannt"
            color: "#a5b7c8"; font.pixelSize: 11
        }
        Row {
            x: 8; y: 15; width: 452; height: 22; spacing: 6
            Repeater {
                model: detail.sourceSlice
                delegate: Text {
                    width: (452 - 6) / 2; height: 22
                    verticalAlignment: Text.AlignVCenter
                    text: modelData.label + "  " + Fmt.format(modelData.days[detail.selectedDay], 2, "kWh")
                    color: "#e5edf5"; font.pixelSize: 12; elide: Text.ElideRight
                }
            }
        }
        Rectangle {
            visible: detail.sourcePages > 1
            x: 365; y: 1; width: 95; height: 14; radius: 3; color: "#293b49"
            Text { anchors.centerIn: parent; text: (detail.sourcePage+1) + "/" + detail.sourcePages + " ›"; font.pixelSize: 10; color: "#e5edf5" }
            MouseArea { anchors.fill: parent; preventStealing: false
                onClicked: detail.sourcePage = (detail.sourcePage+1) % detail.sourcePages }
        }
        Text {
            x: 8; y: 38; width: 452; height: 12
            text: "– fehlt · * Teilsumme · Reglertage, nur erkannte MPPTs (kein AC-Ertrag)"
            font.pixelSize: 9; color: "#91a6b8"; elide: Text.ElideRight
        }
    }
}
