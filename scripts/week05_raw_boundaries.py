"""Read-only, bounded DataFlash structural diagnostic; never an acceptance tool.

Uses on-stream FMT lengths, not parser tags. No per-record CRC is asserted.
Recovery candidates remain unverified even after a chain of valid headers.
Only offsets, type names and selected clock/state fields leave the raw file.
"""
import argparse
import hashlib
import json
import struct
from pathlib import Path

def canonical_identities():
    config = Path(__file__).resolve().parents[1] / 'config/week05_data_readiness.json'
    rows = json.loads(config.read_text())['rawIdentities']
    files = {'B0': '00000030.BIN', 'B1': '00000143.BIN'}
    return {label: next((r['bytes'], r['sha256']) for r in rows if r['file'] == name)
            for label, name in files.items()}


EXPECTED = canonical_identities()
# ASSUMED diagnostic thresholds, never measurement eligibility policies.
FORWARD_JUMP_US = 60_000_000
MAX_EXACT_JSON_INTEGER = 2**53-1
# ASSUMED: regularly logged while logging is active; ARM/MSG are event-driven and sparse.
PERIODIC_TYPES = ('RAD', 'ATT', 'BAT')
SIZES = dict(zip('bBhHiIqQfdnNZcCeELMa', [1,1,2,2,4,4,8,8,4,8,4,16,64,2,2,4,4,4,1,64]))


def scan(data):
    formats = {128: (89, 'FMT', '', [])}
    records, gaps, counts, last_record = [], [], {}, None
    rejected, warnings, name_ids = [], [], {}
    pos, recovered, last_end = 0, False, 0
    while pos < len(data):
        start = pos
        typ = data[pos+2] if pos+3 <= len(data) else None
        fmt = formats.get(typ)
        if data[pos:pos+2] != b'\xa3\x95' or fmt is None or pos+fmt[0] > len(data):
            pos += 1
            while pos < len(data):
                t = data[pos+2] if pos+3 <= len(data) else None
                f = formats.get(t)
                if data[pos:pos+2] == b'\xa3\x95' and f and pos+f[0] <= len(data):
                    break
                pos += 1
            gaps.append([start, pos])
            recovered = True
            continue
        length, name, encoding, columns = fmt
        if typ == 128:
            raw = data[pos+3:pos+89]
            tid, size = raw[:2]
            try:
                nm = raw[2:6].split(b'\0')[0].decode('ascii')
                enc = raw[6:22].split(b'\0')[0].decode('ascii')
                cols = raw[22:86].split(b'\0')[0].decode('ascii').split(',')
                valid = size >= 3 and 3+sum(SIZES[c] for c in enc) == size and len(cols) == len(enc)
            except (UnicodeError, KeyError):
                valid = False
            if (valid and tid == 128 and size == 89 and nm == 'FMT' and enc == 'BBnNZ'
                    and cols == ['Type', 'Length', 'Name', 'Format', 'Columns']):
                pass  # Canonical self-definition; never replace the bootstrap schema.
            elif valid and tid != 128:
                candidate = (size, nm, enc, cols)
                if tid in formats and formats[tid] != candidate:
                    recovered = True
                    warnings.append(dict(offset=pos, typeId=tid, reason='FMT_CHANGED'))
                if nm in name_ids and name_ids[nm] != tid:
                    recovered = True
                    warnings.append(dict(offset=pos, typeId=tid, reason='DUPLICATE_TYPE_NAME', name=nm))
                name_ids.setdefault(nm, tid)
                formats[tid] = candidate
            else:
                rejected.append(dict(offset=pos, typeId=tid, reason='INVALID_FMT_OR_RESERVED_ID'))
                recovered = True
        idx = counts.get(name, 0)
        counts[name] = idx+1
        last_record = dict(type=name, typeId=typ, idx=idx, start=pos, end=pos+length,
                           recoveryTainted=recovered)
        if name in ('RAD', 'ARM', 'ATT', 'BAT', 'MSG'):
            row = dict(type=name, typeId=typ, idx=idx, start=pos, end=pos+length,
                       recoveryTainted=recovered)
            off = pos+3
            for c, col in zip(encoding, columns):
                if col == 'TimeUS' and c == 'Q':
                    row[col] = struct.unpack_from('<Q', data, off)[0]
                    row['TimeUSExact'] = str(row[col])
                if name == 'ARM' and col == 'ArmState' and c == 'B':
                    row[col] = data[off]
                off += SIZES[c]
            records.append(row)
        pos += length
        last_end = pos
    return dict(counts=counts, unverifiedSpans=gaps, selectedRecords=records,
                rejectedFormats=rejected, formatWarnings=warnings, primaryTypeIds=name_ids,
                lastStructuralEnd=last_end, lastStructuralRecord=last_record,
                crcStatus='NOT_AVAILABLE_IN_THIS_DIAGNOSTIC')


