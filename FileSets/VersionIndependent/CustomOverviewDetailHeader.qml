import QtQuick 2

Item {
    id: header
    property string title: ""
    property string subtitle: ""
    property string reading: ""
    property color accent: "#63b5ed"
    signal dismissed()
    Rectangle {
        x: 0; y: 1; width: 42; height: parent.height - 2
        radius: 7; color: back.pressed ? "#354655" : "#192633"
        Text {
            anchors.centerIn: parent
            text: "‹"; font.pixelSize: 28; color: "#e5edf5"
        }
        MouseArea {
            id: back
            anchors.fill: parent
            preventStealing: false
            onClicked: header.dismissed()
        }
    }
    Text {
        x: 51; y: 0; width: parent.width - 170; height: 20
        text: header.title; color: "#e5edf5"
        font.pixelSize: 16; font.weight: Font.DemiBold
        elide: Text.ElideRight
    }
    Text {
        x: 51; y: 20; width: parent.width - 170; height: 13
        text: header.subtitle; color: "#91a6b8"
        font.pixelSize: 10; elide: Text.ElideRight
    }
    Text {
        anchors.right: parent.right; anchors.rightMargin: 3
        y: 3; width: 112; height: 27
        horizontalAlignment: Text.AlignRight
        verticalAlignment: Text.AlignVCenter
        text: header.reading; color: header.accent
        font.pixelSize: 22; fontSizeMode: Text.Fit; minimumPixelSize: 13
        font.weight: Font.DemiBold
    }
}
