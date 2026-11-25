"""Week14 twin V7.1: V7 with the LQE gate on BAD/stale only."""
import csv
import hashlib
import json
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
V7 = json.loads((ROOT / "config" / "week14_twin_design_v7.json").read_text(encoding="utf-8"))
V71 = json.loads((ROOT / "config" / "week14_twin_design_v7_1.json").read_text(encoding="utf-8"))
PACK = ROOT / "evidence" / "week14-twin-v7-1-20261126"
SWEEP = ROOT / "evidence" / "week14-v7-1-controller-sweep-20261126"


def rows(name):
    with open(ROOT / name, encoding="utf-8", newline="") as f:
        return {r[next(iter(r))]: r for r in csv.DictReader(f)}


class DesignV71(unittest.TestCase):
    def test_only_the_gate_changes(self):
        self.assertEqual(V71["designID"], "W14-TWIN-V7.1")
        self.assertTrue(V71["status"].startswith("FROZEN"))
        for k in set(V7) - {"designID", "status", "scope", "videoController"}:
            self.assertEqual(V71[k], V7[k], k)
        a, b = dict(V7["videoController"]), dict(V71["videoController"])
        self.assertEqual(b.pop("upGate"), "NOT_BAD")
        b.pop("upGateClass"); b.pop("lqeGate"); a.pop("lqeGate")
        self.assertEqual(a, b)

    def test_registry(self):
        src, par = rows("SOURCE_REGISTRY.csv"), rows("PARAMETER_REGISTRY.csv")
        b = (ROOT / "config" / "week14_twin_design_v7_1.json").read_bytes()
        self.assertEqual(src["SRC-049"]["sha256"], hashlib.sha256(b).hexdigest())
        self.assertEqual(int(src["SRC-049"]["size_bytes"]), len(b))
        self.assertEqual(par["P-194"]["provenance"], "ASSUMED")


@unittest.skipUnless((PACK / "manifest.json").exists(), "V7.1 pack not archived yet")
class PackV71(unittest.TestCase):
    def test_pack(self):
        meta = json.loads((PACK / "experiment.json").read_text(encoding="utf-8"))
        self.assertEqual((meta["designID"], meta["scenarios"]), ("W14-TWIN-V7.1", 16))
        self.assertEqual(len(json.loads((PACK / "manifest.json").read_text(encoding="utf-8"))["files"]), 35)


@unittest.skipUnless((SWEEP / "manifest.json").exists(), "V7.1 controller sweep not archived yet")
class SweepV71(unittest.TestCase):
    def test_sweep(self):
        with open(SWEEP / "controller-sweep.csv", encoding="utf-8", newline="") as f:
            r = list(csv.DictReader(f))
        self.assertEqual(len(r), 16 * 11)
        self.assertIn("v7.1_20dB", {x["variant"] for x in r})


if __name__ == "__main__":
    unittest.main()
