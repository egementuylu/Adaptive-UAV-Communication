"""Synthetic tests for week05_ground_antenna_reference (no raw flight data)."""
import math
import struct
import unittest
from week05_ground_antenna_reference import (angle_diff, azimuth_range, candidates, disc_azimuth_deviation_deg,
                                             load_geometry_sensitivity, local_en, sensitivity,
                                             stated_south_offset)

HEAD = b'\xa3\x95'
PACK = dict(Q='Q', B='B', H='H', I='I', f='f', c='h', L='i', e='i')
GPS_ENC, GPS_COLS = 'QBBIHBcLLeffffB', 'TimeUS,I,Status,GMS,GWk,NSats,HDop,Lat,Lng,Alt,Spd,GCrs,VZ,Yaw,U'
LAT0, LON0 = 41.0, 29.0


def fmt(tid, name, enc, cols):
    size = 3 + struct.calcsize('<' + ''.join(PACK[c] for c in enc))
    return HEAD + b'\x80' + struct.pack('<BB4s16s64s', tid, size, name, enc.encode(), cols.encode())


def rec(tid, enc, *v):
    return HEAD + bytes([tid]) + struct.pack('<' + ''.join(PACK[c] for c in enc), *v)


def deg(east_m, north_m):
    """Synthetic offset -> integer 1e-7 deg using the same plane (inverse of local_en)."""
    e1, n1 = local_en(LAT0, LON0, LAT0 + 1e-3, LON0 + 1e-3)
    return round((LAT0 + 1e-3 * north_m / n1) * 1e7), round((LON0 + 1e-3 * east_m / e1) * 1e7)


def gps(t, east, north, status=3):
    la, lo = deg(east, north)
    return rec(94, GPS_ENC, t, 0, status, 1000, 2300, 20, 47, la, lo, 0, 0.0, 0.0, 0.0, 0.0, 0)


def log(arm_east=0.0, fly_east=3.0, home_east=0.5, pos_east=0.2, no_fly=False):
    body = [HEAD + b'\x80' + struct.pack('<BB4s16s64s', 128, 89, b'FMT', b'BBnNZ', b'Type,Length,Name,Format,Columns'),
            fmt(94, b'GPS', GPS_ENC, GPS_COLS), fmt(9, b'ARM', 'QBIBB', 'TimeUS,ArmState,ArmChecks,Forced,Method'),
            fmt(20, b'STAT', 'QBfBBBBBB', 'TimeUS,isFlying,isFlyProb,Armed,Safety,Crash,Still,Stage,Hit'),
            fmt(21, b'ORGN', 'QBLLe', 'TimeUS,Type,Lat,Lng,Alt'), fmt(22, b'POS', 'QLLfff', 'TimeUS,Lat,Lng,Alt,RelHomeAlt,RelOriginAlt')]
    hla, hlo = deg(home_east, 0); pla, plo = deg(pos_east, 0)
    body += [gps(1_000_000, -50, 0), rec(9, 'QBIBB', 2_000_000, 1, 0, 0, 2), rec(9, 'QBIBB', 3_000_000, 0, 0, 0, 2),
             rec(21, 'QBLLe', 9_000_000, 1, hla, hlo, 0), rec(21, 'QBLLe', 9_500_000, 0, *deg(40.0, 40.0), 0),
             rec(9, 'QBIBB', 10_000_000, 1, 0, 0, 2),
             rec(22, 'QLLfff', 10_100_000, pla, plo, 0.0, 0.0, 0.0), gps(10_200_000, arm_east, 0),
             rec(20, 'QBfBBBBBB', 11_000_000, 0, 0.0, 1, 0, 0, 0, 1, 0), gps(11_900_000, fly_east, 0)]
    body.append(rec(20, 'QBfBBBBBB', 12_000_000, 0 if no_fly else 1, 1.0, 1, 0, 0, 0, 3, 0))
    body += [gps(13_000_000 + k * 1_000_000, 0.0, 100.0 + 50 * k) for k in range(4)]
    body.append(gps(20_000_000, 0.0, 5.0))  # close to the antenna: excluded from azimuth statistics
    body.append(rec(9, 'QBIBB', 21_000_000, 1, 0, 0, 2))  # re-arm after take-off: not the reference
    return b''.join(body)


