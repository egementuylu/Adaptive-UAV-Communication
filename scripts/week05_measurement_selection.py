"""Apply the Week 5 measurement policy to RAD rows: selection + time-block partition.

Purpose: turn the owner's 2026-11-09 decisions (config/week05_measurement_policy.json)
into a reproducible, reviewable row list for B0/B1: which RAD rows would be
CALIBRATION or HOLDOUT candidates, which are GUARD, and which are EXCLUDED and
why. This is NOT fitting and NOT approval: `fittingAuthorized` stays false and
every row keeps its export flags (taint included).

Rules (all from the policy file; values there are owner decisions or ASSUMED):
* flying window: first STAT isFlying 0->1 to the next 1->0, else end of file;
* GPS support required (horizontal range needs the paired GPS fix);
* range = horizontal distance from the antenna (home + south offset, see
  week05_ground_antenna_reference) to the paired GPS fix; rows below minRangeM
  are excluded;
* excludeFlags; uncorroborated post-recovery RAD or GPS excluded; corroborated
  post-recovery included but counted separately (sensitivity);
* the last excludeFinalSecondsIfRightCensored seconds before the last STAT
  record are excluded when the row carries RIGHT_CENSORED_RECORDING_END;
* partition: block k = floor((t - takeoff) / blockS), role = cycle[k mod len];
  rows closer than guardS to an internal block boundary are GUARD (in neither set).
Inputs: raw .BIN (identity-gated), label. Outputs: JSON summary and a row CSV
(rad_index, time, role, block, range, reasons) without coordinates.
Validation: synthetic tests in test_week05_measurement_selection.py.
"""
import argparse
import csv
import hashlib
import io
import json
import math
from pathlib import Path

from week05_ground_antenna_reference import candidates, local_en, stated_south_offset
from week05_normalized_export import rows_for
from week05_recovery_corroboration import audit_bytes, decode, walk

ROOT = Path(__file__).resolve().parents[1]
ROW_COLUMNS = ['rad_index', 'timeus_exact', 'role', 'block', 'range_m', 'post_recovery', 'reasons']


def load_policy(path=ROOT / 'config/week05_measurement_policy.json'):
    policy = json.loads(Path(path).read_text(encoding='utf-8'))
    if policy.get('fittingAuthorized') is not False or policy['partition'].get('rowRandomSplit') is not False:
        raise ValueError('POLICY_MUST_NOT_AUTHORIZE_FITTING_OR_RANDOM_SPLIT')
    return policy


def flight_window(data):
    walked = walk(data)
    stat = [decode(data, walked['schemas'], r) for r in walked['kept'] if r[3] == 'STAT']
    times, found, _ = candidates(data)
    takeoff = times['takeoffS']
    landing = next((b['TimeUS'] / 1e6 for a, b in zip(stat, stat[1:])
                    if a['isFlying'] == 1 and b['isFlying'] == 0 and b['TimeUS'] / 1e6 > takeoff), None)
    return takeoff, landing, stat[-1]['TimeUS'] / 1e6, found['home']


