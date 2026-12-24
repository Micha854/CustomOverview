import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

Rectangle {
    id: detail
    color: "#0c141e"
    signal dismissed()
    property string uid: ""
    property string label: "Solarladeregler"
    property color shade: "#78c6a1"
    property bool sourceOnline: false
    property var history: []
    property date referenceDate: new Date()
    property int period: 7
    property int selectedDay: 0
    readonly property var days: Fmt.solarDays(sourceOnline ? [{days:history}] : [], period)
    readonly property var power: detail.val(pvPower)
    readonly property var volts: detail.val(pvVoltage)
    readonly property var amps: Fmt.pvCurrent(detail.val(pvAmps), power, volts)
    readonly property var error: detail.val(errorCode)
    readonly property var chargeState: detail.val(stateItem)
    readonly property real peak: {
        var max = 0.1
        for (var i=0; i<days.length; i++)
            if (Fmt.validYield(days[i].value)) max = Math.max(max,days[i].value)
        return max
    }
    function field(path) { return Fmt.solarUid(uid) ? [uid,path] : "" }
    function val(item) { return sourceOnline ? Fmt.number(item) : null }
    function dayValue(d) {
        return sourceOnline && Fmt.validYield(history[d]) ? history[d] : null
    }
    function dateLabel(d) {
        var t = new Date(referenceDate.getTime())
        t.setDate(t.getDate()-d)
        return Qt.formatDate(t,"dd.MM.")
    }
    VBusItem { id: pvPower; bind: detail.field("/Yield/Power") }
    VBusItem { id: pvVoltage; bind: detail.field("/Pv/V") }
    VBusItem { id: pvAmps; bind: detail.field("/Pv/I") }
    VBusItem { id: dcVoltage; bind: detail.field("/Dc/0/Voltage") }
    VBusItem { id: dcCurrent; bind: detail.field("/Dc/0/Current") }
    VBusItem { id: stateItem; bind: detail.field("/State") }
    VBusItem { id: errorCode; bind: detail.field("/ErrorCode") }
    VBusItem { id: maxPower; bind: detail.field("/History/Daily/0/MaxPower") }
    CustomOverviewDetailHeader {
        x: 6; y: 5; width: 468; height: 34
        title: detail.label
        subtitle: !detail.sourceOnline ? "Nicht verbunden" : Fmt.mpptState(detail.chargeState) +
            (detail.error === null ? " · Fehlercode –" : detail.error === 0 ? " · Kein Fehler" : " · Fehler " + detail.error)
        reading: Fmt.grouped(detail.power,0,"W")
        accent: detail.error !== null && detail.error > 0 ? "#df786c" :
            Fmt.flowActive(detail.power) ? "#78c6a1" : "#91a6b8"
        onDismissed: detail.dismissed()
    }
    Row {
        x: 6; y: 43; width: 468; height: 38; spacing: 6
        CustomOverviewMetric { width: 112.5; height: parent.height; caption: "PV-SPANNUNG"; reading: Fmt.format(detail.volts,2,"V") }
        CustomOverviewMetric { width: 112.5; height: parent.height; caption: "PV-STROM"
            reading: (detail.amps.estimated ? "≈ " : "") + Fmt.format(detail.amps.value,2,"A") }
        CustomOverviewMetric { width: 112.5; height: parent.height; caption: "BATTERIE (V)"; reading: Fmt.format(detail.val(dcVoltage),2,"V") }
        CustomOverviewMetric { width: 112.5; height: parent.height; caption: "LADESTROM"; reading: Fmt.format(detail.val(dcCurrent),2,"A") }
    }
    Row {
        x: 6; y: 87; width: 468; height: 38; spacing: 6
        CustomOverviewMetric { width: 152; height: parent.height; caption: "AKTUELLER REGLERTAG"; reading: Fmt.format(detail.dayValue(0),2,"kWh"); accent: detail.shade }
        CustomOverviewMetric { width: 152; height: parent.height; caption: "VORIGER TAG"; reading: Fmt.format(detail.dayValue(1),2,"kWh") }
        CustomOverviewMetric { width: 152; height: parent.height; caption: "MAX. LADELEISTUNG"; reading: Fmt.grouped(detail.val(maxPower),0,"W") }
    }
    Rectangle {
        x: 6; y: 131; width: 468; height: 115; radius: 7; color: "#192633"
        border.width: 1; border.color: "#293b4a"
        Text { x: 8; y: 6; width: 260; height: 15; text: "Tagesertrag (kWh) · Datum ≈"; font.pixelSize: 11; color: "#e5edf5" }
        Row {
            x: 282; y: 3; width: 178; height: 23; spacing: 3
            Repeater {
                model: [7,14,30]
                delegate: Rectangle {
                    width: 56; height: 23; radius: 5
                    color: detail.period === modelData ? "#38566c" : "#26394a"
                    Text { anchors.centerIn: parent; text: modelData + " T"; color: "#e5edf5"; font.pixelSize: 11 }
                    MouseArea { anchors.fill: parent; preventStealing: false
                        onClicked: { detail.period = modelData; if (detail.selectedDay >= modelData) detail.selectedDay = 0 } }
                }
            }
        }
        Rectangle { x: 9; y: 92; width: 450; height: 1; color: "#354655" }
        Row {
            x: 9; y: 28; width: 450; height: 84
            Repeater {
                model: detail.period
                delegate: Item {
                    id: day
                    width: 450 / detail.period; height: 84
                    property int offset: detail.period - 1 - index
                    property var amount: detail.dayValue(offset)
                    property bool chosen: detail.selectedDay === offset
                    Rectangle {
                        x: 1; width: parent.width - 2; height: 82; radius: 4
                        color: day.chosen ? "#26394a" : "transparent"
                        border.width: 1; border.color: day.chosen ? "#53758b" : "transparent"
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(24, Math.max(5, parent.width-5))
                        height: day.amount === null ? 0 : day.amount === 0 ? 2 : 43 * day.amount / detail.peak
                        y: 64 - height; radius: 2; color: day.amount === 0 ? "#91a6b8" : detail.shade
                        Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    }
                    Text {
                        visible: detail.period <= 14 || day.amount === null
                        width: parent.width; height: 15; y: 1
                        text: Fmt.format(day.amount,detail.period === 7 ? 2 : 1,"")
                        horizontalAlignment: Text.AlignHCenter; color: "#e5edf5"
                        font.pixelSize: 10; fontSizeMode: Text.Fit; minimumPixelSize: 7
                    }
                    Text {
                        visible: detail.period === 7 || day.offset === 0 || day.offset % (detail.period === 14 ? 3 : 6) === 0
                        y: 67; width: detail.period === 30 ? 34 : parent.width; height: 15
                        x: detail.period === 30 ? (day.offset === 0 ? parent.width - width : (parent.width-width)/2) : 0
                        text: detail.dateLabel(day.offset)
                        horizontalAlignment: Text.AlignHCenter
                        color: day.chosen ? detail.shade : "#91a6b8"; font.pixelSize: detail.period === 7 ? 10 : 8
                    }
                    MouseArea { anchors.fill: parent; preventStealing: false; onClicked: detail.selectedDay = day.offset }
                }
            }
        }
    }
    Text {
        x: 6; y: 250; width: 468; height: 17
        text: "≈ " + detail.dateLabel(detail.selectedDay) + " · " + Fmt.format(detail.dayValue(detail.selectedDay),2,"kWh") +
              "     ·     " + (detail.amps.estimated ? "≈ PV-Strom = Leistung / Spannung" : "Datum geschätzt · – fehlt")
        font.pixelSize: 10; color: "#a5b7c8"; elide: Text.ElideRight
    }
}
