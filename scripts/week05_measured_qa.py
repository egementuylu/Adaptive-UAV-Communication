"""Read-only companion QA; existing canonical BINs only. No accepted masks/fitting.

Run with --out NEW_DIRECTORY and the two canonical BIN paths. Exit 2 means
scientific readiness BLOCKED, not parser execution success. Never sorts records.
Requires numpy, pymavlink==2.4.50 and matplotlib (recorded in report).
"""
import argparse
import csv
import hashlib
import importlib.metadata
import json
import math
import platform
import subprocess
from pathlib import Path
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from week03_dataflash_qa import decode, EXPECTED_SHA256

SIZES = {'00000030.BIN': 22515712, '00000143.BIN': 43298816}


def segments(events, end):
    issues, spans, start, state = [], [], None, None
    if not events:
        return [], [{'reason': 'NO_ARM_EVENTS'}], False
    audit = clock(events)
    if audit.get('invalidIndices') or (len(events) >= 2 and not audit['alignmentEligible']):
        return [], [{'reason': 'INVALID_ARM_CLOCK'}], False
    if len(events) == 1:
        issues.append({'reason': 'SINGLE_ARM_EVENT'})
    for e in events:
        s, t = e['ArmState'], e['TimeUS']
        if s not in (0, 1) or s == state:
            issues.append({'idx': e['idx'], 'reason': 'UNKNOWN_OR_REPEATED_STATE'})
        if s == 1 and start is None:
            start = t
        elif s == 0 and start is not None:
            spans.append({'startUS': start, 'endUS': t, 'endKind': 'CLOSED_ARM'})
            start = None
        state = s
    if start is not None:
        if end < start:
            issues.append({'reason': 'LAST_RAD_PRECEDES_ARM'})
        else:
            spans.append({'startUS': start, 'endUS': end, 'endKind': 'OPEN_END_LAST_RAD'})
    return spans, issues, start is not None


def clock(rows):
    ts = [r['TimeUS'] for r in rows]
    invalid = [i for i, t in enumerate(ts) if not isinstance(t, (int, float))
               or not math.isfinite(t) or t < 0 or int(t) != t or t > 2**53]
    if invalid:
        return {'invalidIndices': invalid, 'alignmentEligible': False}
    regress = [i for i in range(1, len(ts)) if ts[i] < ts[i-1]]
    duplicate = [i for i in range(1, len(ts)) if ts[i] == ts[i-1]]
    return {'count': len(ts), 'regressionIndices': regress,
            'duplicateIndices': duplicate, 'alignmentEligible': len(ts) > 1 and not (regress or duplicate)}


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out', type=Path, required=True)
    p.add_argument('bins', type=Path, nargs=2)
    args = p.parse_args()
    if {f.name for f in args.bins} != set(SIZES):
        p.error('Require exactly the canonical B0/B1 pair')
    if args.out.exists():
        p.error('Refuse existing output directory')
    # All identity checks precede decoding and output creation.
    for f in args.bins:
        if f.stat().st_size != SIZES[f.name] or hashlib.sha256(f.read_bytes()).hexdigest().upper() != EXPECTED_SHA256[f.name]:
            p.error('Canonical identity mismatch: ' + f.name)
    args.out.mkdir(parents=True)
    report = {'sourceSHA': subprocess.check_output(['git', 'rev-parse', 'HEAD'], text=True).strip(),
              'python': platform.python_version(),
              'versions': {n: importlib.metadata.version(n) for n in ['numpy', 'pymavlink', 'matplotlib']},
              'status': 'BLOCKED', 'fittingAuthorized': False,
              'indexConvention': 'zero-based per-type decoded index; off is record END',
              'missingEvidence': ['accepted parser anomaly disposition', 'accepted time/segment policy',
                  'exact modem/firmware and local/remote RAD semantics', 'antenna position/orientation/height datum',
                  'RFD868x versus proposed RFD900x hardware', 'reviewed calibration/holdout split',
                  'Student A/B and owner acceptance'], 'logs': []}
    fig, axes = plt.subplots(2, 1, figsize=(10, 7), constrained_layout=True)
    for ax, f in zip(axes, args.bins):
        digest, rec, bad = decode(f)
        clocks = {typ: clock(rows) for typ, rows in rec.items() if typ != 'MSG'}
        # ARM sequences are declarations, not approved segment selections.
        events = rec['ARM']
        rad, gps = rec['RAD'], rec['GPS']
        spans, arm_issues, open_end = segments(events, rad[-1]['TimeUS'] if rad else -1)
        alignment = {'status': 'BLOCKED', 'reason': 'RAD/GPS clock or instance ambiguity'}
        if clocks['RAD']['alignmentEligible'] and clocks['GPS']['alignmentEligible'] and len({r['I'] for r in gps}) == 1:
            import numpy as np
            tr = np.array([r['TimeUS'] for r in rad], dtype=float)
            tg = np.array([r['TimeUS'] for r in gps], dtype=float)
            k = np.searchsorted(tg, tr, side='right') - 1
            # No extrapolation past either end; no age cutoff invented here.
            valid = (k >= 0) & (tr <= tg[-1])
            age = (tr[valid] - tg[k[valid]]) / 1e6
            with (args.out/(f.stem+'-gps-age.csv')).open('w', newline='', encoding='utf-8') as stream:
                writer = csv.writer(stream)
                writer.writerow(['rad_idx', 'rad_end_offset', 'rad_TimeUS', 'gps_idx', 'gps_end_offset', 'gps_TimeUS', 'precedingGpsAge_s', 'provenance'])
                for i in np.flatnonzero(valid):
                    g = gps[int(k[i])]
                    writer.writerow([rad[i]['idx'], rad[i]['off'], rad[i]['TimeUS'], g['idx'], g['off'], g['TimeUS'],
                                     (tr[i]-tg[k[i]])/1e6, 'DERIVED_DIAGNOSTIC_NOT_ACCEPTED'])
            alignment = {'status': 'DIAGNOSTIC_ONLY_REVIEW_PENDING', 'pairedCount': int(valid.sum()),
                         'outsideGpsSupport': int((~valid).sum()), 'maxPrecedingGpsAge_s': float(age.max())}
            ax.plot(tr[valid]/1e6, age, '.', ms=2)
            ax.set_yscale('symlog', linthresh=.25)
        ax.set(title=f'{f.name}: measured RAD to preceding GPS (no resampling)',
               xlabel='TimeUS boot clock [s], per log', ylabel='GPS age [s]')
        ax.grid(alpha=.3)
        report['logs'].append({'file': f.name, 'sha256': digest, 'bytes': f.stat().st_size,
            'clocks': clocks, 'badHeaderCount': len(bad),
            'badHeaderSpan': [min(bad), max(bad)] if bad else None,
            'armEvents': events, 'armIssues': arm_issues, 'openArmedEnd': open_end,
            'candidateSegmentsNotAccepted': spans,
            'rxErrorsDecreaseIndices': [i for i in range(1, len(rad)) if rad[i]['RxErrors'] < rad[i-1]['RxErrors']],
            'alignmentDiagnostic': alignment})
        if hashlib.sha256(f.read_bytes()).hexdigest().upper() != digest:
            raise RuntimeError('Raw identity changed during QA')
    fig.suptitle('MEASURED_RAW / DERIVED QA only — readiness BLOCKED')
    fig.savefig(args.out/'gps-age.png', dpi=160)
    (args.out/'report.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
    print('BLOCKED: QA executed; no measurement acceptance or fitting authorization')
    return 2


if __name__ == '__main__':
    raise SystemExit(main())
