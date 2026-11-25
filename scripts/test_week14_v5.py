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


import sys  # noqa: E402
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import week14_twin_audit as a  # noqa: E402

PACK_V4 = ROOT / "evidence" / "week14-twin-v4-20261126"
PACK_V5 = ROOT / "evidence" / "week14-twin-v5-20261126"
SWEEP = ROOT / "evidence" / "week14-v5-channel-sweep-20261126"


class ArchivedPacks(unittest.TestCase):
    def test_v5_pack_audit_and_manifest(self):
        r = a.audit(PACK_V5)
        self.assertEqual((r["status"], r["scenarios"]), ("PASS", 16))
        self.assertEqual(len(a.verify_manifest(PACK_V5)), 35)
        a.verify_identity(PACK_V5)

    def test_v5_rx_is_v4_rx_minus_channel_loss(self):
        # pointing is unchanged by the channel, so the received powers differ
        # by exactly the channel-loss columns
        for name in [r["scenario"] for r in a.read(PACK_V5 / "scenarios.csv")]:
            v4 = a.read(PACK_V4 / f"{name}_timeline.csv")
            v5 = a.read(PACK_V5 / f"{name}_timeline.csv")
            for r4, r5 in zip(v4, v5):
                self.assertEqual(r4["trackerPan_deg"], r5["trackerPan_deg"], name)
                for rx, ch in (("videoRxPower_dBm", "videoChannelLoss_dB"),
                               ("telemetryRxPower_dBm", "telemetryChannelLoss_dB")):
                    x4, x5, c = a.num(r4[rx]), a.num(r5[rx]), a.num(r5[ch])
                    if x4 == x4:
                        self.assertAlmostEqual(x5, x4 - c, delta=1e-6, msg=name)

    def test_sweep_pack(self):
        self.assertEqual(len(a.verify_manifest(SWEEP)), 3)
        a.verify_identity(SWEEP)
        rows = a.read(SWEEP / "channel-sweep.csv")
        self.assertEqual(len(rows), 16 * 13)
        v4 = {r["scenario"]: r for r in a.read(PACK_V4 / "scenarios.csv")}
        v5 = {r["scenario"]: r for r in a.read(PACK_V5 / "scenarios.csv")}
        for r in rows:
            ref = {"freeSpace": v4, "ground_medium_V": v5}.get(r["variant"])
            if ref is None:
                continue
            for c in ("timeVideoOut_s", "droppedFixed_bits", "droppedAdaptive_bits", "telemetryMarginMin_dB"):
                self.assertTrue(a.close(float(r[c]), float(ref[r["scenario"]][c]), 1e-9), (r["scenario"], r["variant"], c))
