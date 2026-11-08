"""Read-only independent arithmetic audit of the frozen Week06 v1 export.

Standard library only; not a general measured-data fitting tool. CSV rounding
uses 1e-9 dB/m absolute tolerance. No input file is modified.
"""
import argparse
import csv
import json
import math
import re
from pathlib import Path


def require(condition, message):
    if not condition:
        raise ValueError(message)


def close(actual, expected):
    value = float(actual)
    require(math.isfinite(value) and abs(value - expected) <= 1e-9,
            f"numeric mismatch: {actual} vs {expected}")


def audit_rows(samples, metrics, metadata):
    require(metadata.get('schemaVersion') == 1, 'schema version')
    require(metadata.get('designRef') == 'week06-frozen-time-blocks-v1', 'design')
    require(re.fullmatch(r'[0-9a-f]{40}', metadata.get('testedSourceSHA', '')) is not None,
            'source identity')
    for key, expected in {'inputProvenance': 'ASSUMED', 'parameterProvenance': 'FITTED',
                          'outputProvenance': 'DERIVED', 'independence': 'NOT_ESTABLISHED',
                          'modelApproval': 'PENDING', 'week6': 'ACTIVE/PENDING'}.items():
        require(metadata.get(key) == expected, f'metadata {key}')
    require(metadata.get('fittingAuthorized') is False, 'measured authorization')
    require(type(metadata.get('approvedMeasurements')) is int and
            metadata['approvedMeasurements'] == 0, 'measurement admission')
    require(len(samples) == 120 and len(metrics) == 24, 'row counts')
    expected_ids = set()
    checked_metrics = set()
    for link, frequency in [('telemetry900', 900e6), ('video5735', 5735e6)]:
        for case in ['fspl-truth', 'close-in-truth', 'holdout-shift']:
            identity = f'week06-v1-{link}-{case}'
            expected_ids.add(identity)
            rows = [r for r in samples if r['datasetId'] == identity]
            require(len(rows) == 20, 'dataset count')
            by_time = {}
            for row in rows:
                t = int(row['time_s'])
                require(0 <= t < 20 and t not in by_time, 'duplicate/out-of-range time')
                require(row['sampleId'] == str(t) and row['linkId'] == link, 'sample/link identity')
                role, block = ('CALIBRATION', 'cal-0') if t < 6 else (
                    ('GUARD', 'guard-0') if t < 8 else (
                        ('HOLDOUT', 'hold-0') if t < 18 else ('EXCLUDED', 'excluded-0')))
                require(row['role'] == role and row['blockId'] == block, 'frozen partition')
                n = 2 if case == 'fspl-truth' else 3
                distance = 100 * 10 ** (t / 20)
                intercept = 20 * math.log10(4 * math.pi * 10 * frequency / 299792458)
                x = 10 * math.log10(distance / 10)
                observation = intercept + n*x + (6 if case == 'holdout-shift' and role == 'HOLDOUT' else 0)
                close(row['distance_m'], distance)
                close(row['observed_dB'], observation)
                close(row['fittedPrediction_dB'], intercept + n*x)
                close(row['fsplPrediction_dB'], 20*math.log10(4*math.pi*distance*frequency/299792458))
                by_time[t] = row
            for model, column in [('fitted', 'fittedPrediction_dB'), ('fspl', 'fsplPrediction_dB')]:
                for part, times in [('calibration', range(6)), ('holdout', range(8, 18))]:
                    found = [r for r in metrics if r['datasetId'] == identity and
                             r['model'] == model and r['partition'] == part]
                    require(len(found) == 1, 'missing/duplicate metric')
                    m = found[0]
                    require(m['linkId'] == link, 'metric link')
                    close(m['generatingExponent'], n); close(m['fittedExponent'], n)
                    close(m['count'], len(times))
                    errors = [float(by_time[t][column])-float(by_time[t]['observed_dB']) for t in times]
                    close(m['rmse_dB'], math.sqrt(math.fsum(e*e for e in errors)/len(errors)))
                    close(m['mae_dB'], math.fsum(abs(e) for e in errors)/len(errors))
                    close(m['bias_dB'], math.fsum(errors)/len(errors))
                    checked_metrics.add((identity, model, part))
    require({r['datasetId'] for r in samples} == expected_ids, 'unexpected dataset')
    return {'status': 'SYNTHETIC_ARITHMETIC_VERIFIED', 'samples': len(samples),
            'metrics': len(checked_metrics), 'sourceSHA': metadata['testedSourceSHA'],
            'humanReview': 'PENDING', 'fittingAuthorized': False}


def audit(directory):
    directory = Path(directory)
    def read(name):
        with (directory/name).open(newline='', encoding='utf-8') as stream:
            return list(csv.DictReader(stream))
    return audit_rows(read('samples.csv'), read('metrics.csv'),
                      json.loads((directory/'experiment.json').read_text(encoding='utf-8')))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path)
    args = parser.parse_args()
    print(json.dumps(audit(args.directory), indent=2))
