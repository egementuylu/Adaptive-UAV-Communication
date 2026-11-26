"""Week14 twin V7.3 (CP TWIN 005): calmer hand operator, wrong-aircraft spells."""
import csv
import hashlib
import json
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
A = json.loads((ROOT / "config" / "week14_twin_design_v7_2.json").read_text(encoding="utf-8"))
B = json.loads((ROOT / "config" / "week14_twin_design_v7_3.json").read_text(encoding="utf-8"))
PACK = ROOT / "evidence" / "week14-twin-v7-3-20261126"


def rows(name):
    with open(ROOT / name, encoding="utf-8", newline="") as f:
        return {r[next(iter(r))]: r for r in csv.DictReader(f)}


class DesignV73(unittest.TestCase):
    def test_only_the_hand_operator_changes(self):
        self.assertEqual(B["designID"], "W14-TWIN-V7.3")
        for k in set(A) - {"designID", "status", "scope", "configurations"}:
            self.assertEqual(B[k], A[k], k)
        for c in ("proposed", "legacy"):
            self.assertEqual(B["configurations"][c], A["configurations"][c])
        a, b = A["configurations"]["legacy_manual"]["operator"], B["configurations"]["legacy_manual"]["operator"]
        self.assertEqual((b["wobbleSigma_deg"], b["wobbleTau_s"]), (2, 4.0))
        for k in set(a) - {"wobbleSigma_deg", "wobbleTau_s", "wobbleClass"}:
            self.assertEqual(b[k], a[k], k)
        self.assertAlmostEqual(b["confusionRate_per_s"], 1 / 60, places=5)

    def test_registry(self):
        src, par = rows("SOURCE_REGISTRY.csv"), rows("PARAMETER_REGISTRY.csv")
        b = (ROOT / "config" / "week14_twin_design_v7_3.json").read_bytes()
        self.assertEqual(src["SRC-051"]["sha256"], hashlib.sha256(b).hexdigest())
        for p in ("P-200", "P-201", "P-202", "P-203", "P-204"):
            self.assertEqual(par[p]["provenance"], "ASSUMED")


@unittest.skipUnless((PACK / "manifest.json").exists(), "V7.3 pack not archived yet")
class PackV73(unittest.TestCase):
    def test_pack(self):
        meta = json.loads((PACK / "experiment.json").read_text(encoding="utf-8"))
        self.assertEqual((meta["designID"], meta["scenarios"]), ("W14-TWIN-V7.3", 16))
        with open(PACK / "MANUAL_B1_landing_timeline.csv", encoding="utf-8", newline="") as f:
            modes = {r["operatorMode"] for r in csv.DictReader(f)}
        self.assertTrue(modes <= {"EYE", "CALLOUT", "WRONG_TARGET"})


if __name__ == "__main__":
    unittest.main()
