"""SYNTHETIC fixtures only; no flight measurement or calibration evidence."""
import copy
import contextlib
import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from week05_segment_diagnostic import diagnose, exact_uint, main


def fixture():
    rows = [{'rad_idx': str(i), 'rad_end_offset': str(100+i), 'rad_TimeUS': str(t),
             'gps_idx': '0', 'gps_end_offset': '50', 'gps_TimeUS': '1000000',
             'precedingGpsAge_s': str((t-1000000)/1e6),
             'provenance': 'DERIVED_DIAGNOSTIC_NOT_ACCEPTED'}
            for i, t in enumerate([1000000, 1500000, 2000000])]
    log = {'clocks': {k: {'alignmentEligible': True} for k in ('RAD', 'GPS')},
           'armIssues': [], 'candidateSegmentsNotAccepted': [
               {'startUS': 1000000, 'endUS': 2000000, 'endKind': 'CLOSED_ARM'}],
           'alignmentDiagnostic': {'pairedCount': len(rows)}}
    return rows, log


class SegmentDiagnosticTests(unittest.TestCase):
    def test_closed_half_open_boundaries_and_no_mutation(self):
        rows, log = fixture()
        before = copy.deepcopy((rows, log))
        a = diagnose(rows, log, .5)
        self.assertEqual([r['candidateMask'] for r in a['rows']], [True, True, False])
        self.assertEqual(a['approvedCount'], 0)
        self.assertFalse(a['fittingAuthorized'])
        self.assertEqual((rows, log), before)

    def test_stale_strict_boundary(self):
        rows, log = fixture()
        a = diagnose(rows, log, .499999)
        self.assertIn('GPS_STALE_DIAGNOSTIC_RULE', a['rows'][1]['rejectionReasons'])
        self.assertNotIn('GPS_STALE_DIAGNOSTIC_RULE', diagnose(rows, log, .5)['rows'][1]['rejectionReasons'])

    def test_bad_limits(self):
        rows, log = fixture()
        for value in (-1, float('nan'), float('inf'), True):
            with self.assertRaises(ValueError):
                diagnose(rows, log, value)

    def test_repeated_gps_is_valid(self):
        rows, log = fixture()
        self.assertEqual(diagnose(rows, log, 2)['structuralErrors'], [])

    def test_rad_regression_duplicate_and_offsets_fail_closed(self):
        for key in ('rad_idx', 'rad_TimeUS', 'rad_end_offset'):
            for value in ('0', '1000000') if key == 'rad_TimeUS' else ('0',):
                rows, log = fixture()
                rows[1][key] = value
                self.assertEqual(diagnose(rows, log, 2)['candidateCount'], 0)

    def test_bad_pair_fields_fail_closed(self):
        for key, value in [('gps_TimeUS', '2000001'), ('precedingGpsAge_s', 'NaN'),
                           ('precedingGpsAge_s', '999'), ('rad_idx', '-1'),
                           ('rad_TimeUS', '1.5'), ('provenance', 'APPROVED')]:
            rows, log = fixture()
            rows[0][key] = value
            self.assertEqual(diagnose(rows, log, 2)['candidateCount'], 0)

    def test_gps_identity_and_order(self):
        for key, value in [('gps_end_offset', '51'), ('gps_idx', '1')]:
            rows, log = fixture()
            rows[0][key] = value
            self.assertEqual(diagnose(rows, log, 2)['candidateCount'], 0)
        for key in ('gps_end_offset', 'gps_TimeUS'):
            rows, log = fixture()
            rows[1]['gps_idx'] = '1'
            rows[1][key] = rows[0][key]
            self.assertEqual(diagnose(rows, log, 2)['candidateCount'], 0)

    def test_malformed_span_fails_closed(self):
        for value in (None, float('nan'), True, '1.5'):
            rows, log = fixture()
            log['candidateSegmentsNotAccepted'][0]['endUS'] = value
            self.assertEqual(diagnose(rows, log, 2)['candidateCount'], 0)
        rows, log = fixture()
        log['candidateSegmentsNotAccepted'] = [None]
        self.assertEqual(diagnose(rows, log, 2)['candidateCount'], 0)

    def test_invalid_span_and_overlap(self):
        for end in (0, 1000000):
            rows, log = fixture()
            log['candidateSegmentsNotAccepted'][0]['endUS'] = end
            self.assertEqual(diagnose(rows, log, 2)['candidateCount'], 0)
        rows, log = fixture()
        log['candidateSegmentsNotAccepted'] *= 2
        self.assertEqual(diagnose(rows, log, 2)['candidateCount'], 0)

    def test_open_end_never_selected(self):
        rows, log = fixture()
        log['candidateSegmentsNotAccepted'][0]['endKind'] = 'OPEN_END_LAST_RAD'
        self.assertEqual(diagnose(rows, log, 2)['candidateCount'], 0)

    def test_arm_issues_ineligible_clocks_and_population(self):
        rows, log = fixture()
        for kind in ('RAD', 'GPS'):
            bad = copy.deepcopy(log)
            bad['clocks'][kind]['alignmentEligible'] = False
            self.assertEqual(diagnose(rows, bad, 2)['candidateCount'], 0)
        log['armIssues'] = [{'reason': 'UNKNOWN_OR_REPEATED_STATE'}]
        self.assertEqual(diagnose(rows, log, 2)['candidateCount'], 0)
        log['armIssues'] = []
        self.assertEqual(diagnose(rows[:-1], log, 2)['candidateCount'], 0)
        self.assertEqual(diagnose([], log, 2)['candidateCount'], 0)

    def test_clock_exactness(self):
        self.assertEqual(exact_uint(str(2**53)), 2**53)
        for value in (2**53+1, True, None, '-1', 'NaN', '1.0'):
            with self.assertRaises(ValueError):
                exact_uint(value)

    def test_cli_refuses_existing_output(self):
        with tempfile.TemporaryDirectory() as folder:
            out = Path(folder) / 'existing'
            out.mkdir()
            marker = out / 'marker'
            marker.write_text('unchanged', encoding='utf-8')
            with patch('sys.argv', ['diagnostic', '--evidence', folder,
                                   '--max-gps-age-s', '.25', '--out', str(out)]), \
                    contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit) as exc:
                main()
            self.assertEqual(exc.exception.code, 2)
            self.assertEqual(marker.read_text(encoding='utf-8'), 'unchanged')

    def test_cli_rejects_noncanonical_and_duplicate_populations(self):
        identity = json.loads((Path(__file__).resolve().parents[1] / 'config/week05_data_readiness.json').read_text())['rawIdentities'][0]
        for logs in ([{'file': 'UNKNOWN.BIN'}], [identity, identity]):
            with tempfile.TemporaryDirectory() as folder:
                root = Path(folder)
                (root / 'report.json').write_text(json.dumps({'logs': logs}), encoding='utf-8')
                with patch('sys.argv', ['diagnostic', '--evidence', folder,
                                       '--max-gps-age-s', '.25', '--out', str(root / 'new')]), \
                        contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit) as exc:
                    main()
                self.assertEqual(exc.exception.code, 2)
                self.assertFalse((root / 'new').exists())


if __name__ == '__main__':
    unittest.main()
