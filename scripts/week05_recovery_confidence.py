"""Independent frozen-schema structural cross-check, never measurement approval.

Enumerates sync markers before walking offset edges. Only definitions encountered
on the uninterrupted prefix may establish schemas. Recovery cannot establish or
replace a schema. Agreement with PR55 is evidence of structure, not authenticity.
"""
import argparse
import collections
import hashlib
import json
import re
import struct
from pathlib import Path

# Deliberately independent of week05_raw_boundaries' format decoder and walk.
WIDTH = dict(b=1, B=1, h=2, H=2, i=4, I=4, q=8, Q=8, f=4,
             d=8, n=4, N=16, Z=64, c=2, C=2, e=4, E=4, L=4, M=1, a=64)
FMT = struct.Struct('<BB4s16s64s')
SELECT = {'RAD', 'ARM', 'ATT', 'BAT'}


def definition(data, offset):
    tid, length, name, encoding, columns = FMT.unpack_from(data, offset+3)
    decode = lambda s: s.split(b'\0', 1)[0].decode('ascii')
    name, encoding, columns = decode(name), decode(encoding), decode(columns).split(',')
    if not name or not encoding or length != 3+sum(WIDTH[c] for c in encoding) or len(columns) != len(encoding):
        raise ValueError('invalid FMT')
    if tid == 128 and (length, name, encoding, columns) != (89, 'FMT', 'BBnNZ', ['Type','Length','Name','Format','Columns']):
        raise ValueError('reserved type redefinition')
    return tid, (length, name, encoding, columns)


def inspect(data):
    schemas = {128: (89, 'FMT', 'BBnNZ', ['Type','Length','Name','Format','Columns'])}
    markers = [m.start() for m in re.finditer(b'\xa3\x95', data)]
    gaps, shifts, rows, chains, counts = [], [], [], [], collections.Counter()
    pos, tainted, chain, previous = 0, False, None, {}
    candidates, rejected = 0, 0
    schema_sources, recent, last_neighbors = {}, collections.deque(maxlen=2), []
    following = 0
    prefix_tail = collections.deque(maxlen=8)
    for offset in markers:
        if offset < pos:
            continue  # marker inside a selected payload is not a boundary
        if offset != pos:
            gaps.append([pos, offset]); tainted = True; chain = None
        pos = offset
        if offset+3 > len(data) or data[offset+2] not in schemas:
            rejected += 1; continue
        tid = data[offset+2]
        length, name, enc, cols = schemas[tid]
        if offset+length > len(data):
            rejected += 1; continue
        candidates += 1
        if tid == 128:
            try:
                defined, schema = definition(data, offset)
                changed = defined in schemas and schemas[defined] != schema
                duplicate = any(s[1] == schema[1] and k != defined for k,s in schemas.items())
                if changed or duplicate or tainted:
                    shifts.append(dict(offset=offset, definedTypeId=defined,
                                       schema=list(schema), reason='FROZEN_OR_CONFLICTING_FMT'))
                    tainted = True
                else:
                    schemas[defined] = schema
                    schema_sources.setdefault(str(defined), offset)
            except (ValueError, KeyError, UnicodeError):
                shifts.append(dict(offset=offset, reason='MALFORMED_FMT')); tainted = True
        state = 'POST_RECOVERY_UNVERIFIED' if tainted else 'PRE_RECOVERY'
        if chain is None or chain['classification'] != state:
            chain = dict(start=offset, end=offset, records=0, classification=state)
            chains.append(chain)
        chain['end'] = offset+length; chain['records'] += 1
        counts[name] += 1
        boundary = dict(start=offset, end=offset+length, typeId=tid, type=name,
                        length=length, classification=state)
        if name == 'RAD':
            last_neighbors = list(recent)+[boundary]; following = 2
        elif following:
            last_neighbors.append(boundary); following -= 1
        recent.append(boundary)
        if state == 'PRE_RECOVERY':
            prefix_tail.append(boundary)
        if name in SELECT:
            row = dict(start=offset, end=offset+length, typeId=tid, type=name,
                       length=length, idx=counts[name]-1, classification=state,
                       approvedMask=False, clockFlags=[])
            field_offset = offset+3
            for code, column in zip(enc, cols):
                if column == 'TimeUS' and code == 'Q':
                    value = struct.unpack_from('<Q', data, field_offset)[0]
                    row['TimeUSExact'] = str(value)
                    if value > 2**53-1: row['clockFlags'].append('EXCEEDS_EXACT_JSON_INTEGER')
                    if name in previous and value < previous[name]: row['clockFlags'].append('REGRESSION_OR_REBOOT_UNRESOLVED')
                    previous[name] = value
                if name == 'ARM' and column == 'ArmState' and code == 'B':
                    row['ArmState'] = data[field_offset]
                field_offset += WIDTH[code]
            rows.append(row)
        pos = offset+length
    if pos < len(data): gaps.append([pos, len(data)])
    rad = [r for r in rows if r['type']=='RAD']
    last = rad[-1] if rad else None
    neighbors = []
    if last:
        # Only a small explicit byte window; no message strings or raw paths.
        a, b = max(0,last['start']-32), min(len(data),last['end']+64)
        # Redact bytes outside known neighbour boundaries and bytes of
        # position-bearing records (columns Lat/Lng); boundaries stay reported.
        keep = bytearray(b-a)
        for n in last_neighbors:
            if not {'Lat','Lng'} & set(schemas[n['typeId']][3]):
                for k in range(max(a,n['start']), min(b,n['end'])): keep[k-a] = 1
        neighbors = dict(start=a, end=b, redaction='OUTSIDE_NEIGHBOURS_OR_LAT_LNG_AS_xx',
                         hex=''.join(f'{data[k]:02x}' if keep[k-a] else 'xx' for k in range(a,b)))
    arm = [r for r in rows if r['type']=='ARM']
    tail_flags = []
    for item in prefix_tail:
        length, name, enc, cols = schemas[item['typeId']]
        field = item['start']+3
        for code, column in zip(enc, cols):
            if column == 'TimeUS' and code == 'Q':
                value = struct.unpack_from('<Q', data, field)[0]
                if value > 2**53-1:
                    tail_flags.append(dict(item, TimeUSExact=str(value),
                                           flag='PRE_RECOVERY_RECORD_CLOCK_EXCEEDS_EXACT_INTEGER'))
            field += WIDTH[code]
    return dict(endpointStatus='BOUNDS_UNVERIFIED', approvedMask=False,
                fittingAuthorized=False, approvedMeasurements=0,
                crcStatus='NO_PER_RECORD_CRC_PROOF', counts=dict(counts),
                sequenceStatus='NO_SEQUENCE_OR_REBOOT_COMPLETENESS_PROOF',
                chains=chains, gaps=gaps, schemaEvents=shifts,
                frozenSchemas={str(k):list(v) for k,v in schemas.items()},
                schemaDefinitionOffsets=schema_sources,
                candidateCount=candidates, rejectedMarkerCount=rejected,
                selectedRecords=rows, lastRAD=last, lastRADByteWindow=neighbors,
                lastRADNeighborBoundaries=last_neighbors,
                armEvents=arm,
                clockAnomalies=[r for r in rows if r['clockFlags']],
                physicalEOF=len(data), lastCandidateEnd=pos,
                eof=dict(classification='EOF_UNVERIFIED', start=pos,
                         bytes=len(data)-pos, hex=data[pos:pos+64].hex()),
                prefixTailClockFlags=tail_flags,
                openARMStatus=('UNRESOLVED_NO_ENDPOINT_ACCEPTANCE' if not arm or arm[-1].get('ArmState') != 0
                               else 'LAST_CANDIDATE_DISARM_POST_RECOVERY_UNVERIFIED'
                               if arm[-1]['classification'] != 'PRE_RECOVERY'
                               else 'LAST_CANDIDATE_DISARM_NO_MEASUREMENT_ACCEPTANCE'))


