"""W14-TWIN-V4 (CP TWIN 004 Stage 1): the design keeps every V3 scenario and
configuration, its "overrides" correct three inherited Week13 inputs, the
audit applies them independently, and the registry rows equal the config."""
import csv
import hashlib
import json
import pathlib
import re
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import week14_twin_audit as a  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[1]
V3 = json.loads((ROOT / "config" / "week14_twin_design_v3.json").read_text(encoding="utf-8"))
CONFIG = "config/week14_twin_design_v4.json"
V4 = json.loads((ROOT / CONFIG).read_text(encoding="utf-8"))


def rows(name):
    with (ROOT / name).open(encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


class Design(unittest.TestCase):
    def test_v3_content_kept(self):
        self.assertEqual(V4["designID"], "W14-TWIN-V4")
        for k in ("scenarios", "configurations", "nominal", "telemetryLink", "lqeInputs",
                  "windows", "synthetic", "timeline", "inherits"):
            self.assertEqual(V4[k], V3[k], k)
        self.assertNotIn("overrides", V3)

    def test_overrides_values(self):
        w = a.overridden(a.W13_BASE, V4["overrides"])
        base = a.W13_BASE
        self.assertEqual(w["video"]["modulation"]["phyRate_bps"],
                         [r / 2 for r in base["video"]["modulation"]["phyRate_bps"]])
        self.assertEqual(w["telemetry"]["groundPattern"]["maxAtten_dB"], 13)
        self.assertEqual(w["video"]["groundPattern"]["maxAtten_dB"], 30)
        self.assertEqual(w["tracker"]["keyholeElevation_deg"], w["tracker"]["tiltMax_deg"])
        # the base design is not modified in place
        self.assertEqual(base["tracker"]["keyholeElevation_deg"], 85)

    def test_top_capacity_one_stream(self):
        # hand value: 0.6 x 39 Mbit/s = 23.4 Mbit/s
        old_twin, old_w13 = a.TWIN, a.W13
        try:
            a.TWIN, a.W13 = V4, a.overridden(a.W13_BASE, V4["overrides"])
            idx, cap = a.modulation(-40.0)
            self.assertEqual(idx, 9)
            self.assertAlmostEqual(cap, 23.4e6)
        finally:
            a.TWIN, a.W13 = old_twin, old_w13

    def test_override_guards(self):
        with self.assertRaises(ValueError):
            a.overridden(a.W13_BASE, {"tracker": {"keyholeElevationDeg": 80}})
        with self.assertRaises(ValueError):
            a.overridden(a.W13_BASE, {"video": {"modulation": {"phyRate_bps": [1, 2, 3]}}})
        with self.assertRaises(ValueError):
            a.overridden(a.W13_BASE, {"tracker": 80})


class Registry(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.lf = (ROOT / CONFIG).read_bytes().replace(b"\r\n", b"\n")
        cls.cfg = json.loads(cls.lf)
        cls.params = [r for r in rows("PARAMETER_REGISTRY.csv") if CONFIG + "#/" in r["notes"]]
        cls.sources = {r["source_id"]: r for r in rows("SOURCE_REGISTRY.csv")}

    def test_source_pins_committed_bytes(self):
        s = self.sources["SRC-044"]
        self.assertEqual(s["path"], CONFIG)
        self.assertEqual(int(s["size_bytes"]), len(self.lf))
        self.assertEqual(s["sha256"], hashlib.sha256(self.lf).hexdigest())

    def test_every_row_equals_config(self):
        self.assertEqual([r["parameter_id"] for r in self.params], ["P-175", "P-176", "P-177"])
        for r in self.params:
            ptr = re.search(re.escape(CONFIG) + r"#/([^;]+);", r["notes"]).group(1)
            node = self.cfg
            for part in ptr.split("/"):
                node = node[part]
            self.assertEqual(json.loads(r["value"]), node, r["parameter_id"])

    def test_classes(self):
        self.assertEqual({r["parameter_id"]: r["provenance"] for r in self.params},
                         {"P-175": "LITERATURE", "P-176": "DATASHEET", "P-177": "ASSUMED"})


if __name__ == "__main__":
    unittest.main()
