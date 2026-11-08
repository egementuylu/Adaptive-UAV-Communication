"""Read-only normalized RAD export, schema v0.1 ACTIVE (owner 2026-11-08); never approval.

Purpose: one row per decoded RAD record, mapped to docs/data/COMMON_TIMESERIES_SCHEMA.md,
with raw radio values preserved, decoded radio values unavailable, the preceding
GPS record attached without interpolation, reset-aware counter differences and
QA flags. `eligibility` is always NOT_EVALUATED: this is a data structure, not a
measurement selection.

Theory/rules (each is a reviewable choice, see docs/weekly/WEEK05_NORMALIZED_EXPORT.md):
* Boundaries: frozen-prefix walk (week05_recovery_corroboration.walk).
* GPS pairing: latest GPS record with TimeUS <= RAD TimeUS (same rule as
  week05_measured_qa); no pairing before the first or after the last GPS record.
* Scaling: GPS columns use the file's own FMTU/MULT; MULT values are rounded to
  7 significant digits because they are stored as float32 powers of ten.
  Raw integers are exported next to scaled values.
* Counters: a decrease of RxErrors or Fixed starts a new counter segment; deltas
  are only computed inside one segment (raw count differences, not rates or PLR).
* ARM state: from ARM records; UNKNOWN before the first ARM record.
* Time order (2026-11-09 audit fix, fail closed): within each of RAD, GPS and ARM
  the TimeUS values must be STRICTLY increasing in file order. A decrease
  (clock regression, reboot, damage) raises TIME_ORDER_VIOLATION and an equal
  pair raises DUPLICATE_TIMESTAMP; nothing is sorted, trimmed, interpolated or
  segmented. Reboot segmentation would be a separate, reviewed policy. Equal
  times ACROSS types are allowed and mean "at or before" (a RAD at the same
  TimeUS as a GPS fix pairs with that fix; an ARM at the same TimeUS applies).
* Owner decisions 2026-11-08 (docs/reviews/OWNER_DECISION_20261108_B0_RECOVERY_SCHEMA.md):
  - 1B: CORROBORATED_POST_RECOVERY / GPS_CORROBORATED_POST_RECOVERY are ADDITIVE;
    POST_RECOVERY_UNVERIFIED stays on the same row (week05_recovery_corroboration
    .post_recovery_corroboration and corroborated_record define the criteria).
  - 2B: rows in an open final ARM interval of a file classified
    RIGHT_CENSORED_RECORDING_END also carry that flag; no end time is invented.
  - schema v0.1 ACTIVE: column contract fixed; eligibility still NOT_EVALUATED.

Output CSV contains coordinates: it must be written outside the repository and is
not committed. It is written with week05_safe_output.write_new (exclusive create;
never the raw input, never an existing file or symlink). Units: TimeUS us; timestamp_s, delta_t_s, gps_age_s seconds;
lat/lon degrees; alt metres (as declared by FMTU).
"""
import argparse
import bisect
import csv
import hashlib
import io
import json
import math
from pathlib import Path

from week05_safe_output import check_new_output, write_new
from week05_recovery_corroboration import (KEEP, SHORT_ISLAND_RECORDS, audit_bytes, corroborate,
                                           corroborated_record, decode, walk)

SCHEMA_VERSION = 'adaptive-uav-common-timeseries/0.1'
SCHEMA_STATUS = 'ACTIVE'
UNAVAILABLE = ''
GPS_FIELDS = (('Lat', 'lat_deg', 'lat_raw'), ('Lng', 'lon_deg', 'lon_raw'), ('Alt', 'alt_m', 'alt_raw'),
              ('HDop', 'gps_hdop', None))
COLUMNS = ['schema_version', 'dataset', 'dataset_sha256', 'rad_index', 'rad_byte_offset', 'timeus_exact',
           'timestamp_s', 'recovery_class', 'chain_records', 'arm_state', 'arm_events_before',
           'rssi_raw', 'remote_rssi_raw', 'noise_raw', 'remote_noise_raw', 'txbuf_raw', 'rxerrors', 'fixed',
           'counter_segment', 'delta_t_s', 'delta_rxerrors', 'delta_fixed',
           'rssi_decoded', 'remote_rssi_decoded', 'noise_decoded', 'remote_noise_decoded',
           'gps_index', 'gps_timeus_exact', 'gps_age_s', 'gps_status', 'gps_nsats', 'gps_hdop',
           'lat_raw', 'lat_deg', 'lon_raw', 'lon_deg', 'alt_raw', 'alt_m',
           'flags', 'eligibility', 'provenance']


