"""Synthetic tests for week05_radio_status_context (no raw flight data)."""
import struct
import unittest
from week05_radio_status_context import context

HEAD = b'\xa3\x95'
PACK = dict(Q='Q', B='B', H='H', f='f', N='16s', Z='64s')


def fmt(tid, name, enc, cols):
    size = 3 + struct.calcsize('<' + ''.join(PACK[c] for c in enc))
    return HEAD + b'\x80' + struct.pack('<BB4s16s64s', tid, size, name, enc.encode(), cols.encode())


def rec(tid, enc, *v):
    return HEAD + bytes([tid]) + struct.pack('<' + ''.join(PACK[c] for c in enc), *v)


def log(body):
    return b''.join([HEAD + b'\x80' + struct.pack('<BB4s16s64s', 128, 89, b'FMT', b'BBnNZ',
                                                  b'Type,Length,Name,Format,Columns'),
                     fmt(10, b'MSG', 'QZ', 'TimeUS,Message'),
                     fmt(11, b'PARM', 'QNff', 'TimeUS,Name,Value,Default'),
                     fmt(12, b'RAD', 'QBBBBBHH', 'TimeUS,RSSI,RemRSSI,TxBuf,Noise,RemNoise,RxErrors,Fixed')] + body)


def msg(t, text):
    return rec(10, 'QZ', t, text)


def parm(t, name, value):
    return rec(11, 'QNff', t, name, value, 0.0)


def rad(t, txbuf, rem=150, noise=50, rxe=0):
    return rec(12, 'QBBBBBHH', t, 150, rem, txbuf, noise, 40, rxe, 0)


class RadioStatusContextTests(unittest.TestCase):
    def test_ports_firmware_and_txbuf(self):
        body = [msg(1, b'ArduPlane V4.6.3 (3fc7011a)'), msg(2, b'ChibiOS: 88b84600'), msg(3, b'Other text'),
                msg(4, b'ArduPlane V4.6.3 (3fc7011a)'),
                parm(5, b'SERIAL1_PROTOCOL', 2.0), parm(6, b'SERIAL2_PROTOCOL', 23.0),
                parm(7, b'SERIAL5_PROTOCOL', 1.0), parm(8, b'SERIAL5_PROTOCOL', 2.0), parm(9, b'SR1_POSITION', 10.0), parm(10, b'SERIAL2_PROTOCOL', 2.0),
                rad(1_000_000, 100), rad(1_500_000, 40), rad(2_500_000, 15)]
        out = context(log(body))
        self.assertEqual(out['firmwareMessages'], ['ArduPlane V4.6.3 (3fc7011a)', 'ChibiOS: 88b84600'])
        self.assertEqual(out['serialProtocols'], {'SERIAL1_PROTOCOL': [2], 'SERIAL2_PROTOCOL': [2, 23],
                                                  'SERIAL5_PROTOCOL': [1, 2]})
        self.assertEqual(out['mavlinkPorts'], ['SERIAL1_PROTOCOL', 'SERIAL2_PROTOCOL', 'SERIAL5_PROTOCOL'])  # any value counts
        self.assertEqual(out['txbuf'], dict(min=15, median=40, max=100, below50=2, below20=1, atLeast90=1))
        self.assertEqual(out['interArrivalS'], dict(median=0.75, min=0.5, max=1.0))
        self.assertEqual((out['radRecords'], out['radPostRecovery'], out['decoding']), (3, 0, 'NOT_PERFORMED'))

    def test_near_pairs_and_counter_interleaving(self):
        body = [rad(1_000_000, 95, noise=60, rxe=5), rad(1_050_000, 100, noise=70, rxe=5),
                rad(2_000_000, 95, rem=140, rxe=6), rad(2_099_999, 95, rem=141, rxe=3),
                rad(2_199_999, 95, rem=141, rxe=7)]  # exactly 100 ms: not a near-pair
        out = context(log(body))
        self.assertEqual(out['nearPairs'], dict(thresholdUS=100_000, count=2, countersEqual=1,
                                                remoteFieldsEqual=1, allFieldsEqual=0))
        self.assertEqual((out['consecutivePairs'], out['consecutiveRemoteFieldsEqual'], out['counterDecreases']),
                         (4, 2, 1))

    def test_no_rad_and_single_rad(self):
        self.assertNotIn('txbuf', context(log([parm(1, b'SERIAL0_PROTOCOL', 2.0)])))
        one = context(log([rad(5, 99)]))
        self.assertEqual((one['radRecords'], one['interArrivalS']), (1, None))


if __name__ == '__main__':
    unittest.main()
