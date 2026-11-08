"""Synthetic tests for week05_normalized_export (no raw flight data)."""
import csv
import hashlib
import io
import struct
import tempfile
import unittest
from pathlib import Path
from test_week05_recovery_corroboration import build, corrupt
import week05_normalized_export as export_module
from unittest import mock
from week05_normalized_export import COLUMNS, SCHEMA_VERSION, rows_for, run, scaled_value, to_csv

HEAD = b'\xa3\x95'
PACK = dict(Q='Q', B='B', H='H', I='I', b='b', d='d', N='16s', Z='64s', c='h', L='i', e='i', f='f')
GPS_ENC = 'QBBIHBcLLeffffB'
GPS_COLS = 'TimeUS,I,Status,GMS,GWk,NSats,HDop,Lat,Lng,Alt,Spd,GCrs,VZ,Yaw,U'


def fmt(tid, name, enc, cols):
    size = 3 + struct.calcsize('<' + ''.join(PACK[c] for c in enc))
    return HEAD + b'\x80' + struct.pack('<BB4s16s64s', tid, size, name, enc.encode(), cols.encode())


def rec(tid, enc, *v):
    return HEAD + bytes([tid]) + struct.pack('<' + ''.join(PACK[c] for c in enc), *v)


def rad(t, rxe=10, rem=150, fixed=0):
    return rec(79, 'QBBBBBHH', t, 150, rem, 100, 50, 40, rxe, fixed)


def gps(t, inst=0, lat=101234567):  # synthetic coordinates (not a real site)
    return rec(94, GPS_ENC, t, inst, 3, 1000, 2300, 20, 47, lat, 207654321, 6939, 0.0, 0.0, 0.0, 0.0, 0)


def arm(t, state):
    return rec(9, 'QBIBB', t, state, 0, 0, 2)


def log(body, fmtu=True):
    parts = [HEAD + b'\x80' + struct.pack('<BB4s16s64s', 128, 89, b'FMT', b'BBnNZ', b'Type,Length,Name,Format,Columns'),
             fmt(79, b'RAD', 'QBBBBBHH', 'TimeUS,RSSI,RemRSSI,TxBuf,Noise,RemNoise,RxErrors,Fixed'),
             fmt(94, b'GPS', GPS_ENC, GPS_COLS), fmt(9, b'ARM', 'QBIBB', 'TimeUS,ArmState,ArmChecks,Forced,Method'),
             fmt(81, b'MULT', 'Qbd', 'TimeUS,Id,Mult'), fmt(82, b'FMTU', 'QBNN', 'TimeUS,FmtType,UnitIds,MultIds'),
             rec(81, 'Qbd', 0, ord('G'), 1.0000000116860974e-07), rec(81, 'Qbd', 0, ord('B'), 0.009999999776482582)]
    if fmtu:
        parts.append(rec(82, 'QBNN', 0, 94, b's#-s-S-DUmnhnh-', b'F--C-0BGGB000--'))
    return b''.join(parts + body)


