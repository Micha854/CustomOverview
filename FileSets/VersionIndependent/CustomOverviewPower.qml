import QtQuick 2

Rectangle {
    id: tile
    radius: 5
    property string caption: ""
    property string reading: "–"
    property string detail: ""

    Text {
        x: 8; y: 4; width: parent.width - 16; height: 12
        text: tile.caption
        color: "#a5b7c8"; font.bold: false; font.pixelSize: 10
        elide: Text.ElideRight
    }
    Text {
        x: 6; y: 15; width: parent.width - 12; height: 30
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        text: tile.reading
        font.bold: true; font.pixelSize: 26; fontSizeMode: Text.Fit; minimumPixelSize: 16
        color: "white"
    }
    Text {
        x: 5; y: 45; width: parent.width - 10; height: 11
        text: tile.detail
        font.pixelSize: 9
        horizontalAlignment: Text.AlignHCenter
        color: "#a5b7c8"; elide: Text.ElideRight
    }
}
