import QtQuick 2

Rectangle {
    id: tile
    radius: 7
    border.color: "#293b4a"
    border.width: 1
    property string symbol: "grid"
    property string caption: ""
    property string reading: "–"
    property color readingColor: "#e5edf5"
    property string detail: ""
    property bool clickable: false
    property bool watchdogVisible: false
    property string watchdogText: ""
    property color watchdogColor: "#91a6b8"
    signal activated()
    signal watchdogRequested()

    Canvas {
        x: 8; y: 3; width: 15; height: 15
        onPaint: {
            var c = getContext("2d"); c.clearRect(0,0,width,height)
            c.strokeStyle = tile.symbol === "solar" ? "#e5b969" : "#72b9f1"; c.lineWidth = 1.2
            c.beginPath()
            if (tile.symbol === "solar") {
                c.arc(7.5,7.5,3.2,0,Math.PI*2)
                for (var i=0;i<8;i++) { var a=i*Math.PI/4; c.moveTo(7.5+5*Math.cos(a),7.5+5*Math.sin(a)); c.lineTo(7.5+7*Math.cos(a),7.5+7*Math.sin(a)) }
            } else if (tile.symbol === "house") {
                c.moveTo(1,7); c.lineTo(7.5,1); c.lineTo(14,7); c.moveTo(3,6); c.lineTo(3,13); c.lineTo(12,13); c.lineTo(12,6)
            } else { c.moveTo(2,14); c.lineTo(7.5,1); c.lineTo(13,14); c.moveTo(4,5); c.lineTo(11,5); c.moveTo(3,9); c.lineTo(12,9) }
            c.stroke()
        }
    }
    Text {
        x: 27; y: 4; width: parent.width - (tile.clickable ? 46 : 35); height: 12
        text: tile.caption
        color: "#a5b7c8"; font.bold: false; font.pixelSize: 10
        elide: Text.ElideRight
    }
    Text {
        x: 6; y: 14; width: parent.width - 12; height: 25
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        text: tile.reading
        font.weight: Font.DemiBold; font.pixelSize: 23; fontSizeMode: Text.Fit; minimumPixelSize: 16
        color: tile.readingColor
    }
    Text {
        x: 5; y: 39; width: tile.watchdogVisible ? parent.width - 65 : parent.width - 10; height: 11
        text: tile.detail
        font.pixelSize: 9
        horizontalAlignment: tile.watchdogVisible ? Text.AlignLeft : Text.AlignHCenter
        color: "#a5b7c8"; elide: Text.ElideRight
    }
    Text {
        visible: tile.clickable
        anchors.right: parent.right; anchors.rightMargin: 5
        y: 1; text: "›"; color: "#91a6b8"; font.pixelSize: 16
    }
    MouseArea {
        anchors.fill: parent
        enabled: tile.clickable
        preventStealing: false
        onClicked: tile.activated()
    }
    Item {
        visible: tile.watchdogVisible
        x: tile.width - 60; y: 36; width: 58; height: 15
        Rectangle { x: 0; y: 3; width: 1; height: 10; color: "#354655" }
        CustomOverviewShield { x: 4; y: 3; width: 10; height: 10; accent: tile.watchdogColor }
        Text { x: 16; y: 0; width: 40; height: 15; verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignRight; text: tile.watchdogText; color: tile.watchdogColor
            font.pixelSize: 8; fontSizeMode: Text.Fit; minimumPixelSize: 7; elide: Text.ElideRight }
        MouseArea { anchors.fill: parent; preventStealing: false; onClicked: tile.watchdogRequested() }
    }
}
