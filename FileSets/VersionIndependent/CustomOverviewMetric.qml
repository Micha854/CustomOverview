import QtQuick 2

Rectangle {
    id: metric
    property string caption: ""
    property string reading: "–"
    property color accent: "#e5edf5"
    radius: 6
    color: "#192633"
    border.width: 1; border.color: "#293b4a"
    Text {
        x: 7; y: 3; width: parent.width - 14; height: 12
        text: metric.caption; color: "#91a6b8"
        font.pixelSize: 9; elide: Text.ElideRight
    }
    Text {
        x: 7; y: 15; width: parent.width - 14; height: parent.height - 17
        text: metric.reading; color: metric.accent
        font.pixelSize: 17; fontSizeMode: Text.Fit; minimumPixelSize: 11
        font.weight: Font.DemiBold; verticalAlignment: Text.AlignVCenter
    }
}
