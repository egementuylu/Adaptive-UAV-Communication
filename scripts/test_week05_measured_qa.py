"""Synthetic boundary fixtures ONLY, never measurement evidence."""
import unittest
from week05_measured_qa import clock, segments


class ClockTests(unittest.TestCase):
    def test_order_and_duplicates(self):
        a = clock([{'TimeUS': t} for t in [3, 2, 2, 4]])
        self.assertEqual(a['regressionIndices'], [1])
        self.assertEqual(a['duplicateIndices'], [2])
        self.assertFalse(a['alignmentEligible'])

    def test_invalid_and_empty(self):
        for t in [float('nan'), float('inf'), -1, .5, 2**53+2, None]:
            self.assertFalse(clock([{'TimeUS': t}])['alignmentEligible'])
        self.assertFalse(clock([])['alignmentEligible'])

    def test_closed_and_open(self):
        rows = [{'TimeUS': i*10, 'ArmState': s, 'idx': i} for i, s in enumerate([0, 1, 0, 1])]
        spans, issues, opened = segments(rows, 40)
        self.assertEqual(issues, [])
        self.assertTrue(opened)
        self.assertEqual([s['endKind'] for s in spans], ['CLOSED_ARM', 'OPEN_END_LAST_RAD'])

    def test_regressing_arm_rejected(self):
        spans, issues, _ = segments([{'TimeUS': 2, 'ArmState': 1, 'idx': 0},
                                   {'TimeUS': 1, 'ArmState': 0, 'idx': 1}], 5)
        self.assertEqual(spans, [])
        self.assertEqual(issues[0]['reason'], 'INVALID_ARM_CLOCK')

    def test_open_end_before_start(self):
        spans, issues, _ = segments([{'TimeUS': 0, 'ArmState': 0, 'idx': 0},
                                   {'TimeUS': 2, 'ArmState': 1, 'idx': 1}], 1)
        self.assertEqual(spans, [])
        self.assertEqual(issues, [{'reason': 'LAST_RAD_PRECEDES_ARM'}])

    def test_single_arm_is_candidate_not_invalid_clock(self):
        spans, issues, opened = segments([{'TimeUS': 2, 'ArmState': 1, 'idx': 0}], 10)
        self.assertEqual(spans, [{'startUS': 2, 'endUS': 10, 'endKind': 'OPEN_END_LAST_RAD'}])
        self.assertEqual(issues, [{'reason': 'SINGLE_ARM_EVENT'}])
        self.assertTrue(opened)

    def test_empty_arm_is_explicit(self):
        self.assertEqual(segments([], 10), ([], [{'reason': 'NO_ARM_EVENTS'}], False))

    def test_invalid_single_clock_rejected(self):
        for t in [float('nan'), -1, .5]:
            spans, issues, _ = segments([{'TimeUS': t, 'ArmState': 1, 'idx': 0}], 10)
            self.assertEqual(spans, [])
            self.assertEqual(issues, [{'reason': 'INVALID_ARM_CLOCK'}])


if __name__ == '__main__':
    unittest.main()
