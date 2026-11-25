"""Tests for the Week14 twin audit: the archived pack passes, and each kind of
tampering (a link-budget value, a modulation step, a summary metric, the
manifest) is rejected."""
import csv
import json
import math
import pathlib
import shutil
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import week14_twin_audit as a  # noqa: E402

PACK = a.ROOT / "evidence" / "week14-twin-20261125"
PACK_V2 = a.ROOT / "evidence" / "week14-twin-v2-20261125"
PACK_V3 = a.ROOT / "evidence" / "week14-twin-v3-20261125"


class Helpers(unittest.TestCase):
    def test_fspl_hand_value(self):
        # 920 m at 5735 MHz: 106.9 dB (Week13 hand value)
        self.assertAlmostEqual(a.fspl_db(920, 5735e6), 106.9, delta=0.05)
        # 2013.6 m at 915 MHz: 97.75 dB (twin test hand value)
        self.assertAlmostEqual(a.fspl_db(2013.6, 915e6), 97.75, delta=0.01)

    def test_modulation_steps(self):
        a.W13 = a.W13_BASE          # an earlier V4 audit may have left its overrides
        self.assertEqual(a.modulation(-100.0), (0, 0.0))
        self.assertEqual(a.modulation(-99.0)[0], 1)
        idx, cap = a.modulation(-50.0)
        self.assertEqual(idx, 9)
        self.assertAlmostEqual(cap, 0.6 * 78e6)
        self.assertTrue(all(math.isnan(v) for v in a.modulation(math.nan)))


class ArchivedPack(unittest.TestCase):
    def test_content_and_manifest(self):
        r = a.audit(PACK)
        self.assertEqual((r["status"], r["scenarios"]), ("PASS", 8))
        self.assertEqual(len(a.verify_manifest(PACK)), 19)

    def test_v2_pack(self):
        # V2 (CP W14 002): legacy budgets use the legacy gains/frequency
        r = a.audit(PACK_V2)
        self.assertEqual((r["status"], r["scenarios"]), ("PASS", 13))
        self.assertEqual(len(a.verify_manifest(PACK_V2)), 29)

    def test_v2_keeps_v1_timelines(self):
        for name in ("B0_fast_hold_out5", "SYN_orbit_hold_out10", "SYN_far_hold_out10"):
            self.assertEqual((PACK / f"{name}_timeline.csv").read_bytes(),
                             (PACK_V2 / f"{name}_timeline.csv").read_bytes(), name)

    def test_v3_pack(self):
        # V3 (CP W14 003): 13 V2 scenarios + 3 with a real hand operator;
        # operatorMode is recomputed independently from range and design
        r = a.audit(PACK_V3)
        self.assertEqual(r["scenarios"], 16)
        self.assertEqual(len(a.verify_manifest(PACK_V3)), 35)

    def test_v3_keeps_v2_timelines(self):
        # every V2 timeline is the V3 timeline without its last column
        for name in [r["scenario"] for r in a.read(PACK_V2 / "scenarios.csv")]:
            v2 = (PACK_V2 / f"{name}_timeline.csv").read_text(encoding="utf-8").splitlines()
            v3 = (PACK_V3 / f"{name}_timeline.csv").read_text(encoding="utf-8").splitlines()
            self.assertEqual(v2, [line.rsplit(",", 1)[0] for line in v3], name)

    def test_v3_operator_modes(self):
        modes = {}
        for name in ("B0_fast_hold_out5", "LEGACY_B1_landing", "MANUAL_B1_landing", "MANUAL_SYN_far3km"):
            modes[name] = {r["operatorMode"] for r in a.read(PACK_V3 / f"{name}_timeline.csv")}
        self.assertEqual(modes["B0_fast_hold_out5"], {"TRACKER"})
        self.assertEqual(modes["LEGACY_B1_landing"], {"EYE"})
        self.assertEqual(modes["MANUAL_B1_landing"], {"EYE", "CALLOUT"})
        self.assertEqual(modes["MANUAL_SYN_far3km"], {"CALLOUT"})

    def test_identity(self):
        sha = json.loads((PACK / "experiment.json").read_text(encoding="utf-8"))["sourceSHA"]
        known = subprocess.run(["git", "-C", str(a.ROOT), "cat-file", "-e", sha + "^{commit}"],
                               capture_output=True).returncode == 0
        if not known:
            self.skipTest("source commit not in this (shallow) clone; CLI audit fails closed instead")
        a.verify_identity(PACK)


class Tampering(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.p = pathlib.Path(self.tmp.name) / "pack"
        shutil.copytree(PACK, self.p)
        for f in self.p.iterdir():
            f.chmod(0o644)

    def tearDown(self):
        self.tmp.cleanup()

    def edit(self, name, row, key, value):
        path = self.p / name
        with open(path, newline="", encoding="utf-8") as f:
            rows = list(csv.DictReader(f))
            fields = list(rows[0].keys())
        rows[row][key] = value
        with open(path, "w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=fields, lineterminator="\n")
            w.writeheader()
            w.writerows(rows)

    def test_changed_rx_power_rejected(self):
        self.edit("SYN_orbit_hold_out10_timeline.csv", 100, "videoRxPower_dBm", "-40")
        with self.assertRaises(ValueError):
            a.audit(self.p)

    def test_changed_modulation_rejected(self):
        self.edit("SYN_orbit_hold_out10_timeline.csv", 100, "modulationIndex", "3")
        with self.assertRaises(ValueError):
            a.audit(self.p)

    def test_changed_summary_rejected(self):
        self.edit("scenarios.csv", 0, "timeBelowTopModulation_s", "0")
        with self.assertRaises(ValueError):
            a.audit(self.p)

    def test_manifest_detects_any_edit(self):
        a.verify_manifest(self.p)
        self.edit("scenarios.csv", 1, "story", "changed")
        with self.assertRaises(ValueError):
            a.verify_manifest(self.p)


if __name__ == "__main__":
    unittest.main()
