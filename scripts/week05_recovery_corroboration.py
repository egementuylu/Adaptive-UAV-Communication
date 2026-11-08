"""Read-only cross-message corroboration of DataFlash recovery; never approval.

Purpose: test, with fields already present in a canonical DataFlash file, whether
the PR56 recovery region can be bounded and whether clock/ARM continuity has
supporting evidence. Every output is DERIVED structural or temporal evidence.
It never clears recovery taint, never closes an ARM interval, never creates a
measurement mask and never authorizes fitting.

Theory (all checks are reported, none is a gate):
* Frozen-prefix walk: same boundary rule as week05_recovery_confidence.inspect
  (schemas only from the uninterrupted prefix). Short contiguous runs are
  reported as islands; they are not trusted more than PR56 trusts them.
* Storage view: bytes around the unverified envelope are summarised per
  512-byte block (ASSUMED reporting granularity, not a storage claim).
* Logger byte accounting: for consecutive DSF records,
  residual = (offset2 - offset1) - DSF2.Bytes - len(DSF). The relation is an
  empirical invariant of the inspected files, reported with its exceptions; it
  is not taken from firmware documentation.
* Independent clock: GPS.GWk/GPS.GMS (GNSS week/ms) versus TimeUS;
  offset_us = TimeUS - 1000*(GWk*604800000 + GMS) for Status >= 3.
  A reboot or TimeUS discontinuity would appear as an offset step.
* ARM corroboration: ARM.ArmState versus EV.Id (10 armed, 11 disarmed) and
  STAT.Armed transitions. Agreement is corroboration, not authentication.

Inputs: canonical raw BIN path and identity label (B0/B1). Units: TimeUS in
microseconds (exact decimal strings), offsets in bytes, GNSS offsets in
microseconds relative to the first fix. Validation: synthetic tests in
scripts/test_week05_recovery_corroboration.py. Source: ArduPilot DataFlash
FMT records inside the file itself; no external schema is assumed.
"""
import argparse
import collections
import csv
import hashlib
import json
import re
import statistics
import struct
from pathlib import Path

CODES = dict(b='b', B='B', h='h', H='H', i='i', I='I', q='q', Q='Q', f='f', d='d',
             n='4s', N='16s', Z='64s', c='h', C='H', e='i', E='I', L='i', M='B', a='64s')
FMT_SCHEMA = (89, 'FMT', 'BBnNZ', ['Type', 'Length', 'Name', 'Format', 'Columns'])
# ASSUMED diagnostic parameters (reporting only; never eligibility rules).
SHORT_ISLAND_RECORDS = 10
BLOCK_BYTES = 512
GNSS_STEP_REPORT_US = 50_000
ARM_EV_TOLERANCE_US = 10_000
ARM_STAT_TOLERANCE_US = 500_000
RATE_WINDOW_S = 6
# Field semantics read from the file's own FMT columns.
GPS_FIX_MIN = 3
GPS_WEEK_MS = 604_800_000
EV_ARMED, EV_DISARMED = 10, 11
KEEP = {'GPS', 'DSF', 'ARM', 'EV', 'STAT', 'MODE', 'RAD', 'PARM', 'MSG'}
RATE_TYPES = ('IMU', 'ATT', 'XKF1', 'BAT', 'GPS', 'RAD', 'STAT')
EXACT_JSON_LIMIT = 2**53 - 1


def _schema(data, offset):
    tid, length, name, enc, cols = struct.unpack_from('<BB4s16s64s', data, offset + 3)
    text = lambda raw: raw.split(b'\0', 1)[0].decode('ascii')
    name, enc, cols = text(name), text(enc), text(cols).split(',')
    if (not name or not enc or len(cols) != len(enc)
            or length != 3 + struct.calcsize('<' + ''.join(CODES[c] for c in enc))):
        raise ValueError('invalid FMT')
    return tid, (length, name, enc, cols)


