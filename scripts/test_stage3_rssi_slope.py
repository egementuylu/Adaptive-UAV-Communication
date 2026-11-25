"""Stage 3 (CP TWIN 004): relative RSSI slope fit, pure functions and the frozen design."""
import json
import math
import pathlib
import random
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
import stage3_rssi_slope as s3  # noqa: E402

PACK = ROOT / "evidence" / "stage3-rssi-slope-20261126"


class Maths(unittest.TestCase):
    def test_exact_line(self):
        x = [0, 1, 2, 3, 4]
        a, s, sigma, r2 = s3.ols(x, [5 - 3 * v for v in x])
        self.assertAlmostEqual(a, 5)
        self.assertAlmostEqual(s, -3)
        self.assertAlmostEqual(sigma, 0)
        self.assertAlmostEqual(r2, 1)

    def test_hand_residual(self):
        # y = 0,2,1 at x = 0,1,2: s = 0.5, a = 0.5, residuals -0.5, 1, -0.5
        a, s, sigma, _ = s3.ols([0, 1, 2], [0, 2, 1])
        self.assertAlmostEqual(s, 0.5)
        self.assertAlmostEqual(a, 0.5)
        self.assertAlmostEqual(sigma, math.sqrt(1.5 / 1))

    def test_rejects_bad_input(self):
        with self.assertRaises(ValueError):
            s3.ols([1, 2], [1, 2])
        with self.assertRaises(ValueError):
            s3.ols([1, 1, 1], [1, 2, 3])

    def test_bootstrap_is_deterministic_and_covers(self):
        rng = random.Random(1)
        x = [i * 0.05 for i in range(400)]
        y = [100 - 3.8 * v + rng.gauss(0, 4) for v in x]
        a = s3.block_bootstrap_slope(x, y, 10, 500, 7)
        b = s3.block_bootstrap_slope(x, y, 10, 500, 7)
        self.assertEqual(a, b)
        self.assertLess(a[0], -3.8)
        self.assertGreater(a[1], -3.8)

    def test_binned_medians(self):
        b = s3.binned_medians([0.1, 0.2, 0.3, 0.4, 0.5, 1.5], [1, 2, 3, 4, 100, 7])
        self.assertEqual(b, [(0.5, 3, 5)])          # the lone sample in bin 1 is dropped

    def test_select(self):
        inc = dict(gpsStatusMin=3, gpsMaxAge_s=0.5, minRange_m=50, maxAbsRoll_deg=15)
        ok = dict(gpsStatus=3, gpsAge_s=0.2, range_m=60, rssi=100, remrssi=90, roll_deg=-14.9)
        bad = [dict(ok, gpsStatus=2), dict(ok, gpsAge_s=0.6), dict(ok, range_m=49), dict(ok, rssi=0),
               dict(ok, remrssi=0), dict(ok, roll_deg=15.1), dict(ok, roll_deg=None)]
        self.assertEqual(s3.select([ok] + bad, inc), [ok])
        self.assertEqual(len(s3.select([ok, dict(ok, roll_deg=40)], dict(inc, maxAbsRoll_deg=None))), 2)

    def test_latest(self):
        self.assertEqual(s3.latest([1, 2, 3], 2.5), 1)
        self.assertEqual(s3.latest([1, 2, 3], 0.5), -1)


class Design(unittest.TestCase):
    def test_frozen_narrow_scope(self):
        d = s3.DESIGN
        self.assertEqual(d["designID"], "S3-RSSI-SLOPE-V1")
        self.assertTrue(d["status"].startswith("FROZEN"))
        self.assertEqual(d["outputProvenance"], "FITTED (RFD868x)")
        self.assertIn("NOT the RFD900x", d["hardwareApplicability"])
        self.assertEqual([f["tag"] for f in d["flights"]], ["B0", "B1"])
        self.assertIn("never used", d["conditionalScale"]["use"])
        policy = json.loads((ROOT / "config" / "week05_measurement_policy.json").read_text(encoding="utf-8"))
        self.assertEqual(policy["rssi"]["dbmConversion"], "NOT_ALLOWED")


@unittest.skipUnless((PACK / "manifest.json").exists(), "Stage 3 pack not archived yet")
class Pack(unittest.TestCase):
    def test_pack(self):
        r = json.loads((PACK / "fit-results.json").read_text(encoding="utf-8"))
        self.assertEqual(r["outputProvenance"], "FITTED (RFD868x)")
        self.assertEqual(r["rssiToDbm"], "NOT_ESTABLISHED")
        for tag in ("B0", "B1"):
            f = r["flights"][tag]
            self.assertEqual(f["sha256"], next(x["sha256"] for x in s3.DESIGN["flights"] if x["tag"] == tag))
            for field in ("rssi", "remrssi"):
                v = f["variants"]["nominal"][field]
                self.assertGreaterEqual(v["N"], 30)
                lo, hi = v["slopeCI95"]
                self.assertLessEqual(lo, v["slope_raw_per_dB"])
                self.assertGreaterEqual(hi, v["slope_raw_per_dB"])
        text = (PACK / "binned.csv").read_text(encoding="utf-8")
        self.assertNotIn("lat", text.lower())


if __name__ == "__main__":
    unittest.main()