def audit(path, label):
    config = json.loads((Path(__file__).resolve().parents[1]/'config/week05_data_readiness.json').read_text())
    filename = {'B0':'00000030.BIN','B1':'00000143.BIN'}[label]
    identity = next(r for r in config['rawIdentities'] if r['file']==filename)
    if path.stat().st_size != identity['bytes']: raise ValueError('IDENTITY_SIZE_MISMATCH')
    with path.open('rb') as stream: data = stream.read(identity['bytes']+1)
    digest = hashlib.sha256(data).hexdigest().upper()
    if len(data)!=identity['bytes'] or digest!=identity['sha256']: raise ValueError('IDENTITY_HASH_MISMATCH')
    result = inspect(data)
    # Separate implementation, same ingested canonical bytes. Not independent human review.
    from week05_raw_boundaries import scan
    baseline = scan(data)
    key = lambda r: (r['start'],r['end'],r['typeId'],r.get('TimeUSExact'))
    ours = {key(r) for r in result['selectedRecords']}
    theirs = {key(r) for r in baseline['selectedRecords'] if r['type'] in SELECT}
    result['crossParse'] = dict(method='PR55_DYNAMIC_VS_FROZEN_SCHEMA_MARKER_INDEX',
                               agreement=len(ours & theirs), frozenOnly=len(ours-theirs),
                               dynamicOnly=len(theirs-ours), independence='IMPLEMENTATION_ONLY_NOT_REVIEW')
    result.update(rawVerification='PASS', bytes=len(data), sha256=digest)
    result.pop('selectedRecords')
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--raw', type=Path, required=True)
    parser.add_argument('--identity', choices=['B0','B1'], required=True)
    args = parser.parse_args()
    print(json.dumps(audit(args.raw,args.identity),indent=2))