def walk(data, keep=KEEP):
    """Frozen-prefix boundary walk keeping chains, a prefix tail and kept types."""
    schemas = {128: FMT_SCHEMA}
    packers, chains, gaps, kept = {}, [], [], []
    rate_rows, tail = [], collections.deque(maxlen=6)
    pos, tainted, chain = 0, False, None
    for match in re.finditer(b'\xa3\x95', data):
        offset = match.start()
        if offset < pos:
            continue
        if offset != pos:
            gaps.append([pos, offset]); tainted = True; chain = None
        pos = offset
        tid = data[offset + 2] if offset + 3 <= len(data) else None
        if tid not in schemas or offset + schemas[tid][0] > len(data):
            continue
        length, name, enc, cols = schemas[tid]
        if tid == 128:
            try:
                defined, schema = _schema(data, offset)
                if tainted or (defined in schemas and schemas[defined] != schema):
                    tainted = True
                elif any(s[1] == schema[1] and k != defined for k, s in schemas.items()):
                    tainted = True
                else:
                    schemas[defined] = schema
            except (ValueError, KeyError, UnicodeError, struct.error):
                tainted = True
        if chain is None:
            chain = dict(index=len(chains), start=offset, end=offset, records=0,
                         classification='POST_RECOVERY_UNVERIFIED' if tainted else 'PRE_RECOVERY')
            chains.append(chain)
        chain['end'] = offset + length; chain['records'] += 1
        record = (offset, offset + length, tid, name, chain['index'])
        if not tainted:
            tail.append(record)
        if name in keep:
            kept.append(record)
        if name in RATE_TYPES:
            rate_rows.append(record)
        pos = offset + length
    if pos < len(data):
        gaps.append([pos, len(data)])
    return dict(schemas=schemas, chains=chains, gaps=gaps, kept=kept,
                rateRows=rate_rows, prefixTail=list(tail))


def decode(data, schemas, record):
    offset, _, tid, _, _ = record
    _, _, enc, cols = schemas[tid]
    values = struct.unpack_from('<' + ''.join(CODES[c] for c in enc), data, offset + 3)
    out = {}
    for column, value in zip(cols, values):
        out[column] = value.split(b'\0', 1)[0].decode('ascii', 'replace') if isinstance(value, bytes) else value
    return out


def _long(chains, record):
    return chains[record[4]]['records'] >= SHORT_ISLAND_RECORDS


def envelope(gaps, size):
    internal = [g for g in gaps if g[1] < size]
    return [internal[0][0], internal[-1][1]] if internal else None