def multipliers(data, walked):
    """Per (type, column) multiplier from the file's FMTU/MULT, or None if undeclared."""
    rows = [(r, decode(data, walked['schemas'], r)) for r in walked['kept'] if r[3] in ('FMTU', 'MULT')]
    mult = {f['Id']: float(f'{f["Mult"]:.7g}') for r, f in rows if r[3] == 'MULT'}
    out = {}
    for r, f in rows:
        if r[3] == 'FMTU' and f['FmtType'] in walked['schemas']:
            _, name, _, cols = walked['schemas'][f['FmtType']]
            for col, m in zip(cols, f['MultIds']):
                out[(name, col)] = None if m == '-' else mult.get(ord(m))
    return out


def scaled_value(raw, multiplier):
    """raw * multiplier, rounded to the multiplier's decimal resolution when it is
    a power of ten (removes float noise such as 47*0.01 -> 0.47000000000000003)."""
    exponent = math.log10(multiplier)
    if abs(exponent - round(exponent)) < 1e-9 and exponent < 0:
        return round(raw * multiplier, -round(exponent))
    return raw * multiplier


def require_strictly_increasing(name, times):
    """Fail closed on any time regression or duplicate within one record type."""
    for index in range(1, len(times)):
        before, now = times[index - 1], times[index]
        if now < before:
            raise ValueError(f'TIME_ORDER_VIOLATION:{name}:index={index}:previousUS={before}:thisUS={now}')
        if now == before:
            raise ValueError(f'DUPLICATE_TIMESTAMP:{name}:index={index}:timeUS={now}')


def rows_for(data, label, digest):
    walked = walk(data, keep=KEEP | {'FMTU', 'MULT'})
    chains = walked['chains']
    scale = multipliers(data, walked)
    checked = corroborate(data)
    support = checked['postRecoveryCorroboration']
    censored = checked['finalArmInterval']['classification'] == 'RIGHT_CENSORED_RECORDING_END'
    confirmed = lambda r: corroborated_record(support, chains[r[4]], r[0], r[1])
    get = lambda name: [(r, decode(data, walked['schemas'], r)) for r in walked['kept'] if r[3] == name]
    rad, gps, arm = get('RAD'), get('GPS'), get('ARM')
    if len({f['I'] for _, f in gps}) > 1:
        raise ValueError('GPS_INSTANCE_AMBIGUITY')
    gps_times = [f['TimeUS'] for _, f in gps]
    arm_times = [f['TimeUS'] for _, f in arm]
    for name, times in (('RAD', [f['TimeUS'] for _, f in rad]), ('GPS', gps_times), ('ARM', arm_times)):
        require_strictly_increasing(name, times)
    rows, segment, prev = [], 0, None
    for index, (r, f) in enumerate(rad):
        flags = []
        cls = chains[r[4]]['classification']
        if cls != 'PRE_RECOVERY':
            flags.append('POST_RECOVERY_UNVERIFIED')
            if confirmed(r):
                flags.append('CORROBORATED_POST_RECOVERY')
        if chains[r[4]]['records'] < SHORT_ISLAND_RECORDS:
            flags.append('SHORT_CHAIN_ISLAND')
        if prev and (f['RxErrors'] < prev['RxErrors'] or f['Fixed'] < prev['Fixed']):
            segment += 1
        start = prev is None or (prev and (f['RxErrors'] < prev['RxErrors'] or f['Fixed'] < prev['Fixed']))
        if start:
            flags.append('COUNTER_SEGMENT_START')
        if f['RSSI'] == 0 or f['RemRSSI'] == 0 or f['RemNoise'] == 0:
            flags.append('SUSPECT_RADIO_STATUS')
        k = bisect.bisect_right(arm_times, f['TimeUS'])
        arm_state = arm[k - 1][1]['ArmState'] if k else 'UNKNOWN'
        if k and k == len(arm) and arm_state == 1:
            flags.append('OPEN_FINAL_ARM_INTERVAL')
            if censored:
                flags.append('RIGHT_CENSORED_RECORDING_END')
        g = bisect.bisect_right(gps_times, f['TimeUS']) - 1
        row = dict(schema_version=SCHEMA_VERSION, dataset=label, dataset_sha256=digest, rad_index=index,
                   rad_byte_offset=r[0], timeus_exact=str(f['TimeUS']), timestamp_s=f['TimeUS'] / 1e6,
                   recovery_class=cls, chain_records=chains[r[4]]['records'], arm_state=arm_state,
                   arm_events_before=k, rssi_raw=f['RSSI'], remote_rssi_raw=f['RemRSSI'], noise_raw=f['Noise'],
                   remote_noise_raw=f['RemNoise'], txbuf_raw=f['TxBuf'], rxerrors=f['RxErrors'], fixed=f['Fixed'],
                   counter_segment=segment,
                   delta_t_s=UNAVAILABLE if start else (f['TimeUS'] - prev['TimeUS']) / 1e6,
                   delta_rxerrors=UNAVAILABLE if start else f['RxErrors'] - prev['RxErrors'],
                   delta_fixed=UNAVAILABLE if start else f['Fixed'] - prev['Fixed'],
                   rssi_decoded=UNAVAILABLE, remote_rssi_decoded=UNAVAILABLE, noise_decoded=UNAVAILABLE,
                   remote_noise_decoded=UNAVAILABLE, eligibility='NOT_EVALUATED',
                   provenance='MEASURED raw RAD/GPS; DERIVED timestamp/deltas/age/flags; schema v0.1 ACTIVE')
        if g < 0 or not gps_times or f['TimeUS'] > gps_times[-1]:
            flags.append('OUTSIDE_GPS_SUPPORT')
            row.update({c: UNAVAILABLE for c in COLUMNS if c.startswith(('gps_', 'lat_', 'lon_', 'alt_'))})
        else:
            gr, gf = gps[g]
            row.update(gps_index=g, gps_timeus_exact=str(gf['TimeUS']), gps_age_s=(f['TimeUS'] - gf['TimeUS']) / 1e6,
                       gps_status=gf['Status'], gps_nsats=gf['NSats'])
            if chains[gr[4]]['classification'] != 'PRE_RECOVERY' and 'GPS_POST_RECOVERY_UNVERIFIED' not in flags:
                flags.append('GPS_POST_RECOVERY_UNVERIFIED')
                if confirmed(gr):
                    flags.append('GPS_CORROBORATED_POST_RECOVERY')
            for col, scaled, raw in GPS_FIELDS:
                m = scale.get(('GPS', col))
                if raw:
                    row[raw] = gf[col]
                row[scaled] = UNAVAILABLE if m is None else scaled_value(gf[col], m)
        row['flags'] = ';'.join(flags)
        rows.append(row)
        prev = f
    return rows, dict(gpsScaling={c: scale.get(('GPS', c)) for c, _, _ in GPS_FIELDS},
                      timeOrderCheck='RAD/GPS/ARM STRICTLY_INCREASING (fail closed)',
                      postRecoveryCorroboration={k: support.get(k) for k in ('status', 'criteria', 'label')},
                      finalArmInterval=checked['finalArmInterval'], taintCleared=False)