def classify(rows, takeoff, landing, end, home, south_m, policy):
    sel, rec, part = policy['selection'], policy['recovery'], policy['partition']
    out = []
    for row in rows:
        t, flags = row['timestamp_s'], set(filter(None, row['flags'].split(';')))
        reasons, rng = [], None
        if t < takeoff or (landing is not None and t > landing):
            reasons.append('NOT_FLYING')
        if row['lat_deg'] == '' or 'OUTSIDE_GPS_SUPPORT' in flags:
            reasons.append('NO_GPS_SUPPORT')
        else:
            e, n = local_en(home['lat'], home['lon'], row['lat_deg'], row['lon_deg'])
            rng = math.hypot(e, n + south_m)
            if rng < sel['minRangeM']:
                reasons.append('CLOSE_RANGE')
        reasons += [f'FLAG_{f}' for f in sel['excludeFlags'] if f in flags]
        post = 'POST_RECOVERY_UNVERIFIED' in flags
        if post and not (rec['includeCorroboratedPostRecovery'] and 'CORROBORATED_POST_RECOVERY' in flags):
            reasons.append('POST_RECOVERY_NOT_INCLUDED')
        if 'GPS_POST_RECOVERY_UNVERIFIED' in flags and not (
                rec['includeCorroboratedPostRecovery'] and 'GPS_CORROBORATED_POST_RECOVERY' in flags):
            reasons.append('GPS_POST_RECOVERY_NOT_INCLUDED')
        if 'RIGHT_CENSORED_RECORDING_END' in flags and t > end - sel['excludeFinalSecondsIfRightCensored']:
            reasons.append('RIGHT_CENSORED_FINAL_SECONDS')
        block = role = None
        if reasons:
            role = 'EXCLUDED'
        else:
            dt = t - takeoff
            block = int(dt // part['blockS'])
            into = dt - block * part['blockS']
            near_internal = (block >= 1 and into < part['guardS']) or (part['blockS'] - into < part['guardS'])
            role = 'GUARD' if near_internal else part['cycle'][block % len(part['cycle'])]
        out.append(dict(rad_index=row['rad_index'], timeus_exact=row['timeus_exact'], role=role, block=block,
                        range_m=None if rng is None else round(rng, 1), post_recovery=post,
                        reasons=';'.join(reasons)))
    return out


def summarize(decided):
    count = lambda pred: sum(1 for d in decided if pred(d))
    roles = sorted({d['role'] for d in decided})
    reasons = {}
    for d in decided:
        for r in filter(None, d['reasons'].split(';')):
            reasons[r] = reasons.get(r, 0) + 1
    blocks = {}
    for d in decided:
        if d['block'] is not None:
            b = blocks.setdefault(d['block'], dict(role=None, rows=0, guard=0))
            if d['role'] == 'GUARD':
                b['guard'] += 1
            else:
                b['role'], b['rows'] = d['role'], b['rows'] + 1
    return dict(rows=len(decided), roles={r: count(lambda d, r=r: d['role'] == r) for r in roles},
                rolesWithoutPostRecovery={r: count(lambda d, r=r: d['role'] == r and not d['post_recovery'])
                                          for r in roles},
                exclusionReasons=dict(sorted(reasons.items())),
                blocks={str(k): v for k, v in sorted(blocks.items())})


def to_csv(decided):
    buffer = io.StringIO()
    writer = csv.DictWriter(buffer, fieldnames=ROW_COLUMNS, lineterminator='\n')
    writer.writeheader()
    for d in decided:
        writer.writerow({k: ('' if d[k] is None else d[k]) for k in ROW_COLUMNS})
    return buffer.getvalue().encode('utf-8')


def run(path, label, out_csv=None):
    policy = load_policy()
    data, meta = audit_bytes(path, label)
    rows, _ = rows_for(data, label, meta['sha256'])
    takeoff, landing, end, home = flight_window(data)
    decided = classify(rows, takeoff, landing, end, home, stated_south_offset(label), policy)
    payload = to_csv(decided)
    if out_csv is not None:
        Path(out_csv).write_bytes(payload)
    return dict(summarize(decided), label=label, sha256=meta['sha256'], policyId=policy['policyId'],
                takeoffS=takeoff, landingS=landing, lastStatS=end, rowCsvSha256=hashlib.sha256(payload).hexdigest(),
                rowCsvContainsCoordinates=False, fittingAuthorized=False, eligibility='NOT_APPROVED',
                provenance='MEASURED records; DERIVED selection; policy OWNER_DECISION + ASSUMED values')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--raw', type=Path, required=True)
    parser.add_argument('--identity', choices=['B0', 'B1'], required=True)
    parser.add_argument('--rows-csv', type=Path, help='optional output path for the row CSV (no coordinates)')
    args = parser.parse_args()
    print(json.dumps(run(args.raw, args.identity, args.rows_csv), indent=2))
