"""Week14 twin V7.4: V7.3 plus one wrong-aircraft demonstration scenario."""
import csv
import hashlib
import json
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
A = json.loads((ROOT / "config" / "week14_twin_design_v7_3.json").read_text(encoding="utf-8"))
B = json.loads((ROOT / "config" / "week14_twin_design_v7_4.json").read_text(encoding="utf-8"))
PACK = ROOT / "evidence" / "week14-twin-v7-4-20261126"


class DesignV74(unittest.TestCase):
    def test_v73_kept_and_one_demo_added(self):
        self.assertEqual(B["designID"], "W14-TWIN-V7.4")
        for k in set(A) - {"designID", "status", "scope", "configurations", "scenarios"}:
            self.assertEqual(B[k], A[k], k)
        self.assertEqual(B["scenarios"][:16], A["scenarios"])
        demo = B["scenarios"][16]
        self.assertEqual((demo["id"], demo["configuration"]), ("MANUAL_B0_fast_wrongtarget", "legacy_manual_demo"))
        for c in A["configurations"]:
            self.assertEqual(B["configurations"][c], A["configurations"][c])
        op = B["configurations"]["legacy_manual_demo"]["operator"]
        self.assertEqual(op["confusionFixed"], [[40, 5, 30, 2]])

    def test_registry(self):
        with open(ROOT / "SOURCE_REGISTRY.csv", encoding="utf-8", newline="") as f:
            src = {r["source_id"]: r for r in csv.DictReader(f)}
        b = (ROOT / "config" / "week14_twin_design_v7_4.json").read_bytes()
        self.assertEqual(src["SRC-052"]["sha256"], hashlib.sha256(b).hexdigest())


@unittest.skipUnless((PACK / "manifest.json").exists(), "V7.4 pack not archived yet")
class PackV74(unittest.TestCase):
    def test_demo_spell_visible(self):
        with open(PACK / "MANUAL_B0_fast_wrongtarget_timeline.csv", encoding="utf-8", newline="") as f:
            rows = list(csv.DictReader(f))
        t = [float(r["t_s"]) for r in rows if r["operatorMode"] == "WRONG_TARGET"]
        self.assertTrue(t)
        self.assertGreaterEqual(min(t), 40)
        self.assertLessEqual(max(t), 47)


if __name__ == "__main__":
    unittest.main()
