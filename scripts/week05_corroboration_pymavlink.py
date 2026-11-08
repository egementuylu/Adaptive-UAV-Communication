"""Separate-decoder cross-check of week05_recovery_corroboration; never approval.

Purpose: recompute the field-level corroboration quantities (DSF residuals and
Dp, GNSS week/ms offsets, ARM/EV/STAT transitions, final STAT) with pymavlink's
own DFReader field decoder instead of the frozen-prefix struct decoder.
Limitation: pymavlink uses the same "first valid header" resynchronisation
idea, so record *boundaries* are not independent; the field decoding,
type dispatch and offsets are. Requires pymavlink==2.4.50 (Week 3 environment).
Units: TimeUS microseconds; offsets bytes. Output: DERIVED comparison only.
"""
import argparse
import collections
import contextlib
import io
import json
import os
import struct
import sys
import tempfile
from pathlib import Path

from week05_recovery_corroboration import (GNSS_STEP_REPORT_US, GPS_FIX_MIN, GPS_WEEK_MS,
                                           audit)

TYPES = ['DSF', 'GPS', 'ARM', 'EV', 'STAT']


def library_rows(path):
    from pymavlink import DFReader
    rows = collections.defaultdict(list)
    with tempfile.TemporaryFile() as capture, contextlib.redirect_stdout(io.StringIO()):
        saved = os.dup(2); os.dup2(capture.fileno(), 2)
        try:
            reader = DFReader.DFReader_binary(str(path))
            while True:
                m = reader.recv_match(type=TYPES)
                if m is None:
                    break
                rows[m.get_type()].append((reader.offset, m.to_dict()))
        finally:
            sys.stderr.flush(); os.dup2(saved, 2); os.close(saved)
    return rows


def recompute(rows, envelope, dsf_length):
    dsf = rows['DSF']
    residual = collections.Counter(); spanning = None
    for (end1, a), (end2, b) in zip(dsf, dsf[1:]):
        r = (end2 - end1) - b['Bytes'] - dsf_length  # equal record lengths: end delta == start delta
        residual[r] += 1
        if envelope and end1 - dsf_length < envelope[0] and end2 - dsf_length >= envelope[1]:
            spanning = r
    fixes = [(d['TimeUS'], d['TimeUS'] - 1000 * (d['GWk'] * GPS_WEEK_MS + d['GMS']))
             for _, d in rows['GPS'] if d['Status'] >= GPS_FIX_MIN and d['GWk'] > 0]
    steps = [b[1] - a[1] for a, b in zip(fixes, fixes[1:]) if abs(b[1] - a[1]) > GNSS_STEP_REPORT_US]
    stat = [d for _, d in rows['STAT']]
    transitions = [(b['TimeUS'], b['Armed']) for a, b in zip(stat, stat[1:]) if a['Armed'] != b['Armed']]
    return dict(dsfResidualHistogram={str(k): v for k, v in sorted(residual.items())},
                dsfSpanningResidual=spanning, droppedMax=max((d['Dp'] for _, d in dsf), default=None),
                gnssFixes=len(fixes), gnssStepsAboveReport=len(steps),
                gnssOffsetRangeUS=(max(o for _, o in fixes) - min(o for _, o in fixes)) if fixes else None,
                arm=[(str(d['TimeUS']), d['ArmState']) for _, d in rows['ARM']],
                ev=[(str(d['TimeUS']), d['Id']) for _, d in rows['EV']],
                statTransitions=[(str(t), s) for t, s in transitions],
                finalStat=None if not stat else dict(TimeUSExact=str(stat[-1]['TimeUS']), Armed=stat[-1]['Armed'],
                                                     isFlying=stat[-1]['isFlying'], Stage=stat[-1]['Stage']))


def ours(result):
    g = result['gnssClock']; a = result['arm']
    regions = g.get('regions', {})
    rng = (max(r['maxUS'] for r in regions.values()) - min(r['minUS'] for r in regions.values())) if regions else None
    span = result['dsf']['intervalSpanningEnvelope']
    return dict(dsfResidualHistogram=result['dsf']['residualHistogram'],
                dsfSpanningResidual=span['residualBytes'] if span else None,
                droppedMax=result['dsf']['droppedMax'], gnssFixes=g.get('fixes'),
                gnssStepsAboveReport=len(g.get('stepsAboveReport', [])), gnssOffsetRangeUS=rng,
                arm=[(e['TimeUSExact'], e['ArmState']) for e in a['armEvents']],
                ev=[(e['TimeUSExact'], e['Id']) for e in a['evIds']],
                statTransitions=[(e['TimeUSExact'], e['Armed']) for e in a['statTransitions']],
                finalStat=None if a['finalStat'] is None else {k: a['finalStat'][k] for k in ('TimeUSExact', 'Armed', 'isFlying', 'Stage')})


def crosscheck(path, label):
    result = audit(path, label)  # canonical size/SHA gate on the same file
    dsf_length = 3 + struct.calcsize('<QIHIIII')  # DSF layout as declared by the canonical FMT
    library = recompute(library_rows(path), result['envelope'], dsf_length)
    mine = json.loads(json.dumps(ours(result)))
    library = json.loads(json.dumps(library))
    differences = {k: dict(structDecoder=mine[k], pymavlink=library[k]) for k in mine if mine[k] != library[k]}
    return dict(identity=label, sha256=result['sha256'], comparedFields=sorted(mine), differences=differences,
                agreement='ALL_COMPARED_FIELDS_EQUAL' if not differences else 'DIFFERENCES_REPORTED',
                independence='SEPARATE_FIELD_DECODER; SHARED_RESYNC_IDEA; NOT_HUMAN_REVIEW',
                endpointStatus='BOUNDS_UNVERIFIED', taintCleared=False, fittingAuthorized=False,
                approvedMeasurements=0)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--raw', type=Path, required=True)
    parser.add_argument('--identity', choices=['B0', 'B1', 'S1'], required=True)
    args = parser.parse_args()
    print(json.dumps(crosscheck(args.raw, args.identity), indent=2))
