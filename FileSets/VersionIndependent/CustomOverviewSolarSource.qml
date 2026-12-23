import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

Item {
    id: src
    visible: false; width: 0; height: 0
    property string entryUid: ""
    readonly property string label: Fmt.text(customName, Fmt.text(product, entryUid.split(".").pop()))
    readonly property bool online: Fmt.number(connected) === 1
    readonly property var days: online ? [value(d0), value(d1), value(d2), value(d3), value(d4), value(d5), value(d6), value(d7), value(d8), value(d9), value(d10), value(d11), value(d12), value(d13), value(d14), value(d15), value(d16), value(d17), value(d18), value(d19), value(d20), value(d21), value(d22), value(d23), value(d24), value(d25), value(d26), value(d27), value(d28), value(d29)] : [null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null]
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
    VBusItem { id: d7; bind: [src.entryUid, "/History/Daily/7/Yield"] }
    VBusItem { id: d8; bind: [src.entryUid, "/History/Daily/8/Yield"] }
    VBusItem { id: d9; bind: [src.entryUid, "/History/Daily/9/Yield"] }
    VBusItem { id: d10; bind: [src.entryUid, "/History/Daily/10/Yield"] }
    VBusItem { id: d11; bind: [src.entryUid, "/History/Daily/11/Yield"] }
    VBusItem { id: d12; bind: [src.entryUid, "/History/Daily/12/Yield"] }
    VBusItem { id: d13; bind: [src.entryUid, "/History/Daily/13/Yield"] }
    VBusItem { id: d14; bind: [src.entryUid, "/History/Daily/14/Yield"] }
    VBusItem { id: d15; bind: [src.entryUid, "/History/Daily/15/Yield"] }
    VBusItem { id: d16; bind: [src.entryUid, "/History/Daily/16/Yield"] }
    VBusItem { id: d17; bind: [src.entryUid, "/History/Daily/17/Yield"] }
    VBusItem { id: d18; bind: [src.entryUid, "/History/Daily/18/Yield"] }
    VBusItem { id: d19; bind: [src.entryUid, "/History/Daily/19/Yield"] }
    VBusItem { id: d20; bind: [src.entryUid, "/History/Daily/20/Yield"] }
    VBusItem { id: d21; bind: [src.entryUid, "/History/Daily/21/Yield"] }
    VBusItem { id: d22; bind: [src.entryUid, "/History/Daily/22/Yield"] }
    VBusItem { id: d23; bind: [src.entryUid, "/History/Daily/23/Yield"] }
    VBusItem { id: d24; bind: [src.entryUid, "/History/Daily/24/Yield"] }
    VBusItem { id: d25; bind: [src.entryUid, "/History/Daily/25/Yield"] }
    VBusItem { id: d26; bind: [src.entryUid, "/History/Daily/26/Yield"] }
    VBusItem { id: d27; bind: [src.entryUid, "/History/Daily/27/Yield"] }
    VBusItem { id: d28; bind: [src.entryUid, "/History/Daily/28/Yield"] }
    VBusItem { id: d29; bind: [src.entryUid, "/History/Daily/29/Yield"] }
}
