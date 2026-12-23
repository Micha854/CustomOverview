import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

// Invisible delegate for one entry from the existing BatteryGuardGui service.
// No polling process and no writable settings.
Item {
    id: src
    visible: false
    width: 0
    height: 0
    property string entryUid: ""
    property string deviceKey: entryUid.split("/").pop()
    property string configPrefix: /^b[0-9a-f]{24}$/.test(deviceKey) ?
                                      "com.victronenergy.settings/Settings/BatteryGuard/Batteries/" + deviceKey : ""
    property string label: Fmt.text(deviceName, "Batterie")
    property string productName: Fmt.text(product, "")
    property string service: Fmt.serviceName(Fmt.text(serviceItem, ""))
    property bool physical: Fmt.number(virtualItem) === 0
    property bool available: Fmt.number(availableItem) === 1
    property bool monitored: Fmt.number(enabledItem) === 1
    property var minimum: Fmt.number(minSoc)
    property var resume: Fmt.number(resumeSoc)

    // Read each physical device once, including entries not on the visible page.
    property string livePrefix: physical && available ? service : ""
    readonly property bool liveConnected: livePrefix !== "" && Fmt.number(liveConnection) === 1
    readonly property var liveSoc: liveConnected && Fmt.validSoc(Fmt.number(liveCharge)) ? Fmt.number(liveCharge) : null
    readonly property var capacityAh: liveConnected ? Fmt.number(liveCapacity) : null
    readonly property var liveVoltage: liveConnected ? Fmt.number(liveVolts) : null
    readonly property var livePower: liveConnected ? Fmt.number(liveWatts) : null

    function field(path) { return livePrefix ? livePrefix + path : "" }
    VBusItem { id: liveConnection; bind: src.field("/Connected") }
    VBusItem { id: liveCharge; bind: src.field("/Soc") }
    VBusItem { id: liveCapacity; bind: src.field("/InstalledCapacity") }
    VBusItem { id: liveVolts; bind: src.field("/Dc/0/Voltage") }
    VBusItem { id: liveWatts; bind: src.field("/Dc/0/Power") }

    VBusItem { id: deviceName; bind: src.entryUid ? [src.entryUid, "/Name"] : "" }
    VBusItem { id: product; bind: src.entryUid ? [src.entryUid, "/Product"] : "" }
    VBusItem { id: serviceItem; bind: src.entryUid ? [src.entryUid, "/Service"] : "" }
    VBusItem { id: virtualItem; bind: src.entryUid ? [src.entryUid, "/Virtual"] : "" }
    VBusItem { id: availableItem; bind: src.entryUid ? [src.entryUid, "/Available"] : "" }
    VBusItem { id: enabledItem; bind: src.entryUid ? [src.entryUid, "/Enabled"] : "" }
    VBusItem { id: minSoc; bind: src.configPrefix ? src.configPrefix + "/MinSoc" : "" }
    VBusItem { id: resumeSoc; bind: src.configPrefix ? src.configPrefix + "/ResumeSoc" : "" }
}
