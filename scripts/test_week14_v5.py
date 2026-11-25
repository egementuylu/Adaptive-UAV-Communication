"""W14-TWIN-V5 (CP TWIN 004 Stage 2a/2b): the design keeps V4 and adds the
channel block and two timeline columns; registry rows equal the config."""
import csv
import hashlib
import json
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
V4 = json.loads((ROOT / "config" / "week14_twin_design_v4.json").read_text(encoding="utf-8"))
CONFIG = "config/week14_twin_design_v5.json"
V5 = json.loads((ROOT / CONFIG).read_text(encoding="utf-8"))


def rows(name):
    with (ROOT / name).open(encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


class Design(unittest.TestCase):
    def test_v4_content_kept(self):
        self.assertEqual(V5["designID"], "W14-TWIN-V5")
        for k in ("scenarios", "configurations", "nominal", "telemetryLink", "lqeInputs",
                  "windows", "synthetic", "inherits", "overrides"):
            self.assertEqual(V5[k], V4[k], k)
        self.assertEqual(V5["timeline"], V4["timeline"] + ["telemetryChannelLoss_dB", "videoChannelLoss_dB"])

    def test_channel_block(self):
        c = V5["channel"]
        self.assertTrue(c["groundReflection"]["enabled"] and c["fading"]["enabled"])
        self.assertEqual((c["telemetry"]["extraLoss_dB"], c["video"]["extraLoss_dB"]), (0, 0))
        self.assertIn(c["telemetry"]["polarization"], ("V", "H"))
        self.assertGreater(c["video"]["ricianK_dB"], c["telemetry"]["ricianK_dB"])  # C-band LOS stronger


class Registry(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.lf = (ROOT / CONFIG).read_bytes().replace(b"\r\n", b"\n")
        cls.cfg = json.loads(cls.lf)
        cls.params = [r for r in rows("PARAMETER_REGISTRY.csv") if CONFIG + "#/" in r["notes"]]
        cls.sources = {r["source_id"]: r for r in rows("SOURCE_REGISTRY.csv")}
        cls.lit = {r["lit_id"]: r for r in rows("research/LITERATURE_REGISTRY.csv")}

    def test_source_pins_committed_bytes(self):
        s = self.sources["SRC-045"]
        self.assertEqual(s["path"], CONFIG)
        self.assertEqual(int(s["size_bytes"]), len(self.lf))
        self.assertEqual(s["sha256"], hashlib.sha256(self.lf).hexdigest())

    def test_every_row_equals_config(self):
        self.assertEqual([r["parameter_id"] for r in self.params], [f"P-{n}" for n in range(178, 186)])
        for r in self.params:
            ptr = re.search(re.escape(CONFIG) + r"#/([^;]+);", r["notes"]).group(1)
            node = self.cfg
            for part in ptr.split("/"):
                node = node[part]
            self.assertEqual(json.loads(r["value"]), node, r["parameter_id"])

    def test_literature_rows(self):
        lit = self.lit["LIT-012"]
        self.assertEqual(lit["doi"], "10.1109/TVT.2017.2659651")
        for pid in ("P-182", "P-183"):
            r = next(x for x in self.params if x["parameter_id"] == pid)
            self.assertEqual(r["provenance"], "LITERATURE")
            self.assertIn("LIT-012", r["notes"])


if __name__ == "__main__":
    unittest.main()
