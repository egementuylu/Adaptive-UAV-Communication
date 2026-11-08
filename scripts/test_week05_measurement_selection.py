"""Synthetic tests for week05_measurement_selection (no raw flight data)."""
import csv
import hashlib
import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock
import week05_measurement_selection as sel
from test_week05_ground_antenna_reference import HEAD, deg, log, rec
from week05_measurement_selection import (ROW_COLUMNS, SELECTION_SCHEMA_VERSION, classify, flight_window, load_policy,
                                          summarize, to_csv)

TAKEOFF, LANDING, END = 100.0, 400.0, 410.0
HOME = dict(lat=41.0, lon=29.0)


def row(i, t, north=100.0, flags='', gps=True, status=3, age=0.1):
    la, lo = deg(0.0, north)
    return dict(rad_index=i, timeus_exact=str(int(t * 1e6)), timestamp_s=t, flags=flags,
                lat_deg=la / 1e7 if gps else '', lon_deg=lo / 1e7 if gps else '', gps_index=i if gps else '',
                gps_status=status if gps else '', gps_age_s=age if gps else '')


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
        self.assertEqual((d[8]['role'], d[8]['any_post_recovery'], d[8]['range_m']), ('CALIBRATION', True, 110.0))
        self.assertEqual((d[8]['rad_recovery_class'], d[8]['rad_corroborated'], d[8]['gps_recovery_class'],
                          d[8]['gps_corroborated'], d[8]['candidate_status']),
                         ('POST_RECOVERY_UNVERIFIED', True, 'POST_RECOVERY_UNVERIFIED', True, 'CANDIDATE_NOT_APPROVED'))
        self.assertEqual((d[3]['gps_recovery_class'], d[1]['candidate_status']), ('', 'NOT_SELECTED'))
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

    def test_summary_and_csv_keep_flags_and_provenance_without_coordinates(self):
        flags_kept = 'COUNTER_SEGMENT_START;OPEN_FINAL_ARM_INTERVAL;RIGHT_CENSORED_RECORDING_END'
        decided = classify([row(1, TAKEOFF + 10, flags=flags_kept), row(2, TAKEOFF + 130),
                            row(3, TAKEOFF + 130, flags='POST_RECOVERY_UNVERIFIED;CORROBORATED_POST_RECOVERY'),
                            row(5, TAKEOFF + 131, flags='GPS_POST_RECOVERY_UNVERIFIED;GPS_CORROBORATED_POST_RECOVERY'),
                            row(4, TAKEOFF - 5)], TAKEOFF, None, END, HOME, 10.0, self.policy)
        s = summarize(decided)
        self.assertEqual(s['roles'], dict(CALIBRATION=1, EXCLUDED=1, HOLDOUT=3))
        # GPS-only post-recovery also leaves the "without post-recovery" sensitivity set
        self.assertEqual(s['rolesWithoutPostRecovery'], dict(CALIBRATION=1, EXCLUDED=1, HOLDOUT=1))
        self.assertEqual(s['postRecoveryBreakdown'], dict(radPost=1, gpsPost=1, gpsPostWithPreRad=1,
                                                          radPostWithPreGps=1))
        self.assertEqual(s['blocks'], {'0': dict(role='CALIBRATION', rows=1, guard=0),
                                       '2': dict(role='HOLDOUT', rows=3, guard=0)})
        text = to_csv(decided, 'B0', 'AB' * 32, 'policy-x').decode()
        rows = list(csv.DictReader(text.splitlines()))
        self.assertEqual(list(rows[0]), ROW_COLUMNS)
        self.assertEqual(rows[0]['export_flags'], flags_kept)  # verbatim, incl. RIGHT_CENSORED_RECORDING_END
        self.assertEqual({(r['selection_schema_version'], r['policy_id'], r['dataset'], r['dataset_sha256'])
                          for r in rows}, {(SELECTION_SCHEMA_VERSION, 'policy-x', 'B0', 'AB' * 32)})
        self.assertEqual([r['candidate_status'] for r in rows],
                         ['CANDIDATE_NOT_APPROVED'] * 4 + ['NOT_SELECTED'])
        for forbidden in ('lat', 'lon', '41.0', '29.0'):
            self.assertNotIn(forbidden, text)

    def test_validation_availability_and_gps_quality(self):
        only_pre_cal = classify([row(1, TAKEOFF + 10, status=3, age=0.1), row(2, TAKEOFF + 70, status=1, age=0.3),
                                 row(3, TAKEOFF + 130, flags='POST_RECOVERY_UNVERIFIED;CORROBORATED_POST_RECOVERY')],
                                TAKEOFF, None, END, HOME, 10.0, self.policy)
        va = summarize(only_pre_cal)['validationAvailability']
        self.assertEqual(va['withPostRecovery']['status'], 'HOLDOUT_AVAILABLE')
        self.assertEqual(va['withoutPostRecovery'], dict(calibrationRows=2, holdoutRows=0, status='NO_HOLDOUT'))
        self.assertIn('NO_HOLDOUT_WITHOUT_POST_RECOVERY', va['limitations'])
        self.assertIs(va['validatedHoldoutPerformanceClaimAllowed'], False)
        gq = summarize(only_pre_cal)['gpsQuality']
        self.assertEqual((gq['gpsStatusCounts'], gq['fixQualityRule'], gq['ageRule']),
                         ({'1': 1, '3': 2}, 'NONE_IN_POLICY_V1', 'NONE_IN_POLICY_V1'))
        self.assertEqual(gq['gpsAgeS'], dict(median=0.1, max=0.3))
        both = summarize(classify([row(1, TAKEOFF + 10), row(2, TAKEOFF + 130)], TAKEOFF, None, END, HOME, 10.0,
                                  self.policy))['validationAvailability']
        self.assertEqual(both['withoutPostRecovery']['status'], 'HOLDOUT_AVAILABLE')
        self.assertNotIn('NO_HOLDOUT_WITHOUT_POST_RECOVERY', both['limitations'])

    def test_run_never_overwrites_input_or_existing_output(self):
        with tempfile.TemporaryDirectory() as tmp:
            raw = Path(tmp) / 'synthetic.bin'
            data = log()
            raw.write_bytes(data)
            before = hashlib.sha256(data).hexdigest()
            existing = Path(tmp) / 'existing.csv'
            existing.write_bytes(b'keep me')
            with mock.patch.object(sel, 'audit_bytes', return_value=(data, dict(sha256=before))) as audit, \
                    mock.patch.object(sel, 'stated_south_offset', return_value=10.0):
                with self.assertRaisesRegex(ValueError, 'OUTPUT_IS_INPUT'):
                    sel.run(raw, 'B0', out_csv=raw)
                with self.assertRaisesRegex(ValueError, 'OUTPUT_EXISTS'):
                    sel.run(raw, 'B0', out_csv=existing)
                audit.assert_not_called()  # refused before reading or processing anything
                late = Path(tmp) / 'appears_later.csv'
                real_rows_for = sel.rows_for

                def rows_then_file_appears(*args):
                    late.write_bytes(b'created during processing')
                    return real_rows_for(*args)

                with mock.patch.object(sel, 'rows_for', side_effect=rows_then_file_appears):
                    with self.assertRaisesRegex(ValueError, 'OUTPUT_EXISTS'):
                        sel.run(raw, 'B0', out_csv=late)
                self.assertEqual(late.read_bytes(), b'created during processing')
                out = sel.run(raw, 'B0', out_csv=Path(tmp) / 'new.csv')
            self.assertEqual(hashlib.sha256(raw.read_bytes()).hexdigest(), before)
            self.assertEqual(existing.read_bytes(), b'keep me')
            self.assertEqual(hashlib.sha256((Path(tmp) / 'new.csv').read_bytes()).hexdigest(), out['rowCsvSha256'])
            self.assertEqual((out['selectionSchemaVersion'], out['fittingAuthorized']), (SELECTION_SCHEMA_VERSION, False))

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
