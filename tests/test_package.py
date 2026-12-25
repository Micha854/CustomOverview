import importlib.util
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FS = ROOT / "FileSets"
spec = importlib.util.spec_from_file_location("check_main", ROOT / "check_main.py")
check_main = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check_main)

class PackageTests(unittest.TestCase):
    def test_patch_and_reverse(self):
        for patch in sorted((FS / "PatchSource").glob("*.patch")):
            with self.subTest(patch=patch.name), tempfile.TemporaryDirectory() as tmp:
                # The context exactly matches the supplied Main.qml excerpt.
                # Preserve independent edits before and after the integration point.
                lines = patch.read_text().splitlines(keepends=True)
                old = "".join(line[1:] for line in lines[3:] if line.startswith((" ", "-")))
                indent = "\t" if "tabs" in patch.name else "        "
                before = (indent + "ListModel {\n" + indent*2 + "id: overviewModel\n" +
                          indent*2 + "ListElement {\n" + indent*3 + 'pageSource: "OverviewHub.qml"\n' +
                          indent*2 + "}\n")
                after = indent*2 + "id: overviewComponent\n"
                original = "// unrelated setting\n"*319 + before + old + after + "\n// another modification\n"
                target = Path(tmp)/"Main.qml"
                target.write_text(original)
                self.assertTrue(check_main.compatible(original))
                subprocess.run(["patch", "--batch", "--fuzz=0", str(target), str(patch)], check=True,
                               stdout=subprocess.PIPE, stderr=subprocess.PIPE)
                updated = target.read_text()
                self.assertTrue(check_main.compatible(updated))
                self.assertEqual(updated.count('"OverviewCustom.qml"'), 1)
                self.assertIn("// another modification", updated)
                subprocess.run(["patch", "--batch", "--fuzz=0", "-R", str(target), str(patch)],
                               check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
                self.assertEqual(target.read_text(), original)
                self.assertFalse(check_main.compatible(original.replace('OverviewTiles.qml', 'Other.qml')))
                self.assertFalse(check_main.compatible(updated.replace('OverviewCustom.qml', 'Other.qml')))
                self.assertFalse(check_main.compatible(original + original))

    def test_files(self):
        for name in (FS / "fileListVersionIndependent").read_text().splitlines():
            self.assertTrue(name.startswith("/opt/victronenergy/gui/qml/"))
            self.assertTrue((FS / "VersionIndependent" / Path(name).name).is_file())
        self.assertEqual((FS / "fileListPatched").read_text().splitlines(),
                         ["/opt/victronenergy/gui/qml/Main.qml"])
        self.assertEqual((ROOT / "packageDependencies").read_text().strip(),
                         "BatteryGuardGui installed")
        self.assertTrue(os.stat(ROOT / "setup").st_mode & 0o111)
        subprocess.run(["bash", "-n", str(ROOT / "setup")], check=True)

    def test_detail_files(self):
        ui = FS / "VersionIndependent"
        overview = (ui / "OverviewCustom.qml").read_text()
        solar = (ui / "CustomOverviewSolarDetail.qml").read_text()
        source = (ui / "CustomOverviewSolarSource.qml").read_text()
        battery = (ui / "CustomOverviewBatteryDetail.qml").read_text()
        self.assertIn("onDetailsRequested", overview)
        self.assertIn("onActivated", overview)
        self.assertIn("model: DBusServices", solar)
        self.assertIn("solarcharger", solar)
        self.assertNotIn("ttyUSB", solar + source)
        for day in range(30):
            self.assertIn(f"/History/Daily/{day}/Yield", source)
        self.assertIn("/Voltages/Cell", battery)
        self.assertIn("Keine Einzelzellspannungen verfügbar", battery)
        self.assertIn('detailKind === ""', overview)
        for screen in ("grid", "load", "guard", "storage"):
            self.assertIn(f'detailKind === "{screen}"', overview)
            self.assertIn(f'detailKind = "{screen}"', overview)
        self.assertIn("model: [7, 14, 30]", solar)
        self.assertIn("segmentBefore", solar)
        grid = (ui / "CustomOverviewGridDetail.qml").read_text()
        self.assertIn("model: DBusServices", grid)
        self.assertIn("meterRows.length === 1", grid)
        self.assertNotIn("ttyUSB", grid)
        guard = (ui / "CustomOverviewGuardDetail.qml").read_text()
        self.assertIn("/LastProtection", guard)
        self.assertIn("/PreviousLimit", guard)
        storage = (ui / "CustomOverviewStorageDetail.qml").read_text()
        self.assertIn("Fmt.energyTotals", storage)
        self.assertIn("Fmt.signedTotal", storage)
        mppt = (ui / "CustomOverviewMpptDetail.qml").read_text()
        self.assertIn("CustomOverviewMpptDetail", solar)
        self.assertIn("onDismissed: detail.mpptUid", solar)
        self.assertIn("detail.chosenSource.days", solar)
        self.assertNotIn("ttyUSB", mppt)
        for path in ("/Yield/Power", "/Pv/V", "/Pv/I", "/Dc/0/Voltage", "/Dc/0/Current", "/State", "/ErrorCode", "/History/Daily/0/MaxPower"):
            self.assertIn(path, mppt)
        self.assertIn("Fmt.pvCurrent", mppt)
        self.assertIn("Fmt.phaseFraction", (ui / "CustomOverviewLoadDetail.qml").read_text())
        self.assertIn("Fmt.gridColor", grid)
        self.assertIn("Fmt.guardReason", guard)
        self.assertIn("Fmt.limitText", guard)

    def test_watchdog_ui(self):
        ui = FS / "VersionIndependent"
        overview = (ui / "OverviewCustom.qml").read_text()
        solar = (ui / "CustomOverviewSolarDetail.qml").read_text()
        self.assertIn('SOC-Differenz: ', overview)
        self.assertIn('PV heute: ', overview)
        self.assertIn('/History/Daily/0/Yield', overview)
        self.assertIn('CustomOverviewWatchdogSource', overview)
        self.assertIn('CustomOverviewWatchdogDetail', overview)
        self.assertIn('CustomOverviewWatchdogLogs', overview)
        self.assertIn('detail.watchdogRequested()', solar)
        self.assertIn('onWatchdogRequested', overview)
        self.assertIn('/LastCheckEpoch', (ui / "CustomOverviewWatchdogSource.qml").read_text())
        self.assertIn('x: 9; y: 26;', (ui / "CustomOverviewBattery.qml").read_text())
        source = (ui / "CustomOverviewWatchdogSource.qml").read_text()
        self.assertIn("/Settings/PackageManager/Count", source)
        self.assertIn("/InstalledVersion", source)
        self.assertIn("packageInstalled || servicePresent", source)
        self.assertIn("watchdogVisible: solarWd.showWatchdog", overview)
        self.assertIn("visible: detail.showWatchdog && detail.mpptUid", solar)
        self.assertIn("height: detail.showWatchdog ? 100 : 122", solar)
        self.assertIn("height: detail.showWatchdog ? 43 : 50", solar)

    def test_read_only(self):
        for file in (FS / "VersionIndependent").glob("*"):
            content = file.read_text()
            # Only this read-only display binding may reference the ESS setting.
            allowed = 'VBusItem { id: essLimit; bind: "com.victronenergy.settings/Settings/CGwacs/MaxDischargePower" }'
            if file.name == "CustomOverviewGuardDetail.qml":
                self.assertEqual(content.count(allowed), 1)
                content = content.replace(allowed, "")
            for forbidden in ("SetValue", "setValue(", "MaxDischargePower", "AddSettings"):
                self.assertNotIn(forbidden, content)
        self.assertFalse((ROOT / "services").exists())
        self.assertFalse((ROOT / "DbusSettingsList").exists())

if __name__ == "__main__":
    unittest.main()
