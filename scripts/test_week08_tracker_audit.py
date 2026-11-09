import csv
import json
import pathlib
import subprocess
import sys
import tempfile
import unittest

import week08_tracker_audit as a


class Week08AuditTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.folder = pathlib.Path(self.temp.name)
        self.scalar, self.tracker = a.scalar_expected(), a.tracker_expected()
        self.meta = dict(schemaVersion=1, designID='W8-TRACKER-PLAY-V1', scalarDesignID='W8-SCALAR-PLAY-V1',
                         sourceSHA='a'*40, sourceTree='b'*40, scalarRows=len(self.scalar), trackerRows=len(self.tracker),
                         inputProvenance='ASSUMED', outputProvenance='DERIVED', fittingAuthorized=False,
                         approvedMeasurements=0, hardwareApplicability='NOT_ESTABLISHED')
        self.write()

    def write(self):
        (self.folder/'experiment.json').write_text(json.dumps(self.meta))
        for name, header, rows in [('scalar', a.SCALAR_HEADER, self.scalar), ('tracker', a.TRACKER_HEADER, self.tracker),
                                   ('summary', a.SUMMARY_HEADER, a.summarize(self.tracker))]:
            with (self.folder/(name+'.csv')).open('w', newline='') as stream:
                writer = csv.DictWriter(stream, fieldnames=header)
                writer.writeheader()
                writer.writerows(rows)

    def rejects(self):
        with self.assertRaises((ValueError, KeyError)):
            a.audit(self.folder)


    def test_summary_generation_is_exclusive_and_audited(self):
        file = self.folder/'summary.csv'
        file.unlink()
        self.assertEqual(a.audit(self.folder, write_summary=True)['status'], 'PASS')
        original = file.read_bytes()
        with self.assertRaises(FileExistsError):
            a.audit(self.folder, write_summary=True)
        self.assertEqual(file.read_bytes(), original)

    def test_asymmetric_beamwidth_axes(self):
        self.assertAlmostEqual(a.angular_loss(0, 5, 30, 10), 3)
        self.assertAlmostEqual(a.angular_loss(15, 0, 30, 10), 3)
        self.assertAlmostEqual(a.angular_loss(0, 5, 10, 30), 1/3)

    def test_summary_tampering_and_schema_rejected(self):
        file = self.folder/'summary.csv'
        original = file.read_text()
        rows = list(csv.DictReader(original.splitlines()))
        for field in a.SUMMARY_HEADER[3:]:
            changed = [dict(r) for r in rows]
            changed[2][field] = str(float(changed[2][field])+1)
            with file.open('w', newline='') as stream:
                writer = csv.DictWriter(stream, fieldnames=a.SUMMARY_HEADER)
                writer.writeheader()
                writer.writerows(changed)
            self.rejects()
        for changed in (rows[:-1], rows+[rows[0]], rows[1:]+[rows[1]]):
            with file.open('w', newline='') as stream:
                writer = csv.DictWriter(stream, fieldnames=a.SUMMARY_HEADER)
                writer.writeheader()
                writer.writerows(changed)
            self.rejects()
        file.write_text(original.replace('meanPoseError_deg', 'wrongHeader', 1))
        self.rejects()
        file.write_text(original.replace(rows[0]['meanPoseError_deg'], 'nan', 1))
        self.rejects()

    def test_valid_and_frozen_hand_oracle(self):
        self.assertEqual(a.audit(self.folder)['trackerRows'], 1944)
        hand = [r['output_deg'] for r in self.scalar if r['sequenceID'] == 'hand']
        self.assertEqual(hand, [0, 0, 0, 1, 3, 3, 3, 3, 1, -2, -2])
        self.assertEqual(len(self.scalar), 48)

    def test_motor_output_and_rf_tampering_rejected(self):
        for field in ('pan_deg', 'tilt_deg', 'motorPanUnwrapped_deg', 'outputPanUnwrapped_deg',
                      'commandAge_s', 'gain_dBi', 'rxPower_dBm', 'losAz_deg'):
            self.tracker = a.tracker_expected()
            row = next(r for r in self.tracker if r['mode'] == 'play' and r['time_s'] > 1)
            row[field] += .01
            self.write()
            self.rejects()

    def test_scalar_transition_tampering_rejected(self):
        self.scalar[5]['previousOutput_deg'] += .1
        self.write()
        self.rejects()

    def test_missing_duplicate_and_link_substitution_rejected(self):
        self.tracker.pop()
        self.write()
        self.rejects()
        self.tracker = a.tracker_expected()
        self.tracker[-1] = self.tracker[0]
        self.write()
        self.rejects()
        self.tracker = a.tracker_expected()
        self.tracker[0]['link'] = 'video'
        self.write()
        self.rejects()

    def test_nonfinite_and_forged_admission_rejected(self):
        self.tracker[10]['rxPower_dBm'] = float('nan')
        self.write()
        self.rejects()
        self.tracker = a.tracker_expected()
        for key, value in [('fittingAuthorized', True), ('approvedMeasurements', 1),
                           ('hardwareApplicability', 'PASS'), ('sourceSHA', 'no'), ('trackerRows', 1)]:
            original = self.meta[key]
            self.meta[key] = value
            self.write()
            self.rejects()
            self.meta[key] = original

    def test_schema_extra_cells_and_duplicate_header_rejected(self):
        file = self.folder/'scalar.csv'
        original = file.read_text()
        lines = original.splitlines()
        lines[1] += ',surplus'
        file.write_text('\n'.join(lines)+'\n')
        self.rejects()
        file.write_text(original.replace('halfWidth_deg', 'motor_deg', 1))
        self.rejects()

    def test_output_grid_invariance_separate_replay(self):
        fine = a.tracker_expected(.05)
        lookup = {(r['caseID'], r['mode'], r['link'], round(r['time_s'], 8)): r for r in fine}
        for row in self.tracker:
            if row['mode'] == 'ideal':
                continue  # IDEAL keyhole hold is explicitly output-sampled baseline.
            other = lookup[(row['caseID'], row['mode'], row['link'], round(row['time_s'], 8))]
            for field in ('pan_deg', 'tilt_deg', 'rxPower_dBm'):
                self.assertAlmostEqual(row[field], other[field], places=9)

    def test_optimized_python_still_rejects_tampering(self):
        self.scalar[4]['output_deg'] += 1
        self.write()
        result = subprocess.run([sys.executable, '-O', '-B', str(pathlib.Path(a.__file__)), str(self.folder)],
                                capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn('"status": "PASS"', result.stdout)


if __name__ == '__main__':
    unittest.main()
