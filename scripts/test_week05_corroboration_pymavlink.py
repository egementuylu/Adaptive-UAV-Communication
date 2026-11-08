"""Synthetic tests for the pymavlink cross-check arithmetic (pymavlink not needed)."""
import unittest
from week05_corroboration_pymavlink import recompute


def rows(dsf_bytes_ok=True, step=False):
    dsf = [(1033, dict(TimeUS=1, Bytes=1000, Dp=0)),
           (2033, dict(TimeUS=2, Bytes=967 if dsf_bytes_ok else 900, Dp=0))]
    gps = [(0, dict(TimeUS=1_000_000 * k + (300_000 if step and k == 3 else 0), Status=3, GWk=2300,
                    GMS=1_000 * k)) for k in range(5)]
    stat = [(0, dict(TimeUS=k, Armed=1 if k < 3 else 0, isFlying=0, Stage=3)) for k in range(5)]
    return dict(DSF=dsf, GPS=gps, STAT=stat, ARM=[(0, dict(TimeUS=2, ArmState=0))], EV=[(0, dict(TimeUS=2, Id=11))])


class LibraryCrosscheckTests(unittest.TestCase):
    def test_consistent_dsf_and_clock(self):
        r = recompute(rows(), [1500, 1600], 33)
        self.assertEqual(r['dsfResidualHistogram'], {'0': 1})
        self.assertEqual(r['dsfSpanningResidual'], 0)
        self.assertEqual(r['gnssStepsAboveReport'], 0)
        self.assertEqual(r['statTransitions'], [('3', 0)])
        self.assertEqual(r['finalStat']['Armed'], 0)

    def test_inconsistent_dsf_and_clock_step_are_counted(self):
        r = recompute(rows(dsf_bytes_ok=False, step=True), [1500, 1600], 33)
        self.assertEqual(r['dsfSpanningResidual'], 67)
        self.assertEqual(r['gnssStepsAboveReport'], 2)


if __name__ == '__main__':
    unittest.main()
