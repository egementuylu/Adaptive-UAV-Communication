"""W14-TWIN-V6 (CP TWIN 004 item 2d): V5 plus a closed telemetry loop."""
import csv
import hashlib
import json
import pathlib
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
import week14_twin_audit as a  # noqa: E402

V5 = json.loads((ROOT / "config" / "week14_twin_design_v5.json").read_text(encoding="utf-8"))
CONFIG = "config/week14_twin_design_v6.json"
V6 = json.loads((ROOT / CONFIG).read_text(encoding="utf-8"))
PACK_V5 = ROOT / "evidence" / "week14-twin-v5-20261126"
PACK_V6 = ROOT / "evidence" / "week14-twin-v6-20261126"
SWEEP = ROOT / "evidence" / "week14-v6-channel-sweep-20261126"


def rows(name):
    with (ROOT / name).open(encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


class Design(unittest.TestCase):
    def test_v5_content_kept(self):
        self.assertEqual(V6["designID"], "W14-TWIN-V6")
        for k in ("scenarios", "configurations", "nominal", "telemetryLink", "lqeInputs", "windows",
                  "synthetic", "inherits", "overrides", "channel", "timeline"):
            self.assertEqual(V6[k], V5[k], k)
        L = V6["telemetryLoop"]
        self.assertTrue(L["enabled"])
        self.assertGreater(L["perWidth_dB"], 0)

    def test_registry(self):
        lf = (ROOT / CONFIG).read_bytes().replace(b"\r\n", b"\n")
        s = {r["source_id"]: r for r in rows("SOURCE_REGISTRY.csv")}["SRC-046"]
        self.assertEqual((s["path"], int(s["size_bytes"]), s["sha256"]),
                         (CONFIG, len(lf), hashlib.sha256(lf).hexdigest()))
        p = [r for r in rows("PARAMETER_REGISTRY.csv") if CONFIG + "#/" in r["notes"]]
        self.assertEqual([r["parameter_id"] for r in p], ["P-186"])
        self.assertEqual(json.loads(p[0]["value"]), V6["telemetryLoop"]["perWidth_dB"])
        self.assertEqual(p[0]["provenance"], "ASSUMED")


@unittest.skipUnless(PACK_V6.is_dir(), "V6 pack not archived yet")
class ArchivedPacks(unittest.TestCase):
    def test_v6_pack(self):
        r = a.audit(PACK_V6)
        self.assertEqual((r["status"], r["scenarios"]), ("PASS", 16))
        self.assertEqual(len(a.verify_manifest(PACK_V6)), 35)
        a.verify_identity(PACK_V6)

    def test_healthy_scenarios_equal_v5(self):
        # every nominal scenario keeps >= 25 dB of telemetry margin, so no fix
        # is lost to the margin and the V6 timelines equal the V5 ones
        s6 = {r["scenario"]: r for r in a.read(PACK_V6 / "scenarios.csv")}
        for name, r in s6.items():
            self.assertEqual(float(r["telemetryFixesLostToMargin"]), 0, name)
            self.assertEqual((PACK_V6 / f"{name}_timeline.csv").read_bytes(),
                             (PACK_V5 / f"{name}_timeline.csv").read_bytes(), name)

    @unittest.skipUnless(SWEEP.is_dir(), "V6 sweep not archived yet")
    def test_sweep_pack(self):
        self.assertEqual(len(a.verify_manifest(SWEEP)), 3)
        a.verify_identity(SWEEP)
        self.assertEqual(len(a.read(SWEEP / "channel-sweep.csv")), 16 * 13)


if __name__ == "__main__":
    unittest.main()
