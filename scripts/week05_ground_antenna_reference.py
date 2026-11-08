"""Read-only ground-antenna reference sensitivity; never coordinates, never approval.

Purpose: the owner states the ground antennas stood a known distance SOUTH of the
take-off point (B0 1 m, B1 10 m; P-053/P-054) but no latitude/longitude was
recorded. "Take-off point" can be read from the log in several ways. This tool
measures how far apart those readings are and how much the choice moves the
horizontal azimuth/range from the antenna to the aircraft. It outputs only
relative metres/degrees: no coordinates leave the machine.

Candidates (all MEASURED records). Owner decision 2026-11-08: option A, `home`.
The offsets are owner estimates from memory (ASSUMED), not records.
  home      last ORGN Type 1 (AHRS home) at or before the first isFlying 0->1
  gpsArm    first GPS fix (Status >= 3) at or after the last ARM-on before flight
  posArm    first POS (EKF) record at or after that ARM-on
  gpsFly    last GPS fix at or before the first isFlying 0->1
Theory: local tangent plane at the home latitude using WGS84 radii of curvature,
  north = dphi * M, east = dlambda * N * cos(phi); azimuth from north, clockwise.
  Relative error is second order in the offsets (mm over hundreds of metres).
Antenna = candidate + (0, -southOffsetM) in that plane ("south" taken as true
  south: ASSUMED, the owner did not say true or magnetic).
Inputs: raw .BIN (identity-gated), label; the south offset is read from
  PARAMETER_REGISTRY.csv (P-053 B0, P-054 B1).
Outputs: JSON; metres and degrees; times in seconds.
Assumptions (ASSUMED, reporting only): MIN_RANGE_M excludes points too close to
  the antenna for a stable azimuth. Horizontal geometry only; altitude datum
  and antenna height are separate open items.
Validation: synthetic tests in test_week05_ground_antenna_reference.py.
"""
import argparse
import csv
import json
import math
from pathlib import Path

from week05_recovery_corroboration import KEEP, audit_bytes, decode, walk

WGS84_A = 6378137.0                      # LITERATURE (WGS84 definition)
WGS84_F = 1 / 298.257223563
WGS84_E2 = WGS84_F * (2 - WGS84_F)
GPS_FIX_MIN = 3
MIN_RANGE_M = 20.0                       # ASSUMED reporting threshold only
CHOSEN_REFERENCE = 'home'                # owner decision 2026-11-08 (option A)


def local_en(lat0_deg, lon0_deg, lat_deg, lon_deg):
    """East/north metres of (lat, lon) relative to (lat0, lon0)."""
    phi = math.radians(lat0_deg)
    w = math.sqrt(1 - WGS84_E2 * math.sin(phi) ** 2)
    m = WGS84_A * (1 - WGS84_E2) / w ** 3
    n = WGS84_A / w
    return (math.radians(lon_deg - lon0_deg) * n * math.cos(phi), math.radians(lat_deg - lat0_deg) * m)


def azimuth_range(east, north):
    return math.degrees(math.atan2(east, north)) % 360.0, math.hypot(east, north)


def angle_diff(a, b):
    return abs((a - b + 180.0) % 360.0 - 180.0)


def candidates(data):
    walked = walk(data, keep=KEEP | {'ORGN', 'POS'})
    get = lambda name: [(r, decode(data, walked['schemas'], r)) for r in walked['kept'] if r[3] == name]
    cls = lambda r: walked['chains'][r[4]]['classification']
    stat = [f for _, f in get('STAT')]
    fly = next((b['TimeUS'] for a, b in zip(stat, stat[1:]) if a['isFlying'] == 0 and b['isFlying'] == 1), None)
    if fly is None:
        raise ValueError('NO_TAKEOFF_TRANSITION')
    arm_on = [f['TimeUS'] for _, f in get('ARM') if f['ArmState'] == 1 and f['TimeUS'] <= fly]
    if not arm_on:
        raise ValueError('NO_ARM_BEFORE_TAKEOFF')
    arm = arm_on[-1]
    gps = [(r, f) for r, f in get('GPS') if f['Status'] >= GPS_FIX_MIN]
    home = [(r, f) for r, f in get('ORGN') if f['Type'] == 1 and f['TimeUS'] <= fly]
    pos = get('POS')
    pick_after = lambda rows, t: next(((r, f) for r, f in rows if f['TimeUS'] >= t), None)
    pick_before = lambda rows, t: next(((r, f) for r, f in reversed(rows) if f['TimeUS'] <= t), None)
    chosen = dict(home=home[-1] if home else None, gpsArm=pick_after(gps, arm), posArm=pick_after(pos, arm),
                  gpsFly=pick_before(gps, fly))
    found = {k: dict(timeS=f['TimeUS'] / 1e6, lat=f['Lat'] / 1e7, lon=f['Lng'] / 1e7, classification=cls(r))
             for k, v in chosen.items() if v for r, f in [v]}
    track = [(f['TimeUS'] / 1e6, f['Lat'] / 1e7, f['Lng'] / 1e7) for _, f in gps if f['TimeUS'] >= fly]
    return dict(armS=arm / 1e6, takeoffS=fly / 1e6), found, track