def block_profile(data, walked, env):
    if env is None:
        return []
    covered = collections.Counter(); island = collections.Counter()
    first, last = env[0] // BLOCK_BYTES - 2, -(-env[1] // BLOCK_BYTES) + 2
    for c in walked['chains']:
        if c['end'] <= first * BLOCK_BYTES or c['start'] >= last * BLOCK_BYTES:
            continue
        target = covered if c['records'] >= SHORT_ISLAND_RECORDS else island
        for b in range(max(first, c['start'] // BLOCK_BYTES), min(last, -(-c['end'] // BLOCK_BYTES))):
            lo, hi = max(c['start'], b * BLOCK_BYTES), min(c['end'], (b + 1) * BLOCK_BYTES)
            target[b] += max(0, hi - lo)
    return [dict(block=b, start=b * BLOCK_BYTES, end=(b + 1) * BLOCK_BYTES,
                 syncMarkers=data[b * BLOCK_BYTES:(b + 1) * BLOCK_BYTES].count(b'\xa3\x95'),
                 longChainBytes=covered[b], islandBytes=island[b],
                 unverifiedBytes=BLOCK_BYTES - covered[b] - island[b])
            for b in range(first, last)]


def dsf_accounting(data, walked, env):
    rows = [(r, decode(data, walked['schemas'], r)) for r in walked['kept']
            if r[3] == 'DSF' and _long(walked['chains'], r)]
    residuals, exceptions, spanning = collections.Counter(), [], None
    for (a, fa), (b, fb) in zip(rows, rows[1:]):
        residual = (b[0] - a[0]) - fb['Bytes'] - (b[1] - b[0])
        residuals[residual] += 1
        item = dict(fromTimeUS=str(fa['TimeUS']), toTimeUS=str(fb['TimeUS']),
                    fromOffset=a[0], toOffset=b[0], residualBytes=residual)
        if residual:
            exceptions.append(item)
        if env and a[0] < env[0] and b[0] >= env[1]:
            spanning = item
    return dict(records=len(rows), residualHistogram={str(k): v for k, v in sorted(residuals.items())},
                exceptions=exceptions, intervalSpanningEnvelope=spanning,
                droppedMax=max((f['Dp'] for _, f in rows), default=None),
                relation='residual=(offset2-offset1)-DSF2.Bytes-len(DSF2); empirical, not firmware-documented')


def gnss_clock(data, walked, env):
    points = []
    for r in walked['kept']:
        if r[3] != 'GPS' or not _long(walked['chains'], r):
            continue
        f = decode(data, walked['schemas'], r)
        if f['Status'] >= GPS_FIX_MIN and f['GWk'] > 0:
            region = 'PRE' if env is None or r[1] <= env[0] else ('POST' if r[0] >= env[1] else 'ENVELOPE')
            points.append((f['TimeUS'], f['TimeUS'] - 1000 * (f['GWk'] * GPS_WEEK_MS + f['GMS']), region))
    if len(points) < 2:
        return dict(status='INSUFFICIENT_GNSS_FIXES', fixes=len(points))
    base = points[0][1]
    rel = [(t, o - base, g) for t, o, g in points]
    n = len(rel); mx = sum(t for t, _, _ in rel) / n; my = sum(o for _, o, _ in rel) / n
    sxx = sum((t - mx) ** 2 for t, _, _ in rel)
    slope = sum((t - mx) * (o - my) for t, o, _ in rel) / sxx if sxx else 0.0
    resid = [o - (my + slope * (t - mx)) for t, o, _ in rel]
    steps = [dict(fromTimeUS=str(a[0]), toTimeUS=str(b[0]), stepUS=b[1] - a[1])
             for a, b in zip(rel, rel[1:]) if abs(b[1] - a[1]) > GNSS_STEP_REPORT_US]
    regions = {}
    for name in ('PRE', 'ENVELOPE', 'POST'):
        values = [o for _, o, g in rel if g == name]
        if values:
            regions[name] = dict(fixes=len(values), minUS=min(values), maxUS=max(values),
                                 medianUS=statistics.median(values))
    across = None
    if env:
        pre = [x for x in rel if x[2] == 'PRE']; post = [x for x in rel if x[2] == 'POST']
        if pre and post:
            across = dict(lastPreTimeUS=str(pre[-1][0]), firstPostTimeUS=str(post[0][0]),
                          offsetStepUS=post[0][1] - pre[-1][1])
    return dict(status='REPORTED', fixes=n, offsetReference='first fix', regions=regions,
                driftPPM=slope * 1e6, residualMaxAbsUS=max(abs(x) for x in resid),
                stepsAboveReport=steps, stepReportThresholdUS=GNSS_STEP_REPORT_US,
                acrossEnvelope=across)


def rate_window(data, walked, env):
    if env is None:
        return None
    rows = [(r, decode(data, walked['schemas'], r)['TimeUS']) for r in walked['rateRows']
            if _long(walked['chains'], r)]
    before = [t for r, t in rows if r[1] <= env[0]]; after = [t for r, t in rows if r[0] >= env[1]]
    if not before or not after:
        return None
    t0 = max(before) // 1_000_000
    bins = collections.defaultdict(collections.Counter)
    for r, t in rows:
        b = t // 1_000_000
        if abs(b - t0) <= RATE_WINDOW_S:
            bins[b][r[3]] += 1
    out = {}
    for name in RATE_TYPES:
        ref = [bins[b][name] for b in bins if b != t0]
        out[name] = dict(envelopeSecondCount=bins[t0][name],
                         neighbourMedian=statistics.median(ref) if ref else None)
        if ref:
            out[name]['deficitVsMedian'] = statistics.median(ref) - bins[t0][name]
    return dict(envelopeSecond=str(t0), counts=out,
                note='long-chain records only; deficit is DERIVED, not a loss proof')


def arm_corroboration(data, walked):
    get = lambda name: [(r, decode(data, walked['schemas'], r)) for r in walked['kept'] if r[3] == name]
    arm, ev, stat = get('ARM'), get('EV'), get('STAT')
    transitions = [(b[1]['TimeUS'], b[1]['Armed']) for a, b in zip(stat, stat[1:])
                   if a[1]['Armed'] != b[1]['Armed']]
    events = []
    for r, f in arm:
        wanted = EV_ARMED if f['ArmState'] else EV_DISARMED
        ev_match = [g['TimeUS'] for _, g in ev if g['Id'] == wanted and abs(g['TimeUS'] - f['TimeUS']) <= ARM_EV_TOLERANCE_US]
        st_match = [t for t, s in transitions if s == f['ArmState'] and 0 <= t - f['TimeUS'] <= ARM_STAT_TOLERANCE_US]
        assessable = any(g['TimeUS'] < f['TimeUS'] for _, g in stat)  # no STAT before: cannot assess
        events.append(dict(TimeUSExact=str(f['TimeUS']), ArmState=f['ArmState'], offset=r[0],
                           classification=walked['chains'][r[4]]['classification'],
                           evCorroborated=bool(ev_match),
                           statCorroborated=bool(st_match) if assessable else None))
    last_on = max((f['TimeUS'] for _, f in arm if f['ArmState'] == 1), default=None)
    later_off = lambda rows, key, value: any(f[key] == value and last_on is not None and f['TimeUS'] > last_on for _, f in rows)
    final = stat[-1][1] if stat else None
    disarm_after = None if last_on is None else dict(
        arm=later_off(arm, 'ArmState', 0), ev=later_off(ev, 'Id', EV_DISARMED),
        stat=any(s == 0 and t > last_on for t, s in transitions))
    open_end = arm and arm[-1][1]['ArmState'] == 1 and disarm_after and not any(disarm_after.values())
    return dict(armEvents=events,
                evIds=[dict(TimeUSExact=str(f['TimeUS']), Id=f['Id']) for _, f in ev],
                statTransitions=[dict(TimeUSExact=str(t), Armed=s) for t, s in transitions],
                disarmEvidenceAfterLastArmOn=disarm_after,
                finalStat=None if final is None else dict(
                    TimeUSExact=str(final['TimeUS']), Armed=final['Armed'], isFlying=final['isFlying'],
                    Stage=final['Stage'], Crash=final['Crash']),
                recordingEnd=('NO_DISARM_RECORDED_STAT_ARMED_AT_LAST_RECORD' if open_end and final and final['Armed']
                              else 'NOT_CLASSIFIED'),
                tolerancesUS=dict(ev=ARM_EV_TOLERANCE_US, stat=ARM_STAT_TOLERANCE_US))


def context(data, walked, env):
    rows = lambda name: [(r, decode(data, walked['schemas'], r)) for r in walked['kept'] if r[3] == name]
    rad = rows('RAD')
    gaps = [b[1]['TimeUS'] - a[1]['TimeUS'] for a, b in zip(rad, rad[1:])]
    last = walked['chains'][-1] if walked['chains'] else None
    params = {f['Name']: f['Value'] for r, f in rows('PARM')
              if f['Name'] in ('LOG_DISARMED', 'LOG_BITMASK', 'LOG_BACKEND_TYPE')
              and walked['chains'][r[4]]['classification'] == 'PRE_RECOVERY'}
    tail = [dict(type=r[3], start=r[0], end=r[1], TimeUSExact=str(decode(data, walked['schemas'], r).get('TimeUS')))
            for r in walked['prefixTail']]
    for item in tail:
        if item['TimeUSExact'] != 'None' and int(item['TimeUSExact']) > EXACT_JSON_LIMIT:
            item['flag'] = 'PREFIX_RECORD_CLOCK_EXCEEDS_EXACT_INTEGER'
    msgs = rows('MSG')
    near = [] if env is None else [dict(TimeUSExact=str(f['TimeUS']), Message=f['Message'],
                                        classification=walked['chains'][r[4]]['classification'])
                                   for r, f in msgs if abs(f['TimeUS'] - _time_at(data, walked, env[0])) <= 10_000_000
                                   and _long(walked['chains'], r)]
    modes = rows('MODE')
    return dict(loggingParameters=params, prefixTail=tail,
                radIntervalMedianUS=statistics.median(gaps) if gaps else None,
                lastRADTimeUSExact=str(rad[-1][1]['TimeUS']) if rad else None,
                lastRADClassification=walked['chains'][rad[-1][0][4]]['classification'] if rad else None,
                lastChainEnd=last['end'] if last else None,
                messagesNearEnvelope=near,
                lastMessages=[dict(TimeUSExact=str(f['TimeUS']), Message=f['Message']) for _, f in msgs[-3:]],
                lastModeNum=modes[-1][1]['ModeNum'] if modes else None)


def _time_at(data, walked, offset):
    before = [r for r in walked['rateRows'] if r[1] <= offset]
    return decode(data, walked['schemas'], before[-1])['TimeUS'] if before else 0


def post_recovery_corroboration(byte_accounting, gnss, arm, envelope_range, low_blocks):
    """Owner decision 1B (2026-11-08): additive dataset-level corroboration label.

    Purpose: say whether the structural/temporal checks of this module all agree
    for the post-recovery part of a file. It never clears POST_RECOVERY_UNVERIFIED,
    never approves a mask and never makes a record eligible.
    Criteria (all required, each DERIVED from this module's own outputs):
      * byte accounting: DSF residual 0 across the envelope and Dp max 0;
      * GNSS clock: offsets REPORTED and no step above GNSS_STEP_REPORT_US;
      * ARM: every ARM event has its EV id within ARM_EV_TOLERANCE_US and no
        assessable STAT transition contradicts it (None = not assessable).
    Record rule (applied by consumers via corroborated_record): the record is in a
    POST_RECOVERY_UNVERIFIED chain of at least SHORT_ISLAND_RECORDS records and its
    bytes do not touch a low-coverage 512-byte block.
    Limitation: all checks share this module's resync rule (PR56 review R-1); the
    label is corroboration, not independent verification.
    """
    if envelope_range is None:
        return dict(status='NOT_APPLICABLE_NO_ENVELOPE', criteria={}, label=None)
    events = arm['armEvents']
    criteria = dict(
        byteAccountingResidualZeroAndNoDrops=byte_accounting == 'LOGGER_BYTE_COUNT_MATCHES_FILE_ACROSS_ENVELOPE',
        gnssNoOffsetStepAboveThreshold=gnss.get('status') == 'REPORTED' and not gnss.get('stepsAboveReport'),
        armEvStatAgreement=bool(events) and all(e['evCorroborated'] and e['statCorroborated'] is not False
                                                for e in events))
    ok = all(criteria.values())
    return dict(status='CORROBORATED' if ok else 'NOT_CORROBORATED', criteria=criteria,
                label='CORROBORATED_POST_RECOVERY' if ok else None,
                recordRule=dict(minChainRecords=SHORT_ISLAND_RECORDS,
                                excludedByteRanges=[[b * BLOCK_BYTES, (b + 1) * BLOCK_BYTES] for b in low_blocks]),
                additiveOnly=True, taintCleared=False, eligibility='NOT_EVALUATED',
                decision='OWNER_DECISION_B0_Q1_1B_20261108')


def corroborated_record(corroboration, chain, start, end):
    """True only for a long POST_RECOVERY_UNVERIFIED chain record outside excluded blocks."""
    if corroboration.get('status') != 'CORROBORATED' or chain['classification'] == 'PRE_RECOVERY':
        return False
    if chain['records'] < corroboration['recordRule']['minChainRecords']:
        return False
    return not any(start < hi and end > lo for lo, hi in corroboration['recordRule']['excludedByteRanges'])


def final_arm_interval(arm):
    """Owner decision 2B (2026-11-08): an armed interval with no disarm evidence
    before the recording end is RIGHT-CENSORED at the last record; the true disarm
    lies after the file. Policy B (closing it at a chosen time) is NOT approved."""
    if arm['recordingEnd'] != 'NO_DISARM_RECORDED_STAT_ARMED_AT_LAST_RECORD':
        return dict(classification=None, decision=None)
    return dict(classification='RIGHT_CENSORED_RECORDING_END', decision='OWNER_DECISION_B0_Q2_2B_20261108',
                policyBApproved=False, measurementAccepted=False)


def corroborate(data):
    walked = walk(data)
    env = envelope(walked['gaps'], len(data))
    dsf = dsf_accounting(data, walked, env)
    islands = [dict(start=c['start'], end=c['end'], records=c['records'], block=c['start'] // BLOCK_BYTES)
               for c in walked['chains'] if c['records'] < SHORT_ISLAND_RECORDS]
    blocks = block_profile(data, walked, env)
    low = [b['block'] for b in blocks if b['longChainBytes'] < BLOCK_BYTES // 2]
    accounting = 'NO_ENVELOPE'
    if env is not None:
        span = dsf['intervalSpanningEnvelope']
        accounting = ('LOGGER_BYTE_COUNT_MATCHES_FILE_ACROSS_ENVELOPE' if span and span['residualBytes'] == 0
                      and dsf['droppedMax'] == 0 else 'BYTE_ACCOUNTING_NOT_ESTABLISHED')
    gnss = gnss_clock(data, walked, env)
    arm = arm_corroboration(data, walked)
    return dict(
        provenance='DERIVED; structural/temporal corroboration only; AI-authored diagnostic',
        endpointStatus='BOUNDS_UNVERIFIED', taintCleared=False, approvedMask=False,
        approvedMeasurements=0, fittingAuthorized=False,
        assumedParameters=dict(shortIslandRecords=SHORT_ISLAND_RECORDS, blockBytes=BLOCK_BYTES,
                               gnssStepReportUS=GNSS_STEP_REPORT_US, rateWindowS=RATE_WINDOW_S),
        chains=walked['chains'], gaps=walked['gaps'], envelope=env, islands=islands,
        blocks=blocks, lowCoverageBlocks=low,
        islandsInsideLowCoverageBlocks=all(i['block'] in low and (i['end'] - 1) // BLOCK_BYTES in low
                                           for i in islands) if islands else None,
        byteAccounting=accounting, dsf=dsf,
        gnssClock=gnss, rates=rate_window(data, walked, env),
        arm=arm, context=context(data, walked, env),
        postRecoveryCorroboration=post_recovery_corroboration(accounting, gnss, arm, env, low),
        finalArmInterval=final_arm_interval(arm))


def identity(label):
    """Canonical B0/B1 from the readiness config; secondary S1 (SRC-019) from
    SOURCE_REGISTRY.csv. S1 stays non-canonical and is never added to the
    readiness population (owner decision 2026-11-08 allows diagnostics only)."""
    root = Path(__file__).resolve().parents[1]
    if label == 'S1':
        with (root / 'SOURCE_REGISTRY.csv').open(newline='', encoding='utf-8') as stream:
            row = next(r for r in csv.DictReader(stream) if r['source_id'] == 'SRC-019')
        return int(row['size_bytes']), row['sha256'].upper()
    config = json.loads((root / 'config/week05_data_readiness.json').read_text())
    name = {'B0': '00000030.BIN', 'B1': '00000143.BIN'}[label]
    row = next(r for r in config['rawIdentities'] if r['file'] == name)
    return row['bytes'], row['sha256']


def audit_bytes(path, label, expected=None):
    """Read once and verify size/SHA256 of the ingested bytes (fail closed)."""
    if expected is None:
        expected = identity(label)
    size, digest = expected
    if path.stat().st_size != size:
        raise ValueError('IDENTITY_SIZE_MISMATCH')
    with path.open('rb') as stream:
        data = stream.read(size + 1)
    actual = hashlib.sha256(data).hexdigest().upper()
    if len(data) != size or actual != digest:
        raise ValueError('IDENTITY_HASH_MISMATCH')
    return data, dict(identity=label, rawVerification='PASS', bytes=size, sha256=actual)


def audit(path, label, expected=None):
    data, meta = audit_bytes(path, label, expected)
    result = corroborate(data)
    from week05_recovery_confidence import inspect
    reference = inspect(data)
    ours = [(c['start'], c['end'], c['records']) for c in result['chains']]
    theirs = [(c['start'], c['end'], c['records']) for c in reference['chains']]
    result['pr56BoundaryAgreement'] = dict(
        chainsEqual=ours == theirs, independence='SAME_RESYNC_RULE_IMPLEMENTATION_CHECK_ONLY')
    result.update(meta)
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--raw', type=Path, required=True)
    parser.add_argument('--identity', choices=['B0', 'B1', 'S1'], required=True)
    args = parser.parse_args()
    print(json.dumps(audit(args.raw, args.identity), indent=2))
