"""Read-only diagnostic of existing parser evidence; never approves measurements.

No defaults for the unapproved GPS-age rule. Input is the unmodified measured QA
report and its exported preceding-GPS CSVs, NOT raw DataFlash or a new decode.
"""
import argparse
from collections import Counter
import csv
import hashlib
import json
import math
import platform
import subprocess
from pathlib import Path


def exact_uint(value):
    if isinstance(value, bool):
        raise ValueError('boolean is not a clock/index')
    try:
        n = int(value)
    except (TypeError, ValueError, OverflowError) as exc:
        raise ValueError('invalid clock/index') from exc
    if str(n) != str(value) or n < 0 or n > 2**53:
        raise ValueError('clock/index must be an exact unsigned integer <= 2**53')
    return n


def diagnose(rows, log, max_gps_age_s):
    """Return all input rows in original order with explicit candidate reasons.

    A structural error fails closed for the entire population. Repeated preceding
    GPS indices are normal; RAD indices/time/offset must strictly increase. Closed
    ARM intervals use [start,end). Open final segments are never selected here.
    """
    if isinstance(max_gps_age_s, bool) or not math.isfinite(max_gps_age_s) or max_gps_age_s < 0:
        raise ValueError('GPS age limit must be finite and nonnegative')
    errors, parsed, spans = [], [], []
    for kind in ('RAD', 'GPS'):
        if log.get('clocks', {}).get(kind, {}).get('alignmentEligible') is not True:
            errors.append(kind + '_CLOCK_INELIGIBLE')
    if log.get('armIssues'):
        errors.append('ARM_SEQUENCE_ISSUES')
    previous_end = None
    for span in log.get('candidateSegmentsNotAccepted', []):
        try:
            start, end = exact_uint(span['startUS']), exact_uint(span['endUS'])
            if end <= start or (previous_end is not None and start < previous_end):
                raise ValueError('reversed, empty, overlapping or unordered segment')
            if span['endKind'] not in ('CLOSED_ARM', 'OPEN_END_LAST_RAD'):
                raise ValueError('unknown segment kind')
            spans.append((start, end, span['endKind']))
            previous_end = end
        except (KeyError, TypeError, ValueError):
            errors.append('INVALID_SEGMENTS')
    previous = None
    for row_number, row in enumerate(rows):
        try:
            r = {key: exact_uint(row[key]) for key in (
                'rad_idx', 'rad_end_offset', 'rad_TimeUS', 'gps_idx', 'gps_end_offset', 'gps_TimeUS')}
            if row['provenance'] != 'DERIVED_DIAGNOSTIC_NOT_ACCEPTED':
                raise ValueError('unknown provenance')
            if r['gps_TimeUS'] > r['rad_TimeUS']:
                raise ValueError('future GPS')
            age = float(row['precedingGpsAge_s'])
            if not math.isfinite(age) or abs(age - (r['rad_TimeUS'] - r['gps_TimeUS']) / 1e6) > 1e-9:
                raise ValueError('inconsistent age')
            if previous:
                if any(r[k] <= previous[k] for k in ('rad_idx', 'rad_end_offset', 'rad_TimeUS')):
                    raise ValueError('RAD order regression or duplicate')
                if any(r[k] < previous[k] for k in ('gps_idx', 'gps_end_offset', 'gps_TimeUS')):
                    raise ValueError('GPS order regression')
                if r['gps_idx'] == previous['gps_idx'] and any(
                        r[k] != previous[k] for k in ('gps_end_offset', 'gps_TimeUS')):
                    raise ValueError('GPS identity changed')
                if r['gps_idx'] > previous['gps_idx'] and any(
                        r[k] <= previous[k] for k in ('gps_end_offset', 'gps_TimeUS')):
                    raise ValueError('distinct GPS record has ambiguous clock/offset')
            previous = r
            parsed.append((r, age))
        except (KeyError, TypeError, ValueError, OverflowError):
            errors.append('INVALID_PAIR_ROW_' + str(row_number))
            parsed.append((None, None))
    expected = log.get('alignmentDiagnostic', {}).get('pairedCount')
    if expected != len(rows) or not rows:
        errors.append('PAIR_POPULATION_MISMATCH_OR_EMPTY')
    output = []
    for i, (r, age) in enumerate(parsed):
        reasons = list(dict.fromkeys(errors))
        if r:
            containing = [s for s in spans if s[0] <= r['rad_TimeUS'] < s[1]]
            if not containing:
                reasons.append('OUTSIDE_CANDIDATE_ARM')
            elif containing[0][2] != 'CLOSED_ARM':
                reasons.append('OPEN_ARM_END_UNAPPROVED')
            if age > max_gps_age_s:
                reasons.append('GPS_STALE_DIAGNOSTIC_RULE')
        output.append({'inputRow': i, 'pair': dict(rows[i]), 'candidateMask': not reasons,
                       'approvedMask': False, 'rejectionReasons': reasons})
    return {'status': 'BLOCKED', 'fittingAuthorized': False,
            'ruleStatus': 'UNAPPROVED_CONFIGURABLE_DIAGNOSTIC',
            'maxGpsAge_s': max_gps_age_s, 'intervalConvention': '[startUS,endUS)',
            'structuralErrors': list(dict.fromkeys(errors)), 'rows': output,
            'candidateCount': sum(r['candidateMask'] for r in output), 'approvedCount': 0}


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--evidence', type=Path, required=True)
    p.add_argument('--max-gps-age-s', type=float, required=True)
    p.add_argument('--out', type=Path, required=True)
    args = p.parse_args()
    if args.out.exists():
        p.error('Refuse existing output directory')
    report_path = args.evidence / 'report.json'
    provenance = {report_path.name: sha256(report_path)}
    report = json.loads(report_path.read_text(encoding='utf-8'))
    manifest_path = Path(__file__).resolve().parents[1] / 'config/week05_data_readiness.json'
    manifest_digest = sha256(manifest_path)
    manifest = json.loads(manifest_path.read_text(encoding='utf-8'))
    canonical = {r['file']: r for r in manifest['rawIdentities']}
    inputs, logs = [report_path], []
    if {r['file'] for r in report['logs']} != set(canonical) or len(report['logs']) != len(canonical):
        p.error('Require canonical B0/B1 parser report without duplicates')
    for log in report['logs']:
        identity = canonical[log['file']]
        if log['sha256'].upper() != identity['sha256'] or log['bytes'] != identity['bytes']:
            p.error('Parser report raw identity mismatch')
        path = args.evidence / (Path(log['file']).stem + '-gps-age.csv')
        inputs.append(path)
        provenance[path.name] = sha256(path)
        with path.open(newline='', encoding='utf-8') as stream:
            result = diagnose(list(csv.DictReader(stream)), log, args.max_gps_age_s)
        result.update(file=log['file'], rawIdentityFromPriorReport=identity,
                      rawIdentityReverifiedThisRun=False)
        logs.append(result)
    result = {'sourceSHA': subprocess.check_output(['git', 'rev-parse', 'HEAD'], text=True).strip(),
              'python': platform.python_version(), 'inputEvidenceSHA256': provenance,
              'readinessManifestSHA256': manifest_digest,
              'inputParserSourceSHA': report['sourceSHA'],
              'datasetKind': 'DERIVED_QA_FROM_COMMITTED_MEASURED_PARSER_OUTPUT',
              'status': 'BLOCKED', 'fittingAuthorized': False,
              'hardware': {'dataset': manifest['datasetRadioFamily'], 'target': manifest['targetRadioFamily'],
                           'crossHardwareCalibrationAuthorized': False},
              'approvalBlockers': ['time synchronization semantics and clock-map validation',
                  'parser anomaly disposition', 'segment and GPS-age policy acceptance',
                  'modem/firmware and RAD local/remote field semantics',
                  'antenna geometry/orientation/height datum', 'reviewed calibration/holdout',
                  'cross-hardware calibration evidence', 'independent review and owner decision'],
              'logs': logs}
    if provenance != {f.name: sha256(f) for f in inputs} or manifest_digest != sha256(manifest_path):
        raise RuntimeError('Input changed during diagnostic')
    args.out.mkdir(parents=True)
    (args.out / 'diagnostic.json').write_text(json.dumps(result, indent=2) + '\n', encoding='utf-8')
    summary = {k: v for k, v in result.items() if k != 'logs'}
    summary['logs'] = [{**{k: v for k, v in log.items() if k != 'rows'},
                        'pairCount': len(log['rows']),
                        'rejectionReasonCounts': dict(Counter(reason for row in log['rows']
                                                              for reason in row['rejectionReasons']))}
                       for log in logs]
    summary['detailedDiagnosticSHA256'] = sha256(args.out / 'diagnostic.json')
    (args.out / 'summary.json').write_text(json.dumps(summary, indent=2) + '\n', encoding='utf-8')
    print('BLOCKED: diagnostic executed; candidate masks are not approved measurements')
    return 2


if __name__ == '__main__':
    raise SystemExit(main())
