import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

Rectangle {
    id: card
    property var battery: null
    signal detailsRequested()
    readonly property var guardMin: battery && battery.monitored ? battery.minimum : null
    readonly property var guardResume: battery && battery.monitored ? battery.resume : null
    property bool bridgeOnline: false
    property bool animate: false
    property bool individualLimits: false
    property real referenceVoltage: 48
    property color accent: "#63b5ed"
    readonly property string prefix: battery && bridgeOnline && battery.available ? battery.service : ""
    readonly property bool online: prefix !== "" && battery && battery.liveConnected
    readonly property var charge: online ? battery.liveSoc : null
    readonly property var watts: online ? battery.livePower : null
    readonly property var cap: online ? battery.capacityAh : null
    readonly property var volts: online ? battery.liveVoltage : null
    readonly property var energy: cap !== null && cap > 0 && volts !== null && volts >= 40 && volts <= 60 ?
                                  cap * referenceVoltage / 1000 : null
    readonly property var cellDelta: online ? Fmt.delta(Fmt.number(cellMin), Fmt.number(cellMax)) : null
    readonly property color ringColor: !online || charge === null ? "#354655" :
        battery.monitored && Fmt.validSoc(battery.resume) && charge < battery.resume ? "#e4ae65" : watts !== null && watts < -5 ? "#78c6a1" : accent
    property real displayedSoc: charge === null ? 0 : charge
    Behavior on displayedSoc {
        enabled: card.animate && card.charge !== null
        NumberAnimation { duration: 350; easing.type: Easing.OutCubic }
    }

    radius: 8
    border.width: 1
    border.color: "#293b4a"
    color: "#192633"
    clip: true

    function field(path) { return prefix ? prefix + path : "" }
    VBusItem { id: current; bind: card.field("/Dc/0/Current") }
    VBusItem { id: temperature; bind: card.field("/Dc/0/Temperature") }
    VBusItem { id: cellMin; bind: card.field("/System/MinCellVoltage") }
    VBusItem { id: cellMax; bind: card.field("/System/MaxCellVoltage") }

    Text {
        x: 10; y: 4; width: parent.width - 91; height: 17
        text: card.battery ? Fmt.shortBatteryName(card.battery.label, card.battery.productName) : "Kein Speicher erkannt"
        font.pixelSize: 12; font.weight: Font.DemiBold
        color: "#e5edf5"; elide: Text.ElideRight
    }
    Text {
        x: parent.width - 79; y: 5; width: 58; height: 15
        horizontalAlignment: Text.AlignRight
        text: card.energy === null ? Fmt.format(card.cap, 0, "Ah") : Fmt.format(card.energy, 1, "kWh")
        font.pixelSize: 10; color: "#91a6b8"
        elide: Text.ElideRight
    }

    Text {
        anchors.right: parent.right; anchors.rightMargin: 5
        y: 3; width: 11; height: 18
        text: card.battery ? "›" : ""
        color: "#91a6b8"; font.pixelSize: 16
        horizontalAlignment: Text.AlignHCenter
    }
    Rectangle {
        x: 4; y: 8; width: 3; height: 8; radius: 1.5; color: card.ringColor
    }
    // One small Canvas per ring, repainted only on SOC or colour changes.
    // No continuous animation when the ring's SOC is stable.
    Item {
        x: 10; y: 24; width: 84; height: 84
        Canvas {
            id: ring
            anchors.fill: parent
            renderTarget: Canvas.Image
            antialiasing: true
            onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.lineWidth = 5
                ctx.lineCap = "round"
                ctx.strokeStyle = "#354655"
                ctx.beginPath()
                ctx.arc(42, 42, 36, 0, Math.PI * 2, false)
                ctx.stroke()
                if (card.charge !== null && card.displayedSoc > 0) {
                    ctx.strokeStyle = card.ringColor
                    ctx.beginPath()
                    ctx.arc(42, 42, 36, -Math.PI / 2,
                            -Math.PI / 2 + Math.PI * 2 * Math.min(100, card.displayedSoc) / 100, false)
                    ctx.stroke()
                }
                // Independent configured SOC markers (not BMS trip limits).
                if (card.online) {
                    var marks = [card.guardMin, card.guardResume]
                    for (var i = 0; i < marks.length; i++) {
                        if (!Fmt.validSoc(marks[i])) continue
                        var a = marks[i] * Math.PI*2/100 - Math.PI/2
                        ctx.strokeStyle = i === 0 ? "#e4ae65" : "#b9d1e2"
                        ctx.lineWidth = 1.5
                        ctx.beginPath()
                        ctx.moveTo(42+31*Math.cos(a),42+31*Math.sin(a))
                        ctx.lineTo(42+41*Math.cos(a),42+41*Math.sin(a))
                        ctx.stroke()
                    }
                }
            }
            onAvailableChanged: if (available) requestPaint()
            Connections {
                target: card
                function onDisplayedSocChanged() { ring.requestPaint() }
                function onChargeChanged() { ring.requestPaint() }
                function onRingColorChanged() { ring.requestPaint() }
                function onGuardMinChanged() { ring.requestPaint() }
                function onGuardResumeChanged() { ring.requestPaint() }
                function onOnlineChanged() { ring.requestPaint() }
                function onAnimateChanged() { if (card.animate) ring.requestPaint() }
            }
        }
        Rectangle {
            id: chargePulse
            width: 5; height: 5; radius: 2.5; color: "#e1f4ff"
            visible: card.animate && card.online && card.watts !== null && card.watts > 5 && card.charge !== null && card.charge > 0
            property real phase: 0
            x: 42 + 36 * Math.cos(-Math.PI/2 + phase * Math.PI*2 * card.displayedSoc/100) - width/2
            y: 42 + 36 * Math.sin(-Math.PI/2 + phase * Math.PI*2 * card.displayedSoc/100) - height/2
            NumberAnimation on phase { from: 0; to: 1; duration: 1600; loops: Animation.Infinite; running: chargePulse.visible }
        }
        Text {
            x: 9; y: 23; width: 66; height: 28
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            text: Fmt.format(card.charge, 1, "")
            font.pixelSize: 22; fontSizeMode: Text.Fit; minimumPixelSize: 14
            font.weight: Font.DemiBold; color: "#f1f5f9"
        }
        Text {
            x: 0; y: 50; width: parent.width; height: 14
            horizontalAlignment: Text.AlignHCenter
            text: card.charge === null ? "" : "%"
            font.pixelSize: 11; color: "#91a6b8"
        }
    }

    Text {
        x: 108; y: 24; width: parent.width - 118; height: 29
        color: "#f1f5f9"; font.pixelSize: 21; font.weight: Font.DemiBold
        fontSizeMode: Text.Fit; minimumPixelSize: 13
        text: Fmt.grouped(card.watts, 0, "W", true)
    }
    Rectangle {
        x: 108; y: 52; width: parent.width - 118; height: 15; radius: 7
        color: "#293b49"
    }
    Text {
        x: 108; y: 53; width: parent.width - 118; height: 13
        horizontalAlignment: Text.AlignHCenter
        color: card.watts !== null && Math.abs(card.watts) > 5 ? card.ringColor : "#a5bacb"; font.pixelSize: 10
        text: !card.online ? "Nicht verfügbar" : card.watts === null ? "–" :
              card.watts > 5 ? "Laden" : card.watts < -5 ? "Entladen" : "Standby"
    }
    Text {
        x: 108; y: 70; width: 60; height: 14
        text: "Spannung"; color: "#a5b7c8"; font.pixelSize: 10
    }
    Text {
        x: 165; y: 70; width: parent.width - 175; height: 14
        horizontalAlignment: Text.AlignRight; text: Fmt.format(card.volts, 2, "V")
        font.pixelSize: 11; color: "#e5edf5"; fontSizeMode: Text.Fit; minimumPixelSize: 9
    }
    Text {
        x: 108; y: 85; width: 56; height: 13
        text: "Strom"; color: "#a5b7c8"; font.pixelSize: 10
    }
    Text {
        x: 165; y: 85; width: parent.width - 175; height: 13
        horizontalAlignment: Text.AlignRight
        text: Fmt.signed(card.online ? Fmt.number(current) : null, 1, "A")
        font.pixelSize: 11; color: "#e5edf5"; fontSizeMode: Text.Fit; minimumPixelSize: 9
    }
    Text {
        x: 108; y: 99; width: parent.width - 118; height: 11
        text: !card.online ? "" : !card.battery.monitored ? "Nicht überwacht" :
            card.individualLimits ? Fmt.format(card.battery.minimum, 0, "%") + " / " + Fmt.format(card.battery.resume, 0, "%") : ""
        color: "#91a6b8"; font.pixelSize: 9; elide: Text.ElideRight
    }
    Rectangle { x: 10; y: 110; width: parent.width - 20; height: 1; color: "#354655" }
    Text {
        x: 10; y: 115; width: parent.width / 2 - 10; height: 13
        color: "#a5b7c8"; font.pixelSize: 10
        text: "Δ Zelle: " + Fmt.format(card.cellDelta, 0, "mV")
        elide: Text.ElideRight
    }
    Text {
        x: parent.width / 2; y: 115; width: parent.width / 2 - 10; height: 13
        horizontalAlignment: Text.AlignRight
        color: "#a5b7c8"; font.pixelSize: 10
        text: Fmt.format(card.online ? Fmt.number(temperature) : null, 1, "°C")
        elide: Text.ElideRight
    }
    MouseArea {
        anchors.fill: parent
        enabled: !!card.battery
        preventStealing: false
        onClicked: card.detailsRequested()
    }
}
