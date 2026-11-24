"""Checks the independent W12-2 replay against the table frozen in
docs/weekly/WEEK12_ADAPTER_DESIGN.md (written before execution)."""
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import week12_adapter_expectations as w  # noqa: E402

M = 1e6
LAST = w.P["duration_s"] + w.P["probeDelay_s"]  # 20.25 s, final arrival
EXPECTED = {
    "healthy": ([], 3),
    "bottleneck": ([(8.25, 2), (9.25, 1), (15.25, 2), (18.25, 3)], 3),
    "outage": ([(8.25, 1), (9.25, 0)], 0),
    "recovery": ([(1.25, 1), (11.25, 2), (14.25, 3)], 3),
    "missing": ([(8.25, 0), (14.25, 0.5), (17.25, 1), (20.25, 2)], 1),
    "stale": ([(8.75, 0), (15.25, 0.5), (18.25, 1)], 1),
    "unsaturated": ([(8.25, 0), (14.25, 0.5), (17.25, 1), (20.25, 2)], 1),
    "oscillatory_threshold": ([(5.25, 2), (7.25, 1), (19.25, 2)], 2),
}


def case(cid):
    return next(c for c in w.CFG["cases"] if c["caseID"] == cid)


class AdapterReplayTests(unittest.TestCase):
    def test_all_cases_match_frozen_table(self):
        self.assertEqual(set(EXPECTED), {c["caseID"] for c in w.CFG["cases"]})
        for cid, (changes, final) in EXPECTED.items():
            got = [(round(t, 9), r / M) for t, r in w.rate_changes(case(cid), LAST)]
            self.assertEqual(got, [(t, r) for t, r in changes], cid)
            self.assertEqual(w.rate_at(case(cid), w.CFG["scoringHorizon"]["end_s"]) / M, final, cid)

    def test_stale_expiry_is_probe_seven(self):
        exp = [e for e in w.replay(case("stale")) if e[1] == "EXPIRY" and e[0] <= LAST]
        self.assertEqual(len(exp), 1)
        self.assertEqual(exp[0][2], 7)
        self.assertAlmostEqual(exp[0][0], 8.75, places=12)

    def test_only_trailing_expiry_when_all_probes_arrive(self):
        for c in w.CFG["cases"]:
            if c["caseID"] == "stale":
                continue
            times = [e[0] for e in w.replay(c) if e[1] == "EXPIRY"]
            self.assertTrue(all(t > LAST for t in times), c["caseID"])

    def test_no_repeated_unknown_after_unknown_probe(self):
        # an unknown probe never produces a second (expiry) event
        for c in w.CFG["cases"]:
            ev = w.replay(c)
            for a, b in zip(ev, ev[1:]):
                if b[1] == "EXPIRY":
                    self.assertNotEqual(a[5], "UNKNOWN", c["caseID"])

    def test_causal_prefix(self):
        # dropping later probes never changes events before the next arrival
        for c in w.CFG["cases"]:
            probes = w.arrived_probes(c)
            full = w.replay(c)
            for m in range(1, len(probes)):
                cut = probes[m]["arrival"]
                kept = {p["number"] for p in probes[:m]}
                short = dict(c, observationFaults=c["observationFaults"] + [
                    {"type": "not_arrived", "metricTimeAfter_s": probes[m - 1]["metric"],
                     "metricTimeAtOrBefore_s": 1e9}])
                part = w.replay(short)
                self.assertEqual({p["number"] for p in w.arrived_probes(short)}, kept)
                self.assertEqual([e for e in part if e[0] < cut], [e for e in full if e[0] < cut], c["caseID"])


if __name__ == "__main__":
    unittest.main()
