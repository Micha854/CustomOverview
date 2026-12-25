import QtQuick 2
import com.victron.velib 1.0
import "CustomOverviewFormat.js" as Fmt

Item {
    id: src
    visible: false; width: 0; height: 0
    readonly property string prefix: "com.victronenergy.solarwatchdog"
    // Use the PackageManager's installed version, not its downloaded version.
    // Preserve the last confirmed state while PackageManager restarts.
    property bool packageInstalled: false
    readonly property bool servicePresent: connected.valid
    readonly property bool showWatchdog: packageInstalled || servicePresent
    readonly property var packageCount: Fmt.number(pmCount)
    function queuePackageCheck() { if (packageRefresh) packageRefresh.restart() }
    function checkPackage() {
        var rows = []
        for (var i = 0; i < packageRows.count; i++) {
            var row = packageRows.itemAt(i)
            rows.push(row ? {name: row.pkgName, version: row.installedVersion} : null)
        }
        var state = Fmt.packageInstallState(rows, packageCount, "SolarWatchdog")
        if (state !== null) packageInstalled = state
    }
    onPackageCountChanged: queuePackageCheck()
    Component.onCompleted: queuePackageCheck()
    Timer { id: packageRefresh; interval: 350; repeat: false; onTriggered: src.checkPackage() }
    VBusItem { id: pmCount; bind: "com.victronenergy.settings/Settings/PackageManager/Count" }
    Repeater {
        id: packageRows
        model: src.packageCount === null ? 0 : Math.max(0, Math.min(256, Math.floor(src.packageCount)))
        delegate: Item {
            id: pkg
            readonly property string pkgName: Fmt.text(nameItem, "")
            readonly property var installedVersion: versionItem.valid && typeof versionItem.value === "string" ?
                versionItem.value : null
            VBusItem { id: nameItem; bind: "com.victronenergy.settings/Settings/PackageManager/" + index + "/PackageName" }
            VBusItem { id: versionItem; bind: pkg.pkgName === "SolarWatchdog" ?
                "com.victronenergy.packageManager/Package/" + index + "/InstalledVersion" : "" }
            onPkgNameChanged: src.queuePackageCheck()
            onInstalledVersionChanged: src.queuePackageCheck()
        }
        onItemAdded: src.queuePackageCheck()
        onItemRemoved: src.queuePackageCheck()
    }
    property real nowEpoch: Date.now()/1000
    readonly property var lastEpoch: Fmt.number(lastEpochItem)
    readonly property bool online: Fmt.number(connected) === 1 && lastEpoch !== null &&
        lastEpoch > 0 && Math.abs(nowEpoch-lastEpoch) <= 120
    readonly property string watchState: online ? Fmt.text(stateItem,"UNKNOWN") : "UNKNOWN"
    readonly property string message: online ? Fmt.text(detailItem,"Unbekannt") : "Watchdog nicht erreichbar / Status veraltet"
    readonly property var onlineCount: online ? Fmt.number(onlineItem) : null
    readonly property var expected: online ? Fmt.number(expectedItem) : null
    readonly property var hits: online ? Fmt.number(hitsItem) : null
    readonly property var required: online ? Fmt.number(requiredItem) : null
    readonly property var attempts: online ? Fmt.number(attemptsItem) : null
    readonly property var maxAttempts: online ? Fmt.number(maxAttemptsItem) : null
    readonly property bool armed: online && Fmt.number(autoItem) === 1
    readonly property string lastCheck: online ? Fmt.text(lastCheckItem,"–") : "–"
    readonly property string lastReboot: online ? Fmt.text(lastRebootItem,"–") : "–"
    readonly property int logCount: online ? Math.max(0,Math.min(40,Fmt.number(logCountItem) || 0)) : 0
    readonly property color accent: watchState === "ERROR" ? "#df786c" :
        watchState === "WARN" || (watchState === "OK" && !armed) ? "#e4ae65" :
        watchState === "OK" ? "#78c6a1" : "#91a6b8"
    readonly property string shortText: watchState === "ERROR" ? "Fehler" :
        watchState === "WARN" ? "Warnung" : watchState === "OK" ?
        (armed ? Fmt.format(onlineCount,0,"") + "/" + Fmt.format(expected,0,"") + " OK" : "Test") : "Offline"
    readonly property string headline: watchState === "OK" ? (armed ? "Normalbetrieb" : "Simulation / nicht scharf") :
        watchState === "WARN" ? "Warnung" : watchState === "ERROR" ? "Störung" : "Nicht verfügbar"
    function field(path) { return prefix + path }
    Timer { interval: 15000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: src.nowEpoch = Date.now()/1000 }
    VBusItem { id: connected; bind: src.field("/Connected") }
    VBusItem { id: lastEpochItem; bind: src.field("/LastCheckEpoch") }
    VBusItem { id: stateItem; bind: src.field("/Status") }
    VBusItem { id: detailItem; bind: src.field("/Detail") }
    VBusItem { id: onlineItem; bind: src.field("/Online") }
    VBusItem { id: expectedItem; bind: src.field("/Expected") }
    VBusItem { id: hitsItem; bind: src.field("/Hits") }
    VBusItem { id: requiredItem; bind: src.field("/RequiredHits") }
    VBusItem { id: attemptsItem; bind: src.field("/Attempts") }
    VBusItem { id: maxAttemptsItem; bind: src.field("/MaxAttempts") }
    VBusItem { id: autoItem; bind: src.field("/AutoReboot") }
    VBusItem { id: lastCheckItem; bind: src.field("/LastCheck") }
    VBusItem { id: lastRebootItem; bind: src.field("/LastReboot") }
    VBusItem { id: logCountItem; bind: src.field("/LogCount") }
}
