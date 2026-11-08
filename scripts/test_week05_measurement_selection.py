"""Synthetic tests for week05_measurement_selection (no raw flight data)."""
import json
import tempfile
import unittest
from pathlib import Path
from test_week05_ground_antenna_reference import HEAD, deg, log, rec
from week05_measurement_selection import classify, flight_window, load_policy, summarize, to_csv

TAKEOFF, LANDING, END = 100.0, 400.0, 410.0
HOME = dict(lat=41.0, lon=29.0)


def row(i, t, north=100.0, flags='', gps=True):
    la, lo = deg(0.0, north)
    return dict(rad_index=i, timeus_exact=str(int(t * 1e6)), timestamp_s=t, flags=flags,
                lat_deg=la / 1e7 if gps else '', lon_deg=lo / 1e7 if gps else '')


class MeasurementSelectionTests(unittest.TestCase):
    def setUp(self):
        self.policy = load_policy()

    def decide(self, rows):
        return {d['rad_index']: d for d in classify(rows, TAKEOFF, LANDING, END, HOME, 10.0, self.policy)}

    def test_policy_file_is_conservative(self):
        p = self.policy
        self.assertEqual((p['fittingAuthorized'], p['rssi']['use'], p['partition']['rowRandomSplit']),
                         (False, 'RELATIVE_RAW_ONLY', False))
        with tempfile.TemporaryDirectory() as tmp:
            bad = dict(p, fittingAuthorized=True)
            path = Path(tmp) / 'p.json'
            path.write_text(json.dumps(bad))
            with self.assertRaisesRegex(ValueError, 'POLICY_MUST_NOT_AUTHORIZE'):
                load_policy(path)

    def test_exclusion_reasons(self):
        d = self.decide([
            row(1, TAKEOFF - 1), row(2, LANDING + 1), row(3, 110, gps=False), row(4, 110, north=5.0),
            row(5, 110, flags='SUSPECT_RADIO_STATUS'), row(6, 110, flags='POST_RECOVERY_UNVERIFIED'),
            row(7, 110, flags='GPS_POST_RECOVERY_UNVERIFIED'),
            row(8, 110, flags='POST_RECOVERY_UNVERIFIED;CORROBORATED_POST_RECOVERY;'
                              'GPS_POST_RECOVERY_UNVERIFIED;GPS_CORROBORATED_POST_RECOVERY'),
            row(9, 110, flags='SHORT_CHAIN_ISLAND')])
        self.assertEqual(d[1]['reasons'], 'NOT_FLYING')
        self.assertEqual(d[2]['reasons'], 'NOT_FLYING')
        self.assertEqual((d[3]['reasons'], d[3]['range_m']), ('NO_GPS_SUPPORT', None))
        self.assertEqual((d[4]['reasons'], d[4]['range_m']), ('CLOSE_RANGE', 15.0))  # 5 m north of home + 10 m offset
        self.assertEqual(d[5]['reasons'], 'FLAG_SUSPECT_RADIO_STATUS')
        self.assertEqual(d[6]['reasons'], 'POST_RECOVERY_NOT_INCLUDED')
        self.assertEqual(d[7]['reasons'], 'GPS_POST_RECOVERY_NOT_INCLUDED')
        self.assertEqual((d[8]['role'], d[8]['post_recovery'], d[8]['range_m']), ('CALIBRATION', True, 110.0))
        self.assertEqual(d[9]['reasons'], 'FLAG_SHORT_CHAIN_ISLAND')

    def test_right_censored_final_seconds(self):
        # a right-censored file has no landing: the flying window runs to the end of the recording
        rows = [row(1, END - 2.5, flags='RIGHT_CENSORED_RECORDING_END'),
                row(2, END - 1.5, flags='RIGHT_CENSORED_RECORDING_END'), row(3, END - 1.5)]
        d = {x['rad_index']: x for x in classify(rows, TAKEOFF, None, END, HOME, 10.0, self.policy)}
        self.assertEqual([d[i]['reasons'] for i in (1, 2, 3)], ['', 'RIGHT_CENSORED_FINAL_SECONDS', ''])

    def test_time_blocks_cycle_and_guards(self):
        d = self.decide([row(1, TAKEOFF + 2), row(2, TAKEOFF + 54), row(3, TAKEOFF + 56), row(4, TAKEOFF + 62),
                         row(5, TAKEOFF + 66), row(6, TAKEOFF + 130), row(7, TAKEOFF + 190), row(8, TAKEOFF + 250)])
        got = [(d[i]['block'], d[i]['role']) for i in range(1, 9)]
        self.assertEqual(got, [(0, 'CALIBRATION'), (0, 'CALIBRATION'), (0, 'GUARD'), (1, 'GUARD'),
                               (1, 'CALIBRATION'), (2, 'HOLDOUT'), (3, 'CALIBRATION'), (4, 'CALIBRATION')])

    def test_summary_and_csv_have_no_coordinates(self):
        decided = classify([row(1, TAKEOFF + 10), row(2, TAKEOFF + 130),
                            row(3, TAKEOFF + 130, flags='POST_RECOVERY_UNVERIFIED;CORROBORATED_POST_RECOVERY'),
                            row(4, TAKEOFF - 5)], TAKEOFF, LANDING, END, HOME, 10.0, self.policy)
        s = summarize(decided)
        self.assertEqual(s['roles'], dict(CALIBRATION=1, EXCLUDED=1, HOLDOUT=2))
        self.assertEqual(s['rolesWithoutPostRecovery'], dict(CALIBRATION=1, EXCLUDED=1, HOLDOUT=1))
        self.assertEqual(s['blocks'], {'0': dict(role='CALIBRATION', rows=1, guard=0),
                                       '2': dict(role='HOLDOUT', rows=2, guard=0)})
        text = to_csv(decided).decode()
        self.assertEqual(text.splitlines()[0], 'rad_index,timeus_exact,role,block,range_m,post_recovery,reasons')
        self.assertNotIn('41.0', text)

    def test_flight_window_from_log(self):
        takeoff, landing, end, home = flight_window(log())
        self.assertEqual((takeoff, landing, end), (12.0, None, 12.0))
        landed = log() + rec(20, 'QBfBBBBBB', 30_000_000, 0, 0.0, 0, 0, 0, 0, 3, 0)
        self.assertEqual(flight_window(landed)[1:3], (30.0, 30.0))
        self.assertEqual(home['timeS'], 9.0)
        stat11 = rec(20, 'QBfBBBBBB', 11_000_000, 0, 0.0, 1, 0, 0, 0, 1, 0)
        earlier = rec(20, 'QBfBBBBBB', 10_500_000, 1, 1.0, 1, 0, 0, 0, 3, 0) + stat11  # 1->0 before take-off
        self.assertEqual(log().count(stat11), 1)
        self.assertIsNone(flight_window(log().replace(stat11, earlier))[1])


if __name__ == '__main__':
    unittest.main()
