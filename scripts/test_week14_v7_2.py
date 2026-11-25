"""Week14 twin V7.2: LiteBeam floor from the datasheet plots, delay summaries."""
import csv
import hashlib
import json
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
V71 = json.loads((ROOT / "config" / "week14_twin_design_v7_1.json").read_text(encoding="utf-8"))
V72 = json.loads((ROOT / "config" / "week14_twin_design_v7_2.json").read_text(encoding="utf-8"))
READOUT = ROOT / "evidence" / "litebeam-pattern-readout-20261126" / "readout.json"
PACK = ROOT / "evidence" / "week14-twin-v7-2-20261126"


def rows(name):
    with open(ROOT / name, encoding="utf-8", newline="") as f:
        return {r[next(iter(r))]: r for r in csv.DictReader(f)}


class DesignV72(unittest.TestCase):
    def test_only_the_floor_changes(self):
        self.assertEqual(V72["designID"], "W14-TWIN-V7.2")
        for k in set(V71) - {"designID", "status", "scope", "overrides"}:
            self.assertEqual(V72[k], V71[k], k)
        o = json.loads(json.dumps(V72["overrides"]))
        gp = o["video"].pop("groundPattern")
        self.assertEqual(o, V71["overrides"])
        self.assertEqual(gp["maxAtten_dB"], 17)
        self.assertIn("DATASHEET", gp["maxAttenClass"])

    def test_registry(self):
        src, par = rows("SOURCE_REGISTRY.csv"), rows("PARAMETER_REGISTRY.csv")
        b = (ROOT / "config" / "week14_twin_design_v7_2.json").read_bytes()
        self.assertEqual(src["SRC-050"]["sha256"], hashlib.sha256(b).hexdigest())
        self.assertEqual(par["P-199"]["provenance"], "DATASHEET")
        self.assertEqual(par["P-199"]["source_id"], "SRC-013")


@unittest.skipUnless(READOUT.exists(), "pattern readout not archived yet")
class Readout(unittest.TestCase):
    def test_floor_matches_the_plots(self):
        r = json.loads(READOUT.read_text(encoding="utf-8"))
        pdf = ROOT / "literature" / "ubiquiti" / "Ubiquiti_LiteBeam_5AC_Gen2_Datasheet.pdf"
        self.assertEqual(r["sha256"], hashlib.sha256(pdf.read_bytes()).hexdigest())
        v = [r["cuts"][c]["highestOutsideMain_dB"] for c in ("verticalAzimuth", "verticalElevation")]
        self.assertEqual(round(-max(v)), V72["overrides"]["video"]["groundPattern"]["maxAtten_dB"])
        for c in r["cuts"].values():
            self.assertLessEqual(c["backLobeMax_dB"], -28)
            self.assertTrue(10 <= c["halfPowerWidth_deg"] <= 14)


@unittest.skipUnless((PACK / "manifest.json").exists(), "V7.2 pack not archived yet")
class PackV72(unittest.TestCase):
    def test_pack(self):
        meta = json.loads((PACK / "experiment.json").read_text(encoding="utf-8"))
        self.assertEqual((meta["designID"], meta["scenarios"]), ("W14-TWIN-V7.2", 16))
        with open(PACK / "scenarios.csv", encoding="utf-8", newline="") as f:
            r = list(csv.DictReader(f))
        for x in r:
            self.assertGreaterEqual(float(x["videoDelayAdaptiveMax_s"]), float(x["videoDelayAdaptiveP95_s"]))


if __name__ == "__main__":
    unittest.main()
