"""Apply the Week 5 measurement policy to RAD rows: selection + time-block partition.

Purpose: turn the owner's 2026-11-09 decisions (config/week05_measurement_policy.json)
into a reproducible, reviewable row list for B0/B1: which RAD rows would be
CALIBRATION or HOLDOUT *candidates*, which are GUARD, and which are EXCLUDED and
why. This is NOT fitting and NOT approval: `fittingAuthorized` stays false.
CALIBRATION/HOLDOUT are candidate roles, never accepted measurements
(`candidate_status` = CANDIDATE_NOT_APPROVED).

Rules (all from the policy file; values there are owner decisions or ASSUMED):
* flying window: first STAT isFlying 0->1 to the next 1->0, else end of file;
* GPS support required (horizontal range needs the paired GPS fix);
* range = horizontal distance from the antenna (home + south offset, see
  week05_ground_antenna_reference) to the paired GPS fix; rows below minRangeM
  are excluded;
* excludeFlags; uncorroborated post-recovery RAD or GPS excluded; corroborated
  post-recovery included and tracked separately for RAD and GPS;
* the last excludeFinalSecondsIfRightCensored seconds before the last STAT
  record are excluded when the row carries RIGHT_CENSORED_RECORDING_END;
* partition: block k = floor((t - takeoff) / blockS), role = cycle[k mod len];
  rows closer than guardS to an internal block boundary are GUARD (in neither set).
Sensitivity "without post-recovery" removes a row when its RAD record OR its
paired GPS record is post-recovery (the range depends on both).
GPS fix status and GPS age are reported descriptively only: policy v1 has no
fix-quality or age rule and this tool does not invent one.

Output contract SELECTION_SCHEMA_VERSION (v2, 2026-11-09): every row carries the
dataset identity, policy id, the original export flags verbatim, RAD and GPS
recovery class separately, the candidate status and the reasons; no coordinates.
Writing uses week05_safe_output.write_new: never the raw input, never an
existing file.
Inputs: raw .BIN (identity-gated), label. Outputs: JSON summary and a row CSV.
Validation: synthetic tests in test_week05_measurement_selection.py.
"""
import argparse
import csv
import hashlib
import io
import json
import math
import statistics
from pathlib import Path

from week05_ground_antenna_reference import candidates, local_en, stated_south_offset
from week05_normalized_export import rows_for
from week05_recovery_corroboration import audit_bytes, decode, walk
from week05_safe_output import check_new_output, write_new

ROOT = Path(__file__).resolve().parents[1]
SELECTION_SCHEMA_VERSION = 'adaptive-uav-week05-selection-rows/2'
CANDIDATE_ROLES = ('CALIBRATION', 'HOLDOUT')
ROW_COLUMNS = ['selection_schema_version', 'policy_id', 'dataset', 'dataset_sha256', 'rad_index', 'timeus_exact',
               'candidate_status', 'role', 'block', 'range_m', 'rad_recovery_class', 'rad_corroborated',
               'gps_index', 'gps_status', 'gps_age_s', 'gps_recovery_class', 'gps_corroborated', 'any_post_recovery',
               'export_flags', 'reasons']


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


def recovery(flags, prefix=''):
    """Recovery class and corroboration of the RAD (prefix '') or paired GPS (prefix 'GPS_') record."""
    post = f'{prefix}POST_RECOVERY_UNVERIFIED' in flags
    return ('POST_RECOVERY_UNVERIFIED' if post else 'PRE_RECOVERY'), (post and f'{prefix}CORROBORATED_POST_RECOVERY' in flags)