def disc_azimuth_deviation_deg(delta_m, r_m):
    """Largest azimuth change (deg) when the antenna may lie anywhere in a disc of radius
    delta_m around its estimated position and the target is r_m from the disc centre.

    Geometry: the angle at the target between centre and antenna is largest when the
    antenna sits where the line from the target is tangent to the disc, so
    sin(theta) = delta / r. If delta >= r the target can be inside or on the disc and
    every azimuth is possible: returns 'UNBOUNDED'.
    """
    if delta_m < 0 or r_m < 0:
        raise ValueError('NEGATIVE_DISTANCE')
    if delta_m >= r_m:
        return 'UNBOUNDED'
    return math.degrees(math.asin(delta_m / r_m))


def load_geometry_sensitivity(path=None):
    root = Path(__file__).resolve().parents[1]
    config = json.loads(Path(path or root / 'config/week05_geometry_sensitivity.json').read_text(encoding='utf-8'))
    if config['positionUncertaintyRadiusM'] != 'UNKNOWN' and not isinstance(config['positionUncertaintyRadiusM'],
                                                                           (int, float)):
        raise ValueError('BAD_UNCERTAINTY_RADIUS')
    return config


def sensitivity(found, track, south_m, radii=None):
    if 'home' not in found:
        raise ValueError('NO_HOME_REFERENCE')
    lat0, lon0 = found['home']['lat'], found['home']['lon']
    plane = {k: local_en(lat0, lon0, v['lat'], v['lon']) for k, v in found.items()}
    offsets = {k: dict(eastM=e, northM=n, horizontalM=math.hypot(e, n)) for k, (e, n) in plane.items()}
    antennas = {k: (e, n - south_m) for k, (e, n) in plane.items()}
    antennas['homeNoOffset'] = plane['home']
    points = [local_en(lat0, lon0, la, lo) for _, la, lo in track]
    keep, worst = 0, {k: dict(maxAzimuthDiffDeg=0.0, maxRangeDiffM=0.0) for k in antennas if k != 'home'}
    for pe, pn in points:
        base_az, base_r = azimuth_range(pe - antennas['home'][0], pn - antennas['home'][1])
        if base_r < MIN_RANGE_M:
            continue
        keep += 1
        for k, (ae, an) in antennas.items():
            if k == 'home':
                continue
            az, r = azimuth_range(pe - ae, pn - an)
            worst[k]['maxAzimuthDiffDeg'] = max(worst[k]['maxAzimuthDiffDeg'], angle_diff(az, base_az))
            worst[k]['maxRangeDiffM'] = max(worst[k]['maxRangeDiffM'], abs(r - base_r))
    ranges = sorted(azimuth_range(pe - antennas['home'][0], pn - antennas['home'][1])[1] for pe, pn in points)
    summary = dict(min=ranges[0], median=ranges[len(ranges) // 2], max=ranges[-1]) if ranges else None
    geometry = load_geometry_sensitivity() if radii is None else dict(
        positionUncertaintyRadiusM='UNKNOWN', illustrativeRadiiM=list(radii))
    illustrative = ({str(d): {k: disc_azimuth_deviation_deg(d, r) for k, r in summary.items()}
                     for d in geometry['illustrativeRadiiM']} if summary else None)
    return dict(candidateOffsetsFromHomeM=offsets,
                positionUncertaintyRadiusM=geometry['positionUncertaintyRadiusM'],
                azimuthDeviationForIllustrativeRadiiDeg=illustrative,
                azimuthDeviationModel='disc: asin(delta/r) for delta < r, UNBOUNDED for delta >= r; '
                                      'radii are ASSUMED illustrations, not a physical bound',
                spreadBetweenCandidatesM=max(math.hypot(a[0] - b[0], a[1] - b[1])
                                             for a in plane.values() for b in plane.values()),
                statedSouthOffsetM=south_m,
                pointsAfterTakeoff=len(points), pointsUsed=keep, minRangeM=MIN_RANGE_M,
                rangeFromHomeAntennaM=summary,
                versusHomeAntenna=worst)


OFFSET_PARAMETERS = {'B0': 'P-053', 'B1': 'P-054'}


def stated_south_offset(label):
    """Owner-stated offset (USER_RECORDED) from PARAMETER_REGISTRY.csv, not hard-coded."""
    root = Path(__file__).resolve().parents[1]
    with (root / 'PARAMETER_REGISTRY.csv').open(newline='', encoding='utf-8') as stream:
        row = next(r for r in csv.DictReader(stream) if r['parameter_id'] == OFFSET_PARAMETERS[label])
    if row['unit'] != 'm':
        raise ValueError('OFFSET_UNIT_NOT_METRES')
    return float(row['value'])


def run(path, label, south_m=None):
    if south_m is None:
        south_m = stated_south_offset(label)
    data, meta = audit_bytes(path, label)
    times, found, track = candidates(data)
    out = sensitivity(found, track, south_m)
    out.update(times, candidateTimesS={k: v['timeS'] for k, v in found.items()},
               candidateClassification={k: v['classification'] for k, v in found.items()},
               provenance='MEASURED records; DERIVED relative geometry; AI-authored diagnostic',
               coordinatesExported=False, chosenReference=CHOSEN_REFERENCE,
               chosenReferenceDecision='OWNER_2026-11-08_OPTION_A', offsetProvenance='ASSUMED (owner estimate)',
               antennaGeometry='PENDING',
               approvedMeasurements=0, fittingAuthorized=False, label=label, sha256=meta['sha256'],
               offsetSource=OFFSET_PARAMETERS[label])
    return out


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--raw', type=Path, required=True)
    parser.add_argument('--identity', choices=['B0', 'B1'], required=True)
    args = parser.parse_args()
    print(json.dumps(run(args.raw, args.identity), indent=2))
