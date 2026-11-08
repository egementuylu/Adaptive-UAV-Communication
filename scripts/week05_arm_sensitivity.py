"""Counterfactual ARM sensitivity over immutable prior exports. No policy selector.

Policy A uses the existing diagnostic. Policy B counts hypothetical eligibility
under an UNVERIFIED last-decoded-RAD bound; it never produces a measurement mask.
Raw files are neither opened nor modified. Exit 2 means scientific BLOCKED.
"""
import argparse
from collections import Counter
import csv
import json
from pathlib import Path
import platform
import subprocess
from week05_segment_diagnostic import diagnose, exact_uint, sha256


def optional_uint(value):
    try:
        return exact_uint(value)
    except (TypeError, ValueError):
        return None


def sensitivity(rows, log, ages):
    results = []
    for age in ages:
        base = diagnose(rows, log, age)
        spans = log.get('candidateSegmentsNotAccepted', [])
        opens = [s for s in spans if isinstance(s, dict) and s.get('endKind') == 'OPEN_END_LAST_RAD']
        # This tests consistency with the export, NOT physical reliability.
        bound_consistent = not base['structuralErrors']
        if opens:
            try:
                last = rows[-1]
                bound_consistent = bound_consistent and len(opens) == 1 and spans[-1] == opens[0]
                bound_consistent = bound_consistent and exact_uint(opens[0]['endUS']) == exact_uint(last['rad_TimeUS'])
                bound_consistent = bound_consistent and exact_uint(last['rad_idx']) == log['clocks']['RAD']['count'] - 1
                bound_consistent = bound_consistent and exact_uint(last['rad_end_offset']) <= exact_uint(log['bytes'])
            except (KeyError, ValueError, TypeError, IndexError):
                bound_consistent = False
        hypothetical = None
        if bound_consistent:
            # Remove ONLY the open-end reason for the numerical thought experiment.
            # All clock/identity/order/age and hard rejects remain operative.
            hypothetical = sum(not [r for r in row['rejectionReasons'] if r != 'OPEN_ARM_END_UNAPPROVED']
                               for row in base['rows'])
        span = log.get('badHeaderSpan')
        window_rows, gps_window_rows, crossing_gaps, prior = [], [], [], None
        for i, row in enumerate(rows):
            try:
                off = exact_uint(row['rad_end_offset'])
                gps_off = exact_uint(row['gps_end_offset'])
                if span and span[0] <= gps_off <= span[1]:
                    gps_window_rows.append(i)
                if span and span[0] <= off <= span[1]:
                    window_rows.append(i)
                if span and prior is not None and prior < span[0] and off > span[1]:
                    crossing_gaps.append(i)
                prior = off
            except (KeyError, ValueError, TypeError):
                prior = None
        results.append({'illustrativeUnapprovedGpsAge_s': age,
            'policyA_candidateCount': base['candidateCount'],
            'policyB_hypotheticalCount': hypothetical,
            'hypotheticalDelta': None if hypothetical is None else hypothetical-base['candidateCount'],
            'endpointStatus': 'BOUNDS_UNVERIFIED' if opens else 'NO_OPEN_INTERVAL',
            'exportEndpointConsistent': bound_consistent,
            'approvedCount': 0, 'approvedMask': False, 'fittingAuthorized': False,
            'structuralErrors': base['structuralErrors'],
            'policyA_rejectionReasonCounts': dict(Counter(r for row in base['rows'] for r in row['rejectionReasons'])),
            'radEndOffsetsWithinBadHeaderEnvelope_inputRows': window_rows,
            'radGapsBracketingBadHeaderEnvelope_laterInputRows': crossing_gaps,
            'gpsEndOffsetsWithinBadHeaderEnvelope_inputRows': gps_window_rows,
            'rxErrorsDecrease_inputRows': [i for i,r in enumerate(rows) if optional_uint(r.get('rad_idx')) in log.get('rxErrorsDecreaseIndices', [])],
            'rows': base['rows']})
    return {'file': log['file'], 'pairCount': len(rows), 'intervalsNotAccepted': [
        {**s, 'duration_s': (s['endUS']-s['startUS'])/1e6}
        if isinstance(s, dict) and optional_uint(s.get('startUS')) is not None
        and optional_uint(s.get('endUS')) is not None else {'invalidSpan': s}
        for s in log['candidateSegmentsNotAccepted']],
        'lastExportedPair': rows[-1] if rows else None,
        'badHeaderCount': log.get('badHeaderCount'), 'badHeaderSpan': log.get('badHeaderSpan'),
        'clockAuditFromPriorParser': log['clocks'], 'thresholds': results}


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out', type=Path, required=True)
    p.add_argument('--evidence', type=Path, required=True)
    args = p.parse_args()
    if args.out.exists():
        p.error('Refuse existing output directory')
    report_path = args.evidence/'report.json'
    manifest_path = Path('config/week05_data_readiness.json')
    report = json.loads(report_path.read_text(encoding='utf-8'))
    manifest = json.loads(manifest_path.read_text(encoding='utf-8'))
    canonical = {r['file']: r for r in manifest['rawIdentities']}
    if len(report['logs']) != len(canonical) or {r['file'] for r in report['logs']} != set(canonical):
        p.error('Canonical unique B0/B1 report required')
    paths = [report_path, manifest_path, Path('scripts/week05_segment_diagnostic.py'),
             Path('scripts/week05_arm_sensitivity.py'), Path('scripts/week05_measured_qa.py'),
             Path('scripts/week03_dataflash_qa.py'),
             Path('docs/weekly/evidence/week03/2026-11-06_student_b_dataflash_qa.txt')]
    logs = []
    for log in report['logs']:
        identity = canonical[log['file']]
        if log['sha256'].upper() != identity['sha256'] or log['bytes'] != identity['bytes']:
            p.error('Canonical identity mismatch')
        path = args.evidence/(Path(log['file']).stem+'-gps-age.csv')
        paths.append(path)
        with path.open(encoding='utf-8', newline='') as f:
            rows = list(csv.DictReader(f))
        logs.append(sensitivity(rows, log, [.1, .25, .5, 1.0]))
    hashes = {str(f).replace('\\', '/'): sha256(f) for f in paths}
    result = {'executionSHA': subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip(),
        'python': platform.python_version(), 'inputParserSourceSHA': report['sourceSHA'],
        'inputSHA256': hashes, 'rawIdentityReverifiedThisRun': False,
        'rawIdentitiesFromPriorReport': manifest['rawIdentities'],
        'status': 'BLOCKED', 'fittingAuthorized': False, 'approvedMask': False,
        'policyB': 'UNVERIFIED_COUNTERFACTUAL_ONLY_NO_MEASUREMENT_MASK',
        'intervalConvention': '[startUS,endUS); last RAD at end is excluded',
        'anomalyIntersectionMeaning': 'Offset envelope/gap proxies only; no record-start offsets or exact bad-byte list in export. ATT/BAT invalid indices cannot be mapped to pair rows.',
        'logs': logs}
    if hashes != {str(f).replace('\\', '/'): sha256(f) for f in paths}:
        raise RuntimeError('Inputs changed')
    args.out.mkdir(parents=True)
    (args.out/'detail.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
    for log in result['logs']:
        for threshold in log['thresholds']:
            del threshold['rows']
    result['detailSHA256'] = sha256(args.out/'detail.json')
    (args.out/'summary.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
    print('Executed counterfactual sensitivity; BOUNDS_UNVERIFIED; fitting BLOCKED')
    return 2


if __name__ == '__main__':
    raise SystemExit(main())
