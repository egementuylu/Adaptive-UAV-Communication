"""Synthetic sensitivity boundaries, not flight acceptance evidence."""
import copy
import unittest
from test_week05_segment_diagnostic import fixture
from week05_arm_sensitivity import sensitivity


def opened():
    rows, log = fixture()
    log.update(file='synthetic', bytes=1000, badHeaderSpan=[100, 101], badHeaderCount=2)
    log['clocks']['RAD']['count'] = 3
    log['candidateSegmentsNotAccepted'][0]['endKind'] = 'OPEN_END_LAST_RAD'
    return rows, log


class ArmSensitivityTests(unittest.TestCase):
    def test_open_half_open_no_approval_no_mutation(self):
        rows, log = opened()
        original = copy.deepcopy((rows, log))
        t = sensitivity(rows, log, [.5])['thresholds'][0]
        self.assertEqual(t['policyA_candidateCount'], 0)
        self.assertEqual(t['policyB_hypotheticalCount'], 2)
        self.assertEqual(t['endpointStatus'], 'BOUNDS_UNVERIFIED')
        self.assertFalse(t['approvedMask'])
        self.assertFalse(t['fittingAuthorized'])
        self.assertEqual((rows, log), original)
        self.assertEqual([r['inputRow'] for r in t['rows']], [0,1,2])

    def test_age_equal_and_stale(self):
        rows, log = opened()
        ts = sensitivity(rows, log, [.499999, .5])['thresholds']
        self.assertEqual([t['policyB_hypotheticalCount'] for t in ts], [1,2])

    def test_missing_clock_hard_reject(self):
        rows, log = opened()
        del log['clocks']['GPS']
        t = sensitivity(rows, log, [1])['thresholds'][0]
        self.assertEqual(t['policyA_candidateCount'], 0)
        self.assertIsNone(t['policyB_hypotheticalCount'])

    def test_malformed_or_incomplete_last_rad(self):
        for key,value in [('rad_TimeUS','NaN'), ('rad_end_offset','1001'), ('rad_idx','4'), ('rad_idx','NaN')]:
            rows, log = opened()
            rows[-1][key] = value
            self.assertIsNone(sensitivity(rows, log, [1])['thresholds'][0]['policyB_hypotheticalCount'])
        rows, log = opened()
        log['clocks']['RAD']['count'] = 4
        self.assertIsNone(sensitivity(rows, log, [1])['thresholds'][0]['policyB_hypotheticalCount'])

    def test_duplicate_gps_identity_and_reboot(self):
        rows, log = opened()
        # Reuse of the identical preceding GPS is valid.
        self.assertEqual(sensitivity(rows,log,[1])['thresholds'][0]['policyB_hypotheticalCount'],2)
        for key,value in [('gps_end_offset','51'), ('rad_TimeUS','1')]:
            bad = copy.deepcopy(rows)
            bad[1][key] = value
            self.assertIsNone(sensitivity(bad,log,[1])['thresholds'][0]['policyB_hypotheticalCount'])

    def test_closed_and_anomaly_intersection(self):
        rows, log = opened()
        log['candidateSegmentsNotAccepted'][0]['endKind'] = 'CLOSED_ARM'
        t = sensitivity(rows,log,[1])['thresholds'][0]
        self.assertEqual((t['policyA_candidateCount'],t['policyB_hypotheticalCount']), (2,2))
        self.assertEqual(t['radEndOffsetsWithinBadHeaderEnvelope_inputRows'], [0,1])
        self.assertEqual(t['endpointStatus'],'NO_OPEN_INTERVAL')

    def test_arm_hard_reject(self):
        rows, log = opened()
        log['armIssues'] = [{'reason':'UNKNOWN_OR_REPEATED_STATE'}]
        self.assertIsNone(sensitivity(rows,log,[1])['thresholds'][0]['policyB_hypotheticalCount'])


if __name__ == '__main__':
    unittest.main()
