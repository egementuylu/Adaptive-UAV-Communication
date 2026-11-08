"""Read-only elevation-angle reference comparison; never coordinates, never approval.

Purpose: choose and document the height reference for elevation angles from the
ground antenna to the aircraft, and show how much the alternatives differ.
The owner delegated the choice to Claude (2026-11-08 23:52, "referansı sen al").
Selected reference (AI choice, reviewable): `posRelHome`.

Theory: el = atan2(h_aircraft - h_antenna, r), with r the horizontal range from
the antenna to the aircraft (week05_ground_antenna_reference: antenna = ArduPilot
home + owner-estimated south offset) and heights measured from the home ground
level. Height variants for the aircraft, all relative to home/arming:
  posRelHome    POS.RelHomeAlt: ArduPilot EKF height above home (selected)
  gpsMinusHome  GPS.Alt - ORGN(Type 1).Alt: raw GNSS height minus home altitude
  baroSinceArm  BARO(I=0).Alt - BARO(I=0).Alt at the last ARM-on before flight
Antenna height above the home ground level: P-050 (ASSUMED owner estimate),
  read from PARAMETER_REGISTRY.csv. Flat ground between antenna and home ASSUMED.
Pairing: for each GPS fix after take-off, the latest POS/BARO record at or
  before it (no interpolation). Points closer than MIN_RANGE_M are excluded.
Scaling: the file's own FMTU/MULT multipliers (GPS/ORGN Alt in cm -> m).
Outputs: JSON; metres and degrees only.
Validation: synthetic tests in test_week05_elevation_reference.py.
"""
import argparse
import bisect
import csv
import json
import math
import statistics
from pathlib import Path

from week05_ground_antenna_reference import (GPS_FIX_MIN, MIN_RANGE_M, azimuth_range, candidates, local_en,
                                             stated_south_offset)
from week05_normalized_export import multipliers
from week05_recovery_corroboration import KEEP, audit_bytes, decode, walk

SELECTED = 'posRelHome'
VARIANTS = ('posRelHome', 'gpsMinusHome', 'baroSinceArm')


def antenna_height():
    """P-050 (ASSUMED owner estimate, e.g. '~1' m) from PARAMETER_REGISTRY.csv."""
    root = Path(__file__).resolve().parents[1]
    with (root / 'PARAMETER_REGISTRY.csv').open(newline='', encoding='utf-8') as stream:
        row = next(r for r in csv.DictReader(stream) if r['parameter_id'] == 'P-050')
    if row['unit'] != 'm':
        raise ValueError('HEIGHT_UNIT_NOT_METRES')
    return float(row['value'].lstrip('~'))


def _stats(values):
    if not values:
        return None
    ordered = sorted(values)
    return dict(n=len(ordered), min=ordered[0], median=statistics.median(ordered),
                p95=ordered[min(len(ordered) - 1, math.ceil(0.95 * len(ordered)) - 1)], max=ordered[-1])


def heights(data):
    """Aircraft height variants (m above home ground) at each GPS fix after take-off."""
    walked = walk(data, keep=KEEP | {'ORGN', 'POS', 'BARO', 'FMTU', 'MULT'})
    scale = multipliers(data, walked)
    get = lambda name: [decode(data, walked['schemas'], r) for r in walked['kept'] if r[3] == name]
    times, found, _ = candidates(data)
    arm_us, fly_us = round(times['armS'] * 1e6), round(times['takeoffS'] * 1e6)
    home = [f for f in get('ORGN') if f['Type'] == 1 and f['TimeUS'] <= fly_us][-1]
    gps = [f for f in get('GPS') if f['Status'] >= GPS_FIX_MIN and f['TimeUS'] >= fly_us]
    pos = get('POS')
    baro = [f for f in get('BARO') if f.get('I', 0) == 0]
    m_gps, m_orgn = scale.get(('GPS', 'Alt')), scale.get(('ORGN', 'Alt'))
    m_pos, m_baro = scale.get(('POS', 'RelHomeAlt')), scale.get(('BARO', 'Alt'))
    if None in (m_gps, m_orgn, m_pos, m_baro):
        raise ValueError('ALTITUDE_SCALING_UNDECLARED')
    latest = lambda rows, t: rows[bisect.bisect_right([f['TimeUS'] for f in rows], t) - 1] \
        if rows and rows[0]['TimeUS'] <= t else None
    baro_arm = latest(baro, arm_us)
    lat0, lon0 = home['Lat'] / 1e7, home['Lng'] / 1e7
    points = []
    for g in gps:
        p, b = latest(pos, g['TimeUS']), latest(baro, g['TimeUS'])
        if p is None or b is None or baro_arm is None:
            continue
        points.append(dict(timeS=g['TimeUS'] / 1e6, en=local_en(lat0, lon0, g['Lat'] / 1e7, g['Lng'] / 1e7),
                           posRelHome=p['RelHomeAlt'] * m_pos,
                           gpsMinusHome=g['Alt'] * m_gps - home['Alt'] * m_orgn,
                           baroSinceArm=(b['Alt'] - baro_arm['Alt']) * m_baro))
    return points


def compare(points, south_m, h_ant):
    """Elevation statistics per variant and differences to the selected one."""
    antenna = (0.0, -south_m)
    rows = []
    for p in points:
        r = azimuth_range(p['en'][0] - antenna[0], p['en'][1] - antenna[1])[1]
        if r >= MIN_RANGE_M:
            rows.append((r, p))
    el = lambda h, r: math.degrees(math.atan2(h - h_ant, r))
    out = dict(selected=SELECTED, antennaHeightM=h_ant, pointsAfterTakeoff=len(points), pointsUsed=len(rows),
               minRangeM=MIN_RANGE_M, variants={})
    for v in VARIANTS:
        out['variants'][v] = dict(elevationDeg=_stats([el(p[v], r) for r, p in rows]),
                                  heightM=_stats([p[v] for _, p in rows]))
        if v != SELECTED:
            dh = [p[v] - p[SELECTED] for _, p in rows]
            de = [el(p[v], r) - el(p[SELECTED], r) for r, p in rows]
            out['variants'][v]['vsSelected'] = dict(
                heightDiffM=_stats(dh), maxAbsHeightDiffM=max(map(abs, dh)) if dh else None,
                maxAbsElevationDiffDeg=max(map(abs, de)) if de else None,
                lastHeightDiffM=dh[-1] if dh else None)
    sens = [abs(math.degrees(math.atan2(p[SELECTED] - (h_ant + 1.0), r)) - el(p[SELECTED], r)) for r, p in rows]
    out['antennaHeightPlus1mMaxElevationChangeDeg'] = max(sens) if sens else None
    return out


def run(path, label):
    data, meta = audit_bytes(path, label)
    out = compare(heights(data), stated_south_offset(label), antenna_height())
    out.update(label=label, sha256=meta['sha256'], coordinatesExported=False,
               selectedBy='Claude (AI), owner-delegated 2026-11-08 23:52; reviewable',
               antennaHeightProvenance='ASSUMED (P-050 owner estimate)', antennaGeometry='PENDING',
               provenance='MEASURED records; DERIVED geometry; AI-authored diagnostic',
               approvedMeasurements=0, fittingAuthorized=False)
    return out


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--raw', type=Path, required=True)
    parser.add_argument('--identity', choices=['B0', 'B1'], required=True)
    args = parser.parse_args()
    print(json.dumps(run(args.raw, args.identity), indent=2))
