import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

Rectangle {
    id: detail
    color: "#0c141e"
    signal dismissed()
    property var totalPower: null
    property var inputPower: null
    property var outputPower: null
    property var phasePowers: [null,null,null]
    CustomOverviewDetailHeader {
        x: 6; y: 5; width: 468; height: 34
        title: "AC-Verbrauch"; subtitle: "AC-Lasten am Ein- und Ausgang"
        reading: Fmt.grouped(detail.totalPower,0,"W")
        onDismissed: detail.dismissed()
    }
    Row {
        x: 6; y: 44; width: 468; height: 45; spacing: 6
        CustomOverviewMetric { width: 231; height: parent.height; caption: "AC-IN · NICHT ESSENTIELL"; reading: Fmt.grouped(detail.inputPower,0,"W") }
        CustomOverviewMetric { width: 231; height: parent.height; caption: "AC-OUT · ESSENTIELL"; reading: Fmt.grouped(detail.outputPower,0,"W") }
    }
    Rectangle {
        x: 6; y: 95; width: 468; height: 147; radius: 7; color: "#192633"
        border.width: 1; border.color: "#293b4a"
        Text { x: 9; y: 5; width: 50; height: 16; text: "PHASE"; color: "#91a6b8"; font.pixelSize: 10 }
        Row {
            x: 75; y: 5; width: 385; height: 16
            Repeater { model: ["GESAMT","AC-IN","AC-OUT"]
                delegate: Text { width: 385/3; height: 16; text: modelData; color: "#91a6b8"; font.pixelSize: 10; horizontalAlignment: Text.AlignRight } }
        }
        Column {
            x: 8; y: 24; width: 452; height: 115; spacing: 2
            Repeater {
                model: 3
                delegate: Rectangle {
                    id: phase
                    width: 452; height: 36; radius: 4; color: "#243442"
                    property string name: "L" + (index+1)
                    property var total: detail.phasePowers[index]
                    VBusItem { id: inLoad; bind: "com.victronenergy.system/Ac/ConsumptionOnInput/" + phase.name + "/Power" }
                    VBusItem { id: outLoad; bind: "com.victronenergy.system/Ac/ConsumptionOnOutput/" + phase.name + "/Power" }
                    Text { x: 8; width: 53; height: parent.height; verticalAlignment: Text.AlignVCenter; text: phase.name; font.pixelSize: 14; color: "#e5edf5" }
                    Row {
                        x: 67; width: 377; height: parent.height
                        Repeater {
                            model: [phase.total,Fmt.number(inLoad),Fmt.number(outLoad)]
                            delegate: Text { width: 377/3; height: parent.height; text: Fmt.grouped(modelData,0,"W"); color: "#e5edf5"; font.pixelSize: 15; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignRight; fontSizeMode: Text.Fit; minimumPixelSize: 10 }
                        }
                    }
                }
            }
        }
    }
    Text { x: 6; y: 249; width: 468; height: 16; text: "Nur AC-Verbrauch · fehlende Phasendaten werden nicht berechnet."; color: "#91a6b8"; font.pixelSize: 10 }
}
