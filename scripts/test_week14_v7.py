"""Week14 twin V7 (CP TWIN 004 item 2e): design, registry rows, packs."""
import csv
import json
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
V6 = json.loads((ROOT / "config" / "week14_twin_design_v6.json").read_text(encoding="utf-8"))
V7 = json.loads((ROOT / "config" / "week14_twin_design_v7.json").read_text(encoding="utf-8"))
W13 = json.loads((ROOT / "config" / "week13_interaction_design.json").read_text(encoding="utf-8"))
PACK = ROOT / "evidence" / "week14-twin-v7-20261126"
SWEEP = ROOT / "evidence" / "week14-v7-controller-sweep-20261126"


def rows(name):
    with open(ROOT / name, encoding="utf-8", newline="") as f:
        return {r[next(iter(r))]: r for r in csv.DictReader(f)}


class DesignV7(unittest.TestCase):
    def test_identity_and_inheritance(self):
        self.assertEqual(V7["designID"], "W14-TWIN-V7")
        self.assertTrue(V7["status"].startswith("FROZEN"))
        for k in ("scenarios", "configurations", "nominal", "telemetryLink", "overrides", "channel",
                  "telemetryLoop", "timeline", "windows", "synthetic", "lqeInputs"):
            self.assertEqual(V7[k], V6[k], k)
        self.assertEqual(set(V7) - set(V6), {"videoController"})

    def test_controller_values(self):
        c = V7["videoController"]
        self.assertTrue(c["enabled"])
        self.assertEqual((c["upMargin"], c["holdDown_s"]), (0.15, 4))      # OpenIPC
        self.assertEqual((c["upHold_s"], c["staleAsBad_s"], c["encoderLag_s"]), (3, 2, 1.5))
        self.assertEqual(c["capacityNoise_dB"], 1.0)
        s = W13["video"]["modulation"]["sensitivity_dBm"]
        self.assertEqual(s[-1] - s[0], 27)                                # rescaled LQE range
        for k in ("upMarginClass", "holdDownClass", "encoderLagClass", "capacityNoiseClass"):
            self.assertTrue(c[k])

    def test_registry(self):
        src, par = rows("SOURCE_REGISTRY.csv"), rows("PARAMETER_REGISTRY.csv")
        self.assertIn("SRC-047", src)
        self.assertEqual(src["SRC-048"]["path"], "config/week14_twin_design_v7.json")
        import hashlib
        b = (ROOT / "config" / "week14_twin_design_v7.json").read_bytes()
        self.assertEqual(src["SRC-048"]["sha256"], hashlib.sha256(b).hexdigest())
        self.assertEqual(int(src["SRC-048"]["size_bytes"]), len(b))
        want = {"P-187": "ASSUMED", "P-188": "LITERATURE", "P-189": "ASSUMED", "P-190": "LITERATURE",
                "P-191": "ASSUMED", "P-192": "ASSUMED", "P-193": "DERIVED"}
        for p, cls in want.items():
            self.assertEqual(par[p]["provenance"], cls, p)


@unittest.skipUnless((PACK / "manifest.json").exists(), "V7 pack not archived yet")
class PackV7(unittest.TestCase):
    def test_pack(self):
        meta = json.loads((PACK / "experiment.json").read_text(encoding="utf-8"))
        self.assertEqual(meta["designID"], "W14-TWIN-V7")
        self.assertEqual(meta["scenarios"], 16)
        man = json.loads((PACK / "manifest.json").read_text(encoding="utf-8"))["files"]
        self.assertEqual(len(man), 35)


@unittest.skipUnless((SWEEP / "manifest.json").exists(), "V7 controller sweep not archived yet")
class SweepV7(unittest.TestCase):
    def test_sweep(self):
        meta = json.loads((SWEEP / "experiment.json").read_text(encoding="utf-8"))
        self.assertEqual(meta["study"], "CP_TWIN_004_CONTROLLER_SWEEP")
        with open(SWEEP / "controller-sweep.csv", encoding="utf-8", newline="") as f:
            r = list(csv.DictReader(f))
        self.assertEqual(len(r), 16 * 11)
        for x in r:
            self.assertEqual(float(x["droppedAdaptive_bits"]) >= 0, True)


if __name__ == "__main__":
    unittest.main()
