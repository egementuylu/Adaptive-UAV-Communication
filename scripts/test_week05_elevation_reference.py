"""Synthetic tests for week05_elevation_reference (no raw flight data)."""
import math
import struct
import unittest
from test_week05_ground_antenna_reference import GPS_COLS, GPS_ENC, HEAD, deg, rec
from week05_elevation_reference import antenna_height, compare, heights

BARO_ENC, BARO_COLS = 'QBfffcfIffB', 'TimeUS,I,Alt,AltAMSL,Press,Temp,CRt,SMS,Offset,GndTemp,Health'
PACK = dict(Q='Q', B='B', H='H', I='I', f='f', c='h', L='i', e='i', b='b', d='d', N='16s')


def fmt(tid, name, enc, cols):
    size = 3 + struct.calcsize('<' + ''.join(PACK[c] for c in enc))
    return HEAD + b'\x80' + struct.pack('<BB4s16s64s', tid, size, name, enc.encode(), cols.encode())


def gps(t, north, alt_cm):
    la, lo = deg(0.0, north)
    return rec(94, GPS_ENC, t, 0, 3, 1000, 2300, 20, 47, la, lo, alt_cm, 0.0, 0.0, 0.0, 0.0, 0)


def baro(t, alt, inst=0):
    return rec(23, BARO_ENC, t, inst, alt, 0.0, 0.0, 0, 0.0, 0, 0.0, 0.0, 1)


def pos(t, rel_home):
    la, lo = deg(0.0, 0.0)
    return rec(22, 'QLLfff', t, la, lo, 0.0, rel_home, 0.0)


def log(declare_pos=True):
    hla, hlo = deg(0.0, 0.0)
    parts = [HEAD + b'\x80' + struct.pack('<BB4s16s64s', 128, 89, b'FMT', b'BBnNZ', b'Type,Length,Name,Format,Columns'),
             fmt(94, b'GPS', GPS_ENC, GPS_COLS), fmt(9, b'ARM', 'QBIBB', 'TimeUS,ArmState,ArmChecks,Forced,Method'),
             fmt(20, b'STAT', 'QBfBBBBBB', 'TimeUS,isFlying,isFlyProb,Armed,Safety,Crash,Still,Stage,Hit'),
             fmt(21, b'ORGN', 'QBLLe', 'TimeUS,Type,Lat,Lng,Alt'),
             fmt(22, b'POS', 'QLLfff', 'TimeUS,Lat,Lng,Alt,RelHomeAlt,RelOriginAlt'),
             fmt(23, b'BARO', BARO_ENC, BARO_COLS),
             fmt(81, b'MULT', 'Qbd', 'TimeUS,Id,Mult'), fmt(82, b'FMTU', 'QBNN', 'TimeUS,FmtType,UnitIds,MultIds')]
    for mid, value in ((ord('G'), 1e-7), (ord('B'), 0.01), (ord('0'), 1.0), (ord('F'), 1e-6)):
        parts.append(HEAD + bytes([81]) + struct.pack('<Qbd', 0, mid, value))
    fmtu = lambda tid, mults: HEAD + bytes([82]) + struct.pack('<QB16s16s', 0, tid, b'-' * len(mults), mults)
    parts += [fmtu(94, b'F--C-0BGGB000--'), fmtu(21, b'F-GGB'), fmtu(23, b'F-0000000--')]
    if declare_pos:
        parts.append(fmtu(22, b'FGG000'))
    parts += [baro(1_000_000, 3.0), rec(9, 'QBIBB', 2_000_000, 1, 0, 0, 2),
              rec(21, 'QBLLe', 2_000_100, 1, hla, hlo, 10000), baro(2_500_000, 10.0), baro(2_600_000, 99.0, inst=1),
              rec(9, 'QBIBB', 3_000_000, 1, 0, 0, 2),
              rec(20, 'QBfBBBBBB', 3_500_000, 0, 0.0, 1, 0, 0, 0, 1, 0), pos(3_550_000, 0.5),
              gps(3_600_000, 0.0, 10000), baro(3_800_000, 12.0),  # between ARM and take-off: not the reference
              rec(20, 'QBfBBBBBB', 4_000_000, 1, 1.0, 1, 0, 0, 0, 3, 0),
              rec(21, 'QBLLe', 4_500_000, 1, hla, hlo, 20000),  # home moved after take-off: not used
              pos(4_900_000, 40.0), baro(4_950_000, 49.0), pos(4_990_000, 51.0), gps(5_000_000, 90.0, 15300),
              pos(5_010_000, 77.0), baro(5_020_000, 77.0)]
    return b''.join(parts)


class ElevationReferenceTests(unittest.TestCase):
    def test_heights_scaling_pairing_and_baro_reference(self):
        points = heights(log())
        self.assertEqual(len(points), 1)  # the fix before take-off is excluded
        p = points[0]
        self.assertAlmostEqual(p['posRelHome'], 51.0)          # latest POS at or before the fix
        self.assertAlmostEqual(p['gpsMinusHome'], 53.0)        # (15300 - 10000) cm -> m
        self.assertAlmostEqual(p['baroSinceArm'], 39.0)        # 49 - 10 (last instance-0 BARO before last ARM-on)
        self.assertAlmostEqual(p['en'][1], 90.0, delta=0.02)

    def test_undeclared_scaling_fails_closed(self):
        with self.assertRaisesRegex(ValueError, 'ALTITUDE_SCALING_UNDECLARED'):
            heights(log(declare_pos=False))

    def test_compare_hand_values(self):
        pts = [dict(timeS=1.0, en=(0.0, 90.0), posRelHome=51.0, gpsMinusHome=53.0, baroSinceArm=50.0),
               dict(timeS=2.0, en=(0.0, -5.0), posRelHome=10.0, gpsMinusHome=10.0, baroSinceArm=10.0)]
        out = compare(pts, 10.0, 1.0)
        self.assertEqual((out['pointsAfterTakeoff'], out['pointsUsed'], out['selected']), (2, 1, 'posRelHome'))
        sel = out['variants']['posRelHome']['elevationDeg']
        self.assertAlmostEqual(sel['median'], math.degrees(math.atan2(50.0, 100.0)))  # 26.565 deg
        g = out['variants']['gpsMinusHome']['vsSelected']
        self.assertAlmostEqual(g['maxAbsHeightDiffM'], 2.0)
        self.assertAlmostEqual(g['maxAbsElevationDiffDeg'],
                               math.degrees(math.atan2(52.0, 100.0) - math.atan2(50.0, 100.0)))
        self.assertAlmostEqual(out['variants']['baroSinceArm']['vsSelected']['lastHeightDiffM'], -1.0)
        self.assertAlmostEqual(out['antennaHeightPlus1mMaxElevationChangeDeg'],
                               math.degrees(math.atan2(50.0, 100.0) - math.atan2(49.0, 100.0)))

    def test_antenna_height_from_registry(self):
        self.assertEqual(antenna_height(), 1.0)


if __name__ == '__main__':
    unittest.main()
