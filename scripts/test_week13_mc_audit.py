"""Tests for the Week13 audit helpers and an independent Python copy of the
modulation-capacity mapping (no MATLAB code reused)."""
import json
import math
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import week13_mc_audit as a  # noqa: E402

M = a.CFG["video"]["modulation"]


def capacity(rx_dbm, efficiency=M["macEfficiency"], offset=M["sensitivityOffset_dB"]):
    """Independent copy of src/rf/modulationCapacity.m (CP W13 001 option A)."""
    if math.isnan(rx_dbm):
        return math.nan
    ok = [i for i, s in enumerate(M["sensitivity_dBm"]) if rx_dbm >= s + offset]
    return efficiency * M["phyRate_bps"][ok[-1]] if ok else 0.0


def fspl_db(d_m, f_hz):
    return 20 * math.log10(4 * math.pi * d_m * f_hz / 299792458.0)


class Capacity(unittest.TestCase):
    def test_hand_values(self):
        # same hand values as tests/unit/test_modulation_capacity.m
        self.assertEqual(capacity(-100), 0.0)
        self.assertAlmostEqual(capacity(-99), 3.9e6)
        self.assertAlmostEqual(capacity(-83), 31.2e6)
        self.assertAlmostEqual(capacity(-80), 35.1e6)
        self.assertAlmostEqual(capacity(-50), 46.8e6)

    def test_link_budget_hand_value(self):
        # 920 m (B1 max range): FSPL 106.9 dB, Prx = 21-2+3+23-FSPL ~ -61.9 dBm,
        # about 10 dB above the top threshold (-72 dBm), so ~10 dB of pointing
        # loss (about 11 deg off a 12 deg beam) already costs modulation steps.
        rf = a.CFG["video"]["rf"]
        prx = rf["txPower_dBm"] - rf["txFeedLoss_dB"] + rf["txGain_dBi"] + 23 - fspl_db(920, rf["frequency_Hz"])
        self.assertAlmostEqual(prx, -61.9, delta=0.2)
        self.assertAlmostEqual(capacity(prx), 46.8e6)
        self.assertLess(capacity(prx - 12), 46.8e6)


class AuditHelpers(unittest.TestCase):
    def test_matlab_compatible_stream(self):
        # MATLAB: RandStream('mt19937ar','Seed',20261124+100001); rand -> 0.45658195...
        self.assertAlmostEqual(a.draws(20261124 + 100001, 0, "peakRate", 50.0)[1], 9 + 6 * 0.4565819529243619, places=12)

    def test_peak_rule_and_ranges(self):
        d = a.draws(5, 10, "peakRate", 115.0)
        self.assertEqual(d[0], 110.0)                  # min(peak, w - D)
        u = a.draws(5, 10, "uniform", 115.0)
        self.assertTrue(0 <= u[0] <= 110)
        self.assertTrue(9 <= u[1] <= 15 and -2 <= u[2] <= 2 and 0.5 <= u[7] <= 0.7)

    def test_summarise(self):
        x = [float(i) for i in range(1, 201)]
        s = a.summarise(x)
        self.assertAlmostEqual(s["mean"], 100.5)
        self.assertEqual((s["p05"], s["p50"], s["p95"]), (10.0, 100.0, 190.0))
        # 10 batches of 20 consecutive values: batch means 10.5, 30.5, ... -> se = std/sqrt(10)
        bm = [10.5 + 20 * k for k in range(10)]
        mean = sum(bm) / 10
        sd = math.sqrt(sum((b - mean) ** 2 for b in bm) / 9)
        self.assertAlmostEqual(s["se"], sd / math.sqrt(10))

    def test_config_is_frozen_design(self):
        self.assertEqual(a.CFG["designID"], "W13-INTERACTION-V1")
        self.assertEqual(a.CFG["monteCarlo"]["runsPerCell"], 200)
        self.assertEqual(len(M["sensitivity_dBm"]), len(M["phyRate_bps"]))


if __name__ == "__main__":
    unittest.main()
