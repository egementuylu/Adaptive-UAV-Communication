"""Independent arithmetic audit of stress-study exports, not hardware validation."""
import csv
import json
import math
import sys
from pathlib import Path
from week06_export_audit import require


def near(a, b):
    a = float(a)
    require(math.isfinite(a) and math.isclose(a, b, rel_tol=1e-9, abs_tol=1e-8),
            f'mismatch {a} vs {b}')


def check_run(rows, run):
    require(len(rows) == 48, 'sample count')
    ordered = sorted(rows, key=lambda r: int(r['time_s']))
    require([int(r['time_s']) for r in ordered] == list(range(48)), 'time identity')
    f = {'telemetry900': 900e6, 'video5735': 5735e6}[run['linkId']]
    intercept = 20*math.log10(4*math.pi*10*f/299792458)
    for t, row in enumerate(ordered):
        role, block = ('CALIBRATION', 'cal') if t < 16 else (
            ('GUARD', 'guard') if t < 20 else (
                ('HOLDOUT', 'hold') if t < 44 else ('EXCLUDED', 'excluded')))
        require(row['role'] == role and row['blockId'] == block, 'partition')
        require(math.isfinite(float(row['observed_dB'])), 'observation')
        d = float(row['distance_m']); require(math.isfinite(d) and d >= 10, 'distance')
        near(row['fsplPrediction_dB'], 20*math.log10(4*math.pi*d*f/299792458))
    x = [10*math.log10(float(r['distance_m'])/10) for r in ordered]
    y = [float(r['observed_dB'])-intercept for r in ordered]
    n = math.fsum(x[i]*y[i] for i in range(16))/math.fsum(v*v for v in x[:16])
    near(run['slopeSensitivity_per_dB'], 1/math.sqrt(math.fsum(v*v for v in x[:16])))
    near(run['maxCalibrationDistance_m'], max(float(r['distance_m']) for r in ordered[:16]))
    near(run['maxHoldoutDistance_m'], max(float(r['distance_m']) for r in ordered[20:44]))
    def metric(column, indices, fn):
        e = [float(ordered[i][column])-float(ordered[i]['observed_dB']) for i in indices]
        return fn(e)
    rmse = lambda e: math.sqrt(math.fsum(v*v for v in e)/len(e))
    near(run['fsplHoldoutRMSE_dB'], metric('fsplPrediction_dB', range(20,44), rmse))
    if n <= 0:
        require(run['status'] == 'REJECTED_NONPOSITIVE_EXPONENT', 'failure retention')
        for key in ['exponent','calibrationRMSE_dB','holdoutRMSE_dB','holdoutMAE_dB','holdoutBias_dB']:
            require(math.isnan(float(run[key])), 'rejected metric must be NaN')
        require(all(math.isnan(float(r['fittedPrediction_dB'])) for r in ordered), 'rejected prediction')
        return
    require(run['status'] == 'FIT_OK', 'successful status')
    near(run['exponent'], n)
    for i, row in enumerate(ordered): near(row['fittedPrediction_dB'], intercept+n*x[i])
    near(run['calibrationRMSE_dB'], metric('fittedPrediction_dB', range(16), rmse))
    near(run['holdoutRMSE_dB'], metric('fittedPrediction_dB', range(20,44), rmse))
    near(run['holdoutMAE_dB'], metric('fittedPrediction_dB', range(20,44), lambda e: math.fsum(map(abs,e))/len(e)))
    near(run['holdoutBias_dB'], metric('fittedPrediction_dB', range(20,44), lambda e: math.fsum(e)/len(e)))


def audit(directory):
    p = Path(directory)
    def read(name):
        with (p/name).open(newline='', encoding='utf-8') as f: return list(csv.DictReader(f))
    samples, runs = read('samples.csv'), read('metrics.csv')
    require(len(samples) == 13440 and len(runs) == 280, 'design counts')
    cases = ['clean','iid-noise','correlated-noise','intercept-offset',
             'narrow-calibration','holdout-shift','calibration-outlier']
    expected = {f'week06-robustness-v1-{link}-{case}-{seed:02d}'
                for link in ['telemetry900','video5735'] for case in cases for seed in range(1,21)}
    require({r['datasetId'] for r in runs} == expected, 'run identities')
    grouped = {key: [] for key in expected}
    for row in samples:
        require(row['datasetId'] in grouped, 'unexpected sample identity')
        grouped[row['datasetId']].append(row)
    for run in runs:
        expected_id = f"week06-robustness-v1-{run['linkId']}-{run['caseId']}-{int(run['seed']):02d}"
        require(run['datasetId'] == expected_id, 'run label')
        check_run(grouped[run['datasetId']], run)
    return {'status':'ARITHMETIC_VERIFIED','runs':len(runs),'samples':len(samples),
            'rejectedRuns':sum(r['status'] != 'FIT_OK' for r in runs),
            'scope':'Same AI author; independent implementation, not human or hardware review'}


if __name__ == '__main__':
    print(json.dumps(audit(sys.argv[1]), indent=2))
