"""Independent arithmetic audit of stress-study exports, not hardware validation."""
import csv
import json
import math
import sys
from pathlib import Path
from week06_design import legacy, load, indices, labels
from week06_export_audit import require


def near(a, b):
    a = float(a)
    require(math.isfinite(a) and math.isclose(a, b, rel_tol=1e-9, abs_tol=1e-8),
            f'mismatch {a} vs {b}')


def check_run(rows, run, design=None):
    design=legacy(False) if design is None else design
    total,cal,hold=indices(design); count=len(cal); d0=design["referenceDistance_m"]
    require(len(rows) == total, 'sample count')
    ordered = sorted(rows, key=lambda r: int(r['time_s']))
    require([int(r['time_s']) for r in ordered] == list(range(total)), 'time identity')
    f = dict(zip(design['linkIds'],design['frequencies_Hz']))[run['linkId']]
    intercept = 20*math.log10(4*math.pi*d0*f/299792458)
    for row,(role,block) in zip(ordered,labels(design)):
        require(row['role'] == role and row['blockId'] == block, 'partition')
        require(math.isfinite(float(row['observed_dB'])), 'observation')
        d = float(row['distance_m']); require(math.isfinite(d) and d >= d0, 'distance')
        near(row['fsplPrediction_dB'], 20*math.log10(4*math.pi*d*f/299792458))
    x = [10*math.log10(float(r['distance_m'])/d0) for r in ordered]
    y = [float(r['observed_dB'])-intercept for r in ordered]
    n = math.fsum(x[i]*y[i] for i in cal)/math.fsum(v*v for v in [x[i] for i in cal])
    near(run['slopeSensitivity_per_dB'], 1/math.sqrt(math.fsum(v*v for v in [x[i] for i in cal])))
    near(run['maxCalibrationDistance_m'], max(float(r['distance_m']) for r in [ordered[i] for i in cal]))
    near(run['maxHoldoutDistance_m'], max(float(r['distance_m']) for r in [ordered[i] for i in hold]))
    def metric(column, indices, fn):
        e = [float(ordered[i][column])-float(ordered[i]['observed_dB']) for i in indices]
        return fn(e)
    rmse = lambda e: math.sqrt(math.fsum(v*v for v in e)/len(e))
    near(run['fsplHoldoutRMSE_dB'], metric('fsplPrediction_dB', hold, rmse))
    if 'unconstrainedExponent' in run:
        near(run['unconstrainedExponent'],n)
        near(run['maxHoldoutSensitivity'],max(abs(x[i]) for i in hold)/math.sqrt(math.fsum(x[i]**2 for i in cal)))
        for i,row in enumerate(ordered): near(row['fixedDiagnosticPrediction_dB'],intercept+n*x[i])
    if n <= 0:
        require(run['status'] == 'REJECTED_NONPOSITIVE_EXPONENT', 'failure retention')
        for key in ['exponent','calibrationRMSE_dB','holdoutRMSE_dB','holdoutMAE_dB','holdoutBias_dB']:
            require(math.isnan(float(run[key])), 'rejected metric must be NaN')
        require(all(math.isnan(float(r['fittedPrediction_dB'])) for r in ordered), 'rejected prediction')
        return
    require(run['status'] == 'FIT_OK', 'successful status')
    near(run['exponent'], n)
    for i, row in enumerate(ordered): near(row['fittedPrediction_dB'], intercept+n*x[i])
    near(run['calibrationRMSE_dB'], metric('fittedPrediction_dB', cal, rmse))
    near(run['holdoutRMSE_dB'], metric('fittedPrediction_dB', hold, rmse))
    near(run['holdoutMAE_dB'], metric('fittedPrediction_dB', hold, lambda e: math.fsum(map(abs,e))/len(e)))
    near(run['holdoutBias_dB'], metric('fittedPrediction_dB', hold, lambda e: math.fsum(e)/len(e)))


def audit(directory):
    p=Path(directory); design=load(p,False); total,_,_=indices(design)
    def read(name):
        with (p/name).open(newline='',encoding='utf-8') as f: return list(csv.DictReader(f))
    samples,runs=read('samples.csv'),read('metrics.csv')
    expected={f"{design['designId']}-{link}-{case}-{seed:02d}" for link in design['linkIds'] for case in design['cases'] for seed in design['seeds']}
    require(len(runs)==len(expected) and len(samples)==total*len(expected),'design counts')
    require({a['datasetId'] for a in runs}==expected,'run identities')
    grouped={key:[] for key in expected}
    for a in samples:
        require(a['datasetId'] in grouped,'unexpected sample'); grouped[a['datasetId']].append(a)
    for run in runs:
        identity=f"{design['designId']}-{run['linkId']}-{run['caseId']}-{int(run['seed']):02d}"
        require(identity==run['datasetId'],'run label')
        if (p/'experiment.json').exists() and json.loads((p/'experiment.json').read_text())['schemaVersion']==2:
            require('unconstrainedExponent' in run,'v2 diagnostics required')
        check_run(grouped[run['datasetId']],run,design)
    return dict(status='ARITHMETIC_VERIFIED',runs=len(runs),samples=len(samples),rejectedRuns=sum(a['status']!='FIT_OK' for a in runs),scope='Independent arithmetic by same AI author, not human approval')


if __name__ == '__main__':
    print(json.dumps(audit(sys.argv[1]), indent=2))
