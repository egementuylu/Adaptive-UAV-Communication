"""Synthetic tests for week05_rad_field_qa (no raw flight data)."""
import hashlib
import struct
import tempfile
import unittest
from pathlib import Path
from week05_rad_field_qa import audit, qa

HEAD = b'\xa3\x95'
PACK = dict(Q='Q', B='B', H='H', b='b', d='d', N='16s', Z='64s')


def fmt(tid, name, enc, cols):
    size = 3 + struct.calcsize('<' + ''.join(PACK[c] for c in enc))
    return HEAD + b'\x80' + struct.pack('<BB4s16s64s', tid, size, name, enc.encode(), cols.encode())


def rec(tid, enc, *values):
    return HEAD + bytes([tid]) + struct.pack('<' + ''.join(PACK[c] for c in enc), *values)


RAD_ENC = 'QBBBBBHH'


def rad(t, rssi=150, rem=150, txbuf=100, noise=50, remnoise=40, rxe=10, fixed=0):
    return rec(79, RAD_ENC, t, rssi, rem, txbuf, noise, remnoise, rxe, fixed)


def log(rows, with_fmtu=True):
    parts = [HEAD + b'\x80' + struct.pack('<BB4s16s64s', 128, 89, b'FMT', b'BBnNZ', b'Type,Length,Name,Format,Columns'),
             fmt(79, b'RAD', RAD_ENC, 'TimeUS,RSSI,RemRSSI,TxBuf,Noise,RemNoise,RxErrors,Fixed'),
             fmt(80, b'UNIT', 'QbZ', 'TimeUS,Id,Label'), fmt(81, b'MULT', 'Qbd', 'TimeUS,Id,Mult'),
             fmt(82, b'FMTU', 'QBNN', 'TimeUS,FmtType,UnitIds,MultIds'),
             rec(80, 'QbZ', 1, ord('s'), b's'), rec(80, 'QbZ', 1, ord('-'), b''),
             rec(81, 'Qbd', 1, ord('F'), 1e-6)]
    if with_fmtu:
        parts.append(rec(82, 'QBNN', 1, 79, b's-------', b'F-------'))
    return b''.join(parts + rows)


class RadFieldQaTests(unittest.TestCase):
    def test_fmtu_declares_raw_unitless_fields(self):
        r = qa(log([rad(10), rad(20)]))
        self.assertEqual(r['fmtu']['status'], 'DECLARED_IN_FILE')
        self.assertEqual(r['fmtu']['perColumn']['RSSI'], dict(unit='', multiplier='none'))
        self.assertEqual(r['fmtu']['perColumn']['TimeUS']['unit'], 's')
        self.assertEqual(r['rssiToDbm'], 'NOT_ESTABLISHED_FOR_THIS_MODEM_AND_FIRMWARE')
        self.assertEqual(r['rxErrorsToPacketLoss'], 'NOT_AUTHORIZED')
        self.assertFalse(r['fittingAuthorized'])

    def test_missing_fmtu_is_reported(self):
        self.assertEqual(qa(log([rad(10)], with_fmtu=False))['fmtu']['status'], 'NO_FMTU_FOR_RAD')

    def test_counter_reset_and_wrap_are_distinguished(self):
        r = qa(log([rad(1, rxe=1500), rad(2, rxe=1), rad(3, rxe=65530), rad(4, rxe=3)]))
        kinds = [e['classification'] for e in r['counters']['RxErrors']['discontinuities']]
        self.assertEqual(kinds, ['RESET_CANDIDATE', 'UINT16_WRAP_CANDIDATE'])
        self.assertEqual(r['counters']['RxErrors']['first'], 1500)

    def test_zero_remote_values_and_constant_fixed(self):
        r = qa(log([rad(1), rad(2, rem=0, remnoise=0), rad(3, rssi=0)]))
        self.assertEqual([row['TimeUSExact'] for row in r['zeroRemoteOrLocalRows']], ['2', '3'])
        self.assertTrue(r['counters']['Fixed']['allZero'])
        self.assertTrue(r['txBufWithinPercentRange'])

    def test_txbuf_outside_percent_range_is_flagged(self):
        self.assertFalse(qa(log([rad(1, txbuf=101)]))['txBufWithinPercentRange'])

    def test_identity_gate(self):
        data = log([rad(1)])
        with tempfile.TemporaryDirectory() as d:
            path = Path(d) / 'x.bin'; path.write_bytes(data)
            digest = hashlib.sha256(data).hexdigest().upper()
            with self.assertRaisesRegex(ValueError, 'HASH'):
                audit(path, 'B0', expected=(len(data), '0' * 64))
            self.assertEqual(audit(path, 'B0', expected=(len(data), digest))['rawVerification'], 'PASS')


if __name__ == '__main__':
    unittest.main()