class NormalizedExportTests(unittest.TestCase):
    def rows(self, body, **kw):
        return rows_for(log(body, **kw), 'B0', 'X' * 64)[0]

    def test_preceding_gps_pairing_scaling_and_support(self):
        rows = self.rows([rad(5), gps(10), rad(15), gps(20), rad(20), rad(30)])
        self.assertIn('OUTSIDE_GPS_SUPPORT', rows[0]['flags'])
        self.assertEqual(rows[0]['lat_deg'], '')
        self.assertEqual((rows[1]['gps_timeus_exact'], rows[1]['gps_age_s']), ('10', 5e-6))
        self.assertEqual(rows[2]['gps_timeus_exact'], '20')  # equal time pairs, no lookahead
        self.assertIn('OUTSIDE_GPS_SUPPORT', rows[3]['flags'])  # after last GPS: no extrapolation
        self.assertEqual((rows[1]['lat_raw'], rows[1]['lat_deg'], rows[1]['alt_m'], rows[1]['gps_hdop']),
                         (101234567, 10.1234567, 69.39, 0.47))

    def test_missing_fmtu_leaves_scaled_values_unavailable(self):
        row = self.rows([gps(1), rad(2), gps(3)], fmtu=False)[0]
        self.assertEqual((row['lat_raw'], row['lat_deg']), (101234567, ''))

    def test_counter_segments_and_reset_aware_deltas(self):
        rows = self.rows([gps(1), rad(2, rxe=10), rad(3, rxe=15), rad(4, rxe=2), rad(5, rxe=4)])
        self.assertEqual([r['counter_segment'] for r in rows], [0, 0, 1, 1])
        self.assertEqual([r['delta_rxerrors'] for r in rows], ['', 5, '', 2])
        self.assertEqual(rows[1]['delta_t_s'], 1e-6)
        self.assertIn('COUNTER_SEGMENT_START', rows[2]['flags'])

    def test_arm_state_open_interval_and_suspect_status(self):
        rows = self.rows([gps(1), rad(2), arm(3, 1), rad(4, rem=0), arm(5, 0), rad(6), arm(7, 1), rad(8)])
        self.assertEqual([r['arm_state'] for r in rows], ['UNKNOWN', 1, 0, 1])
        self.assertIn('SUSPECT_RADIO_STATUS', rows[1]['flags'])
        self.assertNotIn('OPEN_FINAL_ARM_INTERVAL', rows[1]['flags'])
        self.assertIn('OPEN_FINAL_ARM_INTERVAL', rows[3]['flags'])

    def test_decoded_fields_unavailable_and_never_eligible(self):
        for row in self.rows([gps(1), rad(2), rad(3)]):
            self.assertEqual([row[c] for c in ('rssi_decoded', 'remote_rssi_decoded', 'noise_decoded',
                                               'remote_noise_decoded')], ['', '', '', ''])
            self.assertEqual(row['eligibility'], 'NOT_EVALUATED')

    def test_post_recovery_rows_are_flagged(self):
        rows = self.rows([gps(1), rad(2), b'junk', gps(3)] + [rad(4 + k) for k in range(12)] + [gps(99)])
        self.assertNotIn('POST_RECOVERY_UNVERIFIED', rows[0]['flags'])
        self.assertIn('POST_RECOVERY_UNVERIFIED', rows[1]['flags'])
        self.assertIn('GPS_POST_RECOVERY_UNVERIFIED', rows[1]['flags'])

    def test_uncorroborated_post_recovery_keeps_only_taint(self):
        rows = self.rows([gps(1), rad(2), b'junk', gps(3)] + [rad(4 + k) for k in range(12)] + [gps(99)])
        self.assertIn('POST_RECOVERY_UNVERIFIED', rows[1]['flags'])  # no DSF: accounting not established
        self.assertNotIn('CORROBORATED_POST_RECOVERY', rows[1]['flags'])
        self.assertNotIn('GPS_CORROBORATED_POST_RECOVERY', rows[1]['flags'])

    def test_owner_1b_2b_flags_are_additive(self):
        rows, extra = rows_for(corrupt(build(), 6), 'B0', 'X' * 64)
        post = [r for r in rows if r['recovery_class'] == 'POST_RECOVERY_UNVERIFIED']
        self.assertTrue(post)
        for row in post:
            flags = row['flags'].split(';')
            self.assertLess(flags.index('POST_RECOVERY_UNVERIFIED'), flags.index('CORROBORATED_POST_RECOVERY'))
            self.assertIn('GPS_CORROBORATED_POST_RECOVERY', flags)
            self.assertEqual(row['eligibility'], 'NOT_EVALUATED')
        for row in rows:
            if row['recovery_class'] == 'PRE_RECOVERY':
                self.assertNotIn('CORROBORATED_POST_RECOVERY', row['flags'])
            self.assertIn('RIGHT_CENSORED_RECORDING_END', row['flags'])
        self.assertEqual((extra['postRecoveryCorroboration']['status'], extra['taintCleared'],
                          extra['finalArmInterval']['classification']),
                         ('CORROBORATED', False, 'RIGHT_CENSORED_RECORDING_END'))
        closed, _ = rows_for(build(arm_off_at=200), 'B1', 'X' * 64)
        self.assertFalse(any('RIGHT_CENSORED_RECORDING_END' in r['flags'] for r in closed))
        stat_off, _ = rows_for(build(stat_armed_end=0), 'B1', 'X' * 64)  # STAT shows disarm, ARM does not
        self.assertTrue(all('OPEN_FINAL_ARM_INTERVAL' in r['flags'] for r in stat_off))
        self.assertFalse(any('RIGHT_CENSORED_RECORDING_END' in r['flags'] for r in stat_off))

    def test_schema_v01_active(self):
        rows = self.rows([gps(1), rad(2), gps(3)])
        self.assertEqual((SCHEMA_VERSION, rows[0]['schema_version']), ('adaptive-uav-common-timeseries/0.1',) * 2)
        self.assertIn('schema v0.1 ACTIVE', rows[0]['provenance'])

    def test_multiple_gps_instances_fail_closed(self):
        with self.assertRaisesRegex(ValueError, 'GPS_INSTANCE_AMBIGUITY'):
            self.rows([gps(1, inst=0), gps(2, inst=1), rad(3)])

    def test_csv_columns_and_scaling_helper(self):
        rows = self.rows([gps(1), rad(2)])
        parsed = list(csv.DictReader(io.StringIO(to_csv(rows).decode())))
        self.assertEqual(list(parsed[0]), COLUMNS)
        self.assertEqual(scaled_value(47, 0.01), 0.47)

    def test_time_order_is_verified_not_repaired(self):
        cases = [
            ([gps(10_000_000), gps(5_000_000), gps(20_000_000), rad(12_000_000)], 'TIME_ORDER_VIOLATION:GPS'),
            ([gps(1), gps(1), rad(2)], 'DUPLICATE_TIMESTAMP:GPS'),
            ([gps(1), arm(5, 1), arm(3, 0), rad(6)], 'TIME_ORDER_VIOLATION:ARM'),
            ([gps(1), arm(5, 1), arm(5, 0), rad(6)], 'DUPLICATE_TIMESTAMP:ARM'),
            ([gps(1), rad(9), rad(4), gps(99)], 'TIME_ORDER_VIOLATION:RAD'),
            ([gps(1), rad(4), rad(4), gps(99)], 'DUPLICATE_TIMESTAMP:RAD'),
            # ambiguous reboot: the clock restarts near zero; no silent segmentation
            ([gps(50_000_000), rad(50_000_001), gps(1_000), rad(2_000)], 'TIME_ORDER_VIOLATION:'),
        ]
        for body, code in cases:
            with self.assertRaisesRegex(ValueError, code):
                self.rows(body)

    def test_equal_times_across_types_mean_at_or_before(self):
        rows = self.rows([gps(10), arm(20, 1), rad(20), gps(30)])
        self.assertEqual((rows[0]['gps_timeus_exact'], rows[0]['arm_state']), ('10', 1))

    def test_export_never_overwrites_raw_or_existing_target(self):
        data = log([gps(1), rad(2)])
        digest = hashlib.sha256(data).hexdigest().upper()
        with tempfile.TemporaryDirectory() as d:
            out = Path(d) / 'out'
            out.mkdir()
            raw = out / 'B0-rad-normalized-v0.1.csv'  # raw input named like the target
            raw.write_bytes(data)
            with mock.patch.object(export_module, 'audit_bytes', wraps=export_module.audit_bytes) as audit:
                with self.assertRaisesRegex(ValueError, 'OUTPUT_IS_INPUT'):
                    run(raw, 'B0', out, expected=(len(data), digest))
                audit.assert_not_called()  # refused before reading the raw input
            self.assertEqual(hashlib.sha256(raw.read_bytes()).hexdigest().upper(), digest)
            other = Path(d) / 'out2'
            other.mkdir()
            try:
                (other / 'B0-rad-normalized-v0.1.csv').symlink_to(Path(d) / 'elsewhere.csv')
            except (OSError, NotImplementedError) as error:
                self.skipTest(f'SKIPPED: symlink not supported here ({error})')
            with self.assertRaisesRegex(ValueError, 'OUTPUT_EXISTS'):
                run(raw, 'B0', other, expected=(len(data), digest))
            self.assertFalse((Path(d) / 'elsewhere.csv').exists())
            third = Path(d) / 'out3'
            target = third / 'B0-rad-normalized-v0.1.csv'
            source = Path(d) / 'raw.bin'
            source.write_bytes(data)
            real_rows_for = export_module.rows_for

            def rows_then_file_appears(*args):
                third.mkdir(exist_ok=True)
                target.write_bytes(b'created during processing')
                return real_rows_for(*args)

            with mock.patch.object(export_module, 'rows_for', side_effect=rows_then_file_appears):
                with self.assertRaisesRegex(ValueError, 'OUTPUT_EXISTS'):
                    run(source, 'B0', third, expected=(len(data), digest))
            self.assertEqual(target.read_bytes(), b'created during processing')

    def test_output_guard_and_identity_gate(self):
        data = log([gps(1), rad(2)])
        digest = hashlib.sha256(data).hexdigest().upper()
        repo = Path(__file__).resolve().parents[1]
        with tempfile.TemporaryDirectory() as d:
            path = Path(d) / 'x.bin'; path.write_bytes(data)
            inside = repo / 'build' / 'export-guard-test'
            try:
                with self.assertRaisesRegex(ValueError, 'OUTPUT_INSIDE_REPOSITORY'):
                    run(path, 'B0', inside, expected=(len(data), digest))
            finally:  # never leave an export inside the repository, even if the guard regresses
                import shutil
                shutil.rmtree(repo / 'build' / 'export-guard-test', ignore_errors=True)
                if (repo / 'build').exists() and not any((repo / 'build').iterdir()):
                    (repo / 'build').rmdir()
            with self.assertRaisesRegex(ValueError, 'HASH'):
                run(path, 'B0', Path(d) / 'out', expected=(len(data), '0' * 64))
            result = run(path, 'B0', Path(d) / 'out', expected=(len(data), digest))
            self.assertEqual((result['rows'], result['csvCommitted'], result['schemaStatus']),
                             (1, False, 'ACTIVE'))
            with self.assertRaisesRegex(ValueError, 'OUTPUT_EXISTS'):
                run(path, 'B0', Path(d) / 'out', expected=(len(data), digest))


if __name__ == '__main__':
    unittest.main()
