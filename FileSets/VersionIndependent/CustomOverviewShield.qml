import QtQuick 2
Canvas {
    id: icon
    property color accent: "#78c6a1"
    onAccentChanged: requestPaint()
    onAvailableChanged: if (available) requestPaint()
    onPaint: {
        var c=getContext("2d"); c.clearRect(0,0,width,height)
        c.save(); c.scale(width/16,height/16)
        c.lineWidth=1.2; c.strokeStyle=accent; c.lineJoin="round"; c.beginPath()
        c.moveTo(8,1); c.lineTo(14,4); c.lineTo(14,8); c.lineTo(12,12)
        c.lineTo(8,15); c.lineTo(4,12); c.lineTo(2,8); c.lineTo(2,4); c.closePath(); c.stroke()
        c.beginPath(); c.moveTo(5,8); c.lineTo(7,10); c.lineTo(11,6); c.stroke(); c.restore()
    }
}
