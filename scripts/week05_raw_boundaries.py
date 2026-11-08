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

EXPECTED = {'B0': (22515712, '8B51525E6BFA1658176F1A3FAA3B1D89476D9F2494BA6604AC32A8167DB38DAB'),
            'B1': (43298816, '367B968691DE9653E12844C85FCE536F0FBE3002DD6F1697EE3458D97F3E76EE')}
SIZES = dict(zip('bBhHiIqQfdnNZcCeELMa', [1,1,2,2,4,4,8,8,4,8,4,16,64,2,2,4,4,4,1,64]))


def scan(data):
    formats = {128: (89, 'FMT', '', [])}
    records, gaps, counts, last_record = [], [], {}, None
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
            if valid and tid != 128:
                candidate = (size, nm, enc, cols)
                if tid in formats and formats[tid] != candidate:
                    recovered = True
                formats[tid] = candidate
        idx = counts.get(name, 0)
        counts[name] = idx+1
        last_record = dict(type=name, idx=idx, start=pos, end=pos+length,
                           recoveryTainted=recovered)
        if name in ('RAD', 'ARM', 'ATT', 'BAT', 'MSG'):
            row = dict(type=name, idx=idx, start=pos, end=pos+length,
                       recoveryTainted=recovered)
            off = pos+3
            for c, col in zip(encoding, columns):
                if col == 'TimeUS' and c == 'Q':
                    row[col] = struct.unpack_from('<Q', data, off)[0]
                if name == 'ARM' and col == 'ArmState' and c == 'B':
                    row[col] = data[off]
                off += SIZES[c]
            records.append(row)
        pos += length
        last_end = pos
    return dict(counts=counts, unverifiedSpans=gaps, selectedRecords=records,
                lastStructuralEnd=last_end, lastStructuralRecord=last_record,
                crcStatus='NOT_AVAILABLE_IN_THIS_DIAGNOSTIC')


def audit(path, identity):
    size, expected = EXPECTED[identity]
    base = dict(expectedBytes=size, expectedSHA256=expected, endpointStatus='BOUNDS_UNVERIFIED',
                fittingAuthorized=False, approvedMeasurements=0)
    if path is None or not path.is_file():
        return dict(base, rawVerification='NOT_RUN', status='RAW_MISSING')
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
    rad = [r for r in result['selectedRecords'] if r['type'] == 'RAD']
    result['lastRAD'] = rad[-1] if rad else None
    result['lastRADToPhysicalEOFBytes'] = size-rad[-1]['end'] if rad else None
    result['armEvents'] = [r for r in result['selectedRecords'] if r['type'] == 'ARM']
    result['clockAnomalies'] = []
    for name in ('RAD', 'ARM', 'ATT', 'BAT', 'MSG'):
        rows = [r for r in result['selectedRecords'] if r['type'] == name and 'TimeUS' in r]
        for prev, row in zip(rows, rows[1:]):
            if row['TimeUS'] < prev['TimeUS'] or (rad and row['TimeUS'] > rad[-1]['TimeUS']+60000000):
                result['clockAnomalies'].append(dict(previous=prev, current=row))
    return dict(base, rawVerification='PASS', status='STRUCTURAL_ONLY', **result)


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--raw', type=Path)
    p.add_argument('--identity', choices=EXPECTED, default='B0')
    args = p.parse_args()
    print(json.dumps(audit(args.raw, args.identity), indent=2))
