import copy
import csv
import json
import unittest
from pathlib import Path
from week06_export_audit import audit_rows


class ExportAuditTests(unittest.TestCase):
    def setUp(self):
        p = Path(__file__).resolve().parents[1]/'evidence/week06-experiment-20261109'
        def read(name):
            with (p/name).open(newline='', encoding='utf-8') as f:
                return list(csv.DictReader(f))
        self.s = read('samples.csv'); self.m = read('metrics.csv')
        self.meta = json.loads((p/'experiment.json').read_text())

    def test_actual_archived_matlab_export(self):
        self.assertEqual(audit_rows(self.s, self.m, self.meta)['metrics'], 24)

    def test_adversarial_sample_changes_rejected(self):
        for field, value in [('role', 'CALIBRATION'), ('blockId', 'cal-0'),
                             ('sampleId', '0'), ('time_s', '0'), ('linkId', 'B0'),
                             ('distance_m', 'nan'), ('observed_dB', '0'),
                             ('fittedPrediction_dB', 'inf'), ('fsplPrediction_dB', '1')]:
            with self.subTest(field=field):
                rows = copy.deepcopy(self.s); rows[8][field] = value
                with self.assertRaises(ValueError): audit_rows(rows, self.m, self.meta)

    def test_forged_metrics_rejected(self):
        for field in ['rmse_dB', 'mae_dB', 'bias_dB', 'count', 'fittedExponent', 'generatingExponent']:
            rows = copy.deepcopy(self.m); rows[0][field] = '123'
            with self.subTest(field=field), self.assertRaises(ValueError):
                audit_rows(self.s, rows, self.meta)

    def test_missing_duplicate_and_extra_rows_rejected(self):
        for s, m in [(self.s[:-1], self.m), (self.s+[self.s[0]], self.m),
                     (self.s, self.m[:-1]), (self.s, self.m[1:]+[self.m[1]])]:
            with self.assertRaises(ValueError): audit_rows(s, m, self.meta)

    def test_false_admission_and_wrong_design_rejected(self):
        for key, value in [('fittingAuthorized', True), ('approvedMeasurements', 1),
                           ('inputProvenance', 'MEASURED'), ('designRef', 'changed'),
                           ('testedSourceSHA', 'not-a-sha')]:
            meta = dict(self.meta); meta[key] = value
            with self.assertRaises(ValueError): audit_rows(self.s, self.m, meta)