def to_csv(rows):
    buffer = io.StringIO()
    writer = csv.DictWriter(buffer, fieldnames=COLUMNS, lineterminator='\n')
    writer.writeheader()
    for row in rows:
        writer.writerow({k: (repr(v) if isinstance(v, float) else v) for k, v in row.items()})
    return buffer.getvalue().encode('utf-8')


def summary(rows, extra, csv_bytes):
    flags = {}
    for row in rows:
        for flag in filter(None, row['flags'].split(';')):
            flags[flag] = flags.get(flag, 0) + 1
    complete = {c: sum(row[c] != UNAVAILABLE for row in rows) for c in COLUMNS}
    return dict(schemaVersion=SCHEMA_VERSION, schemaStatus=SCHEMA_STATUS, rows=len(rows), columns=COLUMNS,
                flagCounts=dict(sorted(flags.items())), nonEmptyCounts=complete,
                counterSegments=len({row['counter_segment'] for row in rows}),
                csvSha256=hashlib.sha256(csv_bytes).hexdigest(), csvBytes=len(csv_bytes),
                csvCommitted=False, csvReason='contains coordinates; local only',
                eligibility='NOT_EVALUATED', approvedMeasurements=0, fittingAuthorized=False,
                decodedRadioFields='UNAVAILABLE (radioDecoding PENDING)', **extra)


def run(path, label, out, expected=None):
    repo = Path(__file__).resolve().parents[1]
    out = out.resolve()
    if out == repo or repo in out.parents:
        raise ValueError('OUTPUT_INSIDE_REPOSITORY')
    target = out / f'{label}-rad-normalized-v0.1.csv'
    check_new_output(target, [path])  # refuse early, before any processing
    data, meta = audit_bytes(path, label, expected)
    rows, extra = rows_for(data, label, meta['sha256'])
    payload = to_csv(rows)
    out.mkdir(parents=True, exist_ok=True)
    write_new(target, payload, [path])
    return dict(summary(rows, extra, payload), **meta)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--raw', type=Path, required=True)
    parser.add_argument('--identity', choices=['B0', 'B1', 'S1'], required=True)
    parser.add_argument('--out', type=Path, required=True, help='directory outside the repository')
    args = parser.parse_args()
    print(json.dumps(run(args.raw, args.identity, args.out), indent=2))