def audit(path, identity, expected=None):
    # Injection is for synthetic tests only; CLI always uses canonical config.
    size, expected = EXPECTED[identity] if expected is None else expected
    base = dict(expectedBytes=size, expectedSHA256=expected, endpointStatus='BOUNDS_UNVERIFIED',
                fittingAuthorized=False, approvedMeasurements=0)
    if path is None or not path.is_file():
        return dict(base, rawVerification='NOT_RUN', status='RAW_MISSING')
    if path.stat().st_size != size:
        return dict(base, rawVerification='FAIL', status='IDENTITY_MISMATCH')
    h = hashlib.sha256()
    with path.open('rb') as f:
        for block in iter(lambda: f.read(1024*1024), b''):
            h.update(block)
    digest = h.hexdigest().upper()
    if path.stat().st_size != size or digest != expected:
        return dict(base, rawVerification='FAIL', status='IDENTITY_MISMATCH')
    # Canonical size caps ingestion; hash the actual ingested bytes a second time.
    with path.open('rb') as f:
        data = f.read(size+1)
    if len(data) != size or hashlib.sha256(data).hexdigest().upper() != expected:
        return dict(base, rawVerification='FAIL', status='INGESTION_CHANGED')
    result = scan(data)
    rad = [r for r in result['selectedRecords'] if r['typeId'] == result['primaryTypeIds'].get('RAD')]
    result['lastRAD'] = rad[-1] if rad else None
    result['lastRADToPhysicalEOFBytes'] = size-rad[-1]['end'] if rad else None
    result['armEvents'] = [r for r in result['selectedRecords'] if r['type'] == 'ARM']
    result['clockAnomalies'] = []
    result['loggingPauseCandidates'] = []
    result['clockRule'] = dict(provenance='ASSUMED', forwardJumpUS=FORWARD_JUMP_US,
                              absoluteExactIntegerLimit=MAX_EXACT_JSON_INTEGER,
                              forwardRuleTypes=list(PERIODIC_TYPES),
                              reference='previous same-type TimeUS (tainted or not); no last-RAD reference',
                              pauseRule='untainted forward jump spanning an untainted ARM-on is a logging-pause '
                                        'candidate (LOG_DISARMED=0 behaviour), not a clock anomaly')
    arm_on = [r['TimeUS'] for r in result['armEvents']
              if r.get('ArmState') == 1 and not r['recoveryTainted'] and 'TimeUS' in r]
    for name in ('RAD', 'ARM', 'ATT', 'BAT', 'MSG'):
        rows = [r for r in result['selectedRecords'] if r['type'] == name and 'TimeUS' in r]
        prev, trusted = None, None
        for row in rows:
            reasons = []
            if prev and row['TimeUS'] < prev['TimeUS']:
                reasons.append('REGRESSION')
            if prev and name in PERIODIC_TYPES and row['TimeUS'] > prev['TimeUS']+FORWARD_JUMP_US:
                clean = not prev['recoveryTainted'] and not row['recoveryTainted']
                arms = [t for t in arm_on if prev['TimeUS'] < t <= row['TimeUS']]
                if clean and prev is trusted and arms and row['TimeUS'] <= MAX_EXACT_JSON_INTEGER:
                    result['loggingPauseCandidates'].append(dict(previous=prev, current=row, armOnTimeUS=arms))
                else:
                    reasons.append('FORWARD_FROM_UNTAINTED_REFERENCE' if prev is trusted
                                   else 'FORWARD_FROM_TAINTED_OR_ANOMALOUS_REFERENCE')
            if row['TimeUS'] > MAX_EXACT_JSON_INTEGER:
                reasons.append('EXCEEDS_EXACT_JSON_INTEGER')
            if reasons:
                result['clockAnomalies'].append(dict(previous=prev, reference=trusted, current=row, reasons=reasons))
            if not row['recoveryTainted'] and not reasons:
                trusted = row
            prev = row
    return dict(base, rawVerification='PASS', status='STRUCTURAL_ONLY', **result)


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--raw', type=Path)
    p.add_argument('--identity', choices=EXPECTED, default='B0')
    p.add_argument('--summary', action='store_true', help='Omit selectedRecords reproducibly')
    args = p.parse_args()
    result = audit(args.raw, args.identity)
    if args.summary:
        result.pop('selectedRecords', None)
    print(json.dumps(result, indent=2))
