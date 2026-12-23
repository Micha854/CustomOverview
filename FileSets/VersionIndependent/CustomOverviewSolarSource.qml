import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

Item {
    id: src
    visible: false; width: 0; height: 0
    property string entryUid: ""
    readonly property string label: Fmt.text(customName, Fmt.text(product, entryUid.split(".").pop()))
    readonly property bool online: Fmt.number(connected) === 1
    readonly property var days: online ? [value(d0), value(d1), value(d2), value(d3), value(d4), value(d5), value(d6)] :
                                        [null, null, null, null, null, null, null]
    function value(item) {
        var n = Fmt.number(item)
        return Fmt.validYield(n) ? n : null
    }
    VBusItem { id: customName; bind: [src.entryUid, "/CustomName"] }
    VBusItem { id: product; bind: [src.entryUid, "/ProductName"] }
    VBusItem { id: connected; bind: [src.entryUid, "/Connected"] }
    VBusItem { id: d0; bind: [src.entryUid, "/History/Daily/0/Yield"] }
    VBusItem { id: d1; bind: [src.entryUid, "/History/Daily/1/Yield"] }
    VBusItem { id: d2; bind: [src.entryUid, "/History/Daily/2/Yield"] }
    VBusItem { id: d3; bind: [src.entryUid, "/History/Daily/3/Yield"] }
    VBusItem { id: d4; bind: [src.entryUid, "/History/Daily/4/Yield"] }
    VBusItem { id: d5; bind: [src.entryUid, "/History/Daily/5/Yield"] }
    VBusItem { id: d6; bind: [src.entryUid, "/History/Daily/6/Yield"] }
}