class GroundAntennaReferenceTests(unittest.TestCase):
    def test_local_plane_against_wgs84_hand_values(self):
        # 1e-5 deg latitude at 41 deg: M = a(1-e2)/w^3, about 1.1105 m (hand calculation in docstring)
        e, n = local_en(41.0, 29.0, 41.00001, 29.0)
        self.assertAlmostEqual(e, 0.0)
        self.assertAlmostEqual(n, 1.1105, places=3)
        e, n = local_en(0.0, 0.0, 0.0, 1e-5)
        self.assertAlmostEqual(e, 1.1132, places=3)  # equator: N = a
        e, n = local_en(41.0, 29.0, 41.0, 29.00001)
        self.assertAlmostEqual(e, 0.8414, places=3)  # N cos(41 deg) * 1e-5 deg
        self.assertEqual([round(x, 6) for x in azimuth_range(0, 10)], [0.0, 10.0])
        self.assertEqual([round(x, 6) for x in azimuth_range(-10, 0)], [270.0, 10.0])
        self.assertAlmostEqual(angle_diff(359.0, 1.0), 2.0)

    def test_candidate_rules(self):
        times, found, track = candidates(log())
        self.assertEqual((times['armS'], times['takeoffS']), (10.0, 12.0))  # last ARM-on before flying
        self.assertEqual({k: v['timeS'] for k, v in found.items()},
                         dict(home=9.0, gpsArm=10.2, posArm=10.1, gpsFly=11.9))
        self.assertEqual(len(track), 5)  # only fixes at/after take-off
        with self.assertRaisesRegex(ValueError, 'NO_TAKEOFF_TRANSITION'):
            candidates(log(no_fly=True))

    def test_offsets_and_sensitivity(self):
        times, found, track = candidates(log())
        out = sensitivity(found, track, 10.0)
        offs = out['candidateOffsetsFromHomeM']  # 1e-7 deg storage quantises to about 1 cm
        self.assertAlmostEqual(offs['gpsFly']['eastM'], 2.5, delta=0.02)
        self.assertAlmostEqual(offs['gpsArm']['eastM'], -0.5, delta=0.02)
        self.assertAlmostEqual(out['spreadBetweenCandidatesM'], 3.0, delta=0.02)
        self.assertEqual((out['pointsAfterTakeoff'], out['pointsUsed']), (5, 4))
        # aircraft almost due north (home 0.5 m east of track): removing the 10 m offset changes range by
        # about 10 m and azimuth by atan(0.5/100) - atan(0.5/110) at the nearest used point
        self.assertAlmostEqual(out['versusHomeAntenna']['homeNoOffset']['maxRangeDiffM'], 10.0, delta=0.02)
        self.assertAlmostEqual(out['versusHomeAntenna']['homeNoOffset']['maxAzimuthDiffDeg'],
                               math.degrees(math.atan2(0.5, 100.0) - math.atan2(0.5, 110.0)), delta=0.005)
        # 2.5 m east shift seen from 110 m: atan(2.5/110) = 1.30 deg
        self.assertAlmostEqual(out['versusHomeAntenna']['gpsFly']['maxAzimuthDiffDeg'],
                               math.degrees(math.atan2(2.5, 110.0)), delta=0.02)

    def test_disc_azimuth_deviation_hand_values(self):
        self.assertAlmostEqual(disc_azimuth_deviation_deg(10.0, 20.0), 30.0)        # asin(1/2); atan gave 26.565
        self.assertAlmostEqual(disc_azimuth_deviation_deg(1.0, 178.0), math.degrees(math.asin(1 / 178)))
        self.assertEqual(disc_azimuth_deviation_deg(0.0, 50.0), 0.0)
        self.assertEqual(disc_azimuth_deviation_deg(10.0, 10.0), 'UNBOUNDED')       # delta == r
        self.assertEqual(disc_azimuth_deviation_deg(10.0, 5.0), 'UNBOUNDED')        # target inside the disc
        with self.assertRaisesRegex(ValueError, 'NEGATIVE_DISTANCE'):
            disc_azimuth_deviation_deg(-1.0, 5.0)

    def test_uncertainty_radius_is_separate_from_offset(self):
        times, found, track = candidates(log())
        out = sensitivity(found, track, 10.0, radii=(2.0, 20.0))
        rng = out['rangeFromHomeAntennaM']
        self.assertEqual(out['positionUncertaintyRadiusM'], 'UNKNOWN')
        self.assertEqual(set(out['azimuthDeviationForIllustrativeRadiiDeg']), {'2.0', '20.0'})  # not the 10 m offset
        self.assertAlmostEqual(out['azimuthDeviationForIllustrativeRadiiDeg']['2.0']['max'],
                               math.degrees(math.asin(2.0 / rng['max'])))
        self.assertEqual(out['azimuthDeviationForIllustrativeRadiiDeg']['20.0']['min'], 'UNBOUNDED')  # r about 15 m
        self.assertAlmostEqual(rng['max'], 260.0, delta=0.05)
        self.assertNotIn('azimuthBoundIfOffsetUnknownDeg', out)

    def test_geometry_config_declares_radius_unknown(self):
        config = load_geometry_sensitivity()
        self.assertEqual(config['positionUncertaintyRadiusM'], 'UNKNOWN')
        self.assertIn('ASSUMED', config['illustrativeRadiiProvenance'])
        times, found, track = candidates(log())
        self.assertEqual(set(sensitivity(found, track, 10.0)['azimuthDeviationForIllustrativeRadiiDeg']),
                         {str(r) for r in config['illustrativeRadiiM']})

    def test_offsets_come_from_registry(self):
        self.assertEqual((stated_south_offset('B0'), stated_south_offset('B1')), (1.0, 10.0))


if __name__ == '__main__':
    unittest.main()