def classify(rows, takeoff, landing, end, home, south_m, policy):
    sel, rec, part = policy['selection'], policy['recovery'], policy['partition']
    out = []
    for row in rows:
        t, flags = row['timestamp_s'], set(filter(None, row['flags'].split(';')))
        reasons, rng = [], None
        has_gps = not (row['lat_deg'] == '' or 'OUTSIDE_GPS_SUPPORT' in flags)
        if t < takeoff or (landing is not None and t > landing):
            reasons.append('NOT_FLYING')
        if not has_gps:
            reasons.append('NO_GPS_SUPPORT')
        else:
            e, n = local_en(home['lat'], home['lon'], row['lat_deg'], row['lon_deg'])
            rng = math.hypot(e, n + south_m)
            if rng < sel['minRangeM']:
                reasons.append('CLOSE_RANGE')
        reasons += [f'FLAG_{f}' for f in sel['excludeFlags'] if f in flags]
        rad_class, rad_corr = recovery(flags)
        gps_class, gps_corr = recovery(flags, 'GPS_') if has_gps else ('', False)
        if rad_class != 'PRE_RECOVERY' and not (rec['includeCorroboratedPostRecovery'] and rad_corr):
            reasons.append('POST_RECOVERY_NOT_INCLUDED')
        if gps_class == 'POST_RECOVERY_UNVERIFIED' and not (rec['includeCorroboratedPostRecovery'] and gps_corr):
            reasons.append('GPS_POST_RECOVERY_NOT_INCLUDED')
        if 'RIGHT_CENSORED_RECORDING_END' in flags and t > end - sel['excludeFinalSecondsIfRightCensored']:
            reasons.append('RIGHT_CENSORED_FINAL_SECONDS')
        block = None
        if reasons:
            role = 'EXCLUDED'
        else:
            dt = t - takeoff
            block = int(dt // part['blockS'])
            into = dt - block * part['blockS']
            near_internal = (block >= 1 and into < part['guardS']) or (part['blockS'] - into < part['guardS'])
            role = 'GUARD' if near_internal else part['cycle'][block % len(part['cycle'])]
        out.append(dict(rad_index=row['rad_index'], timeus_exact=row['timeus_exact'],
                        candidate_status='CANDIDATE_NOT_APPROVED' if role in CANDIDATE_ROLES else 'NOT_SELECTED',
                        role=role, block=block, range_m=None if rng is None else round(rng, 1),
                        rad_recovery_class=rad_class, rad_corroborated=rad_corr,
                        gps_index=row.get('gps_index', ''), gps_recovery_class=gps_class, gps_corroborated=gps_corr,
                        any_post_recovery=rad_class != 'PRE_RECOVERY' or gps_class == 'POST_RECOVERY_UNVERIFIED',
                        export_flags=row['flags'], reasons=';'.join(reasons),
                        gps_status=row.get('gps_status', ''), gps_age_s=row.get('gps_age_s', '')))
    return out


def validation_availability(decided):
    """Machine-readable statement of what validation is possible; never a performance claim."""
    def status(rows):
        cal = sum(d['role'] == 'CALIBRATION' for d in rows)
        hold = sum(d['role'] == 'HOLDOUT' for d in rows)
        return dict(calibrationRows=cal, holdoutRows=hold,
                    status='HOLDOUT_AVAILABLE' if hold and cal else
                    ('NO_HOLDOUT' if cal else 'NO_CALIBRATION_OR_HOLDOUT'))
    full = status(decided)
    pre = status([d for d in decided if not d['any_post_recovery']])
    limits = []
    if pre['status'] != 'HOLDOUT_AVAILABLE':
        limits.append('NO_HOLDOUT_WITHOUT_POST_RECOVERY')
    limits += ['GUARD_ADEQUACY_UNKNOWN', 'PARTITION_VALUES_ASSUMED']
    return dict(withPostRecovery=full, withoutPostRecovery=pre, limitations=limits,
                validatedHoldoutPerformanceClaimAllowed=False,
                note='Availability of candidate rows only; no model was fitted or validated.')


def gps_quality(decided):
    """Descriptive GPS status/age for candidate rows; no threshold is applied."""
    cand = [d for d in decided if d['role'] in CANDIDATE_ROLES]
    status = {}
    for d in cand:
        status[str(d['gps_status'])] = status.get(str(d['gps_status']), 0) + 1
    ages = [d['gps_age_s'] for d in cand if d['gps_age_s'] != '']
    return dict(candidateRows=len(cand), gpsStatusCounts=dict(sorted(status.items())),
                gpsAgeS=dict(median=statistics.median(ages), max=max(ages)) if ages else None,
                fixQualityRule='NONE_IN_POLICY_V1', ageRule='NONE_IN_POLICY_V1')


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
                rolesWithoutPostRecovery={r: count(lambda d, r=r: d['role'] == r and not d['any_post_recovery'])
                                          for r in roles},
                postRecoveryBreakdown=dict(
                    radPost=count(lambda d: d['rad_recovery_class'] != 'PRE_RECOVERY'),
                    gpsPost=count(lambda d: d['gps_recovery_class'] == 'POST_RECOVERY_UNVERIFIED'),
                    gpsPostWithPreRad=count(lambda d: d['gps_recovery_class'] == 'POST_RECOVERY_UNVERIFIED'
                                            and d['rad_recovery_class'] == 'PRE_RECOVERY'),
                    radPostWithPreGps=count(lambda d: d['rad_recovery_class'] != 'PRE_RECOVERY'
                                            and d['gps_recovery_class'] == 'PRE_RECOVERY')),
                exclusionReasons=dict(sorted(reasons.items())),
                blocks={str(k): v for k, v in sorted(blocks.items())},
                validationAvailability=validation_availability(decided), gpsQuality=gps_quality(decided))


def to_csv(decided, label, digest, policy_id):
    buffer = io.StringIO()
    writer = csv.DictWriter(buffer, fieldnames=ROW_COLUMNS, lineterminator='\n')
    writer.writeheader()
    for d in decided:
        row = dict(d, selection_schema_version=SELECTION_SCHEMA_VERSION, policy_id=policy_id,
                   dataset=label, dataset_sha256=digest)
        writer.writerow({k: ('' if row[k] is None else row[k]) for k in ROW_COLUMNS})
    return buffer.getvalue().encode('utf-8')


def run(path, label, out_csv=None):
    if out_csv is not None:
        check_new_output(out_csv, [path])  # refuse early, before any processing
    policy = load_policy()
    data, meta = audit_bytes(path, label)
    rows, _ = rows_for(data, label, meta['sha256'])
    takeoff, landing, end, home = flight_window(data)
    decided = classify(rows, takeoff, landing, end, home, stated_south_offset(label), policy)
    payload = to_csv(decided, label, meta['sha256'], policy['policyId'])
    if out_csv is not None:
        write_new(out_csv, payload, [path])
    return dict(summarize(decided), label=label, sha256=meta['sha256'], policyId=policy['policyId'],
                selectionSchemaVersion=SELECTION_SCHEMA_VERSION, takeoffS=takeoff, landingS=landing,
                lastStatS=end, rowCsvSha256=hashlib.sha256(payload).hexdigest(), rowCsvContainsCoordinates=False,
                fittingAuthorized=False, eligibility='NOT_APPROVED', candidateRolesAreNotAcceptedMeasurements=True,
                provenance='MEASURED records; DERIVED selection; policy OWNER_DECISION + ASSUMED values')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--raw', type=Path, required=True)
    parser.add_argument('--identity', choices=['B0', 'B1'], required=True)
    parser.add_argument('--rows-csv', type=Path, help='new output file for the row CSV (no coordinates)')
    args = parser.parse_args()
    print(json.dumps(run(args.raw, args.identity, args.rows_csv), indent=2))
