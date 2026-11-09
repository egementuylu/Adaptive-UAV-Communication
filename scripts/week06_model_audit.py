"""Read-only arithmetic check of fixed/floating model exports."""
import csv
import json
import math
import sys
from pathlib import Path
from week06_design import legacy, load, indices, labels
from week06_robustness_audit import near
from week06_export_audit import require


def check(rows, r, design=None):
    design=legacy(True) if design is None else design
    total,cal,hold=indices(design); count=len(cal); d0=design["referenceDistance_m"]
    require(len(rows)==total, 'sample count')
    rows=sorted(rows,key=lambda a:int(a['time_s']))
    require([int(a['time_s']) for a in rows]==list(range(total)), 'sample identity')
    for a,(role,block) in zip(rows,labels(design)):
        require(a['role']==role and a['blockId']==block, 'partition')
    x=[10*math.log10(float(a['distance_m'])/d0) for a in rows]
    y=[float(a['observed_dB']) for a in rows]
    require(all(math.isfinite(v) for v in x+y), 'finite inputs')
    f=dict(zip(design['linkIds'],design['frequencies_Hz']))[r['linkId']]
    b=20*math.log10(4*math.pi*d0*f/299792458)
    mx=math.fsum([x[i] for i in cal])/count; my=math.fsum([y[i] for i in cal])/count
    centered=[v-mx for v in [x[i] for i in cal]]; ss=math.fsum(v*v for v in centered)
    require(ss>0, 'calibration rank')
    nf=math.fsum(centered[i]*(y[i]-my) for i in cal)/ss
    af=my-nf*mx
    nc=math.fsum(x[i]*(y[i]-b) for i in cal)/math.fsum(v*v for v in [x[i] for i in cal])
    if 'fixedUnconstrainedExponent' in r:
        near(r['fixedUnconstrainedExponent'],nc); near(r['floatingUnconstrainedExponent'],nf)
        near(r['floatingUnconstrainedOffset_dB'],af-b)
        norm=math.sqrt(math.fsum(x[i]**2 for i in cal))
        near(r['fixedSlopeSensitivity'],1/norm)
        near(r['floatingSlopeSensitivity'],1/math.sqrt(ss))
        near(r['fixedMaxHoldoutSensitivity'],max(abs(x[i]) for i in hold)/norm)
        near(r['floatingDiagnosticMaxHoldoutSensitivity'],max(math.sqrt(1/count+(x[i]-mx)**2/ss) for i in hold))
        for i,a in enumerate(rows):
            near(a['fixedDiagnosticPrediction_dB'],b+nc*x[i])
            near(a['floatingDiagnosticPrediction_dB'],af+nf*x[i])
    for prefix,n,alpha,column in [('fixed',nc,b,'fittedPrediction_dB'),('floating',nf,af,'floatingPrediction_dB')]:
        if n<=0:
            require(r[prefix+'Status']!='FIT_OK','retained rejection')
            for key in ['Exponent','CalRMSE_dB','HoldoutRMSE_dB']:
                require(math.isnan(float(r[prefix+key])), 'failed metric')
            require(all(math.isnan(float(a[column])) for a in rows), 'failed predictions')
            continue
        require(r[prefix+'Status']=='FIT_OK','success status'); near(r[prefix+'Exponent'],n)
        for i,a in enumerate(rows): near(a[column],alpha+n*x[i])
        for name,idx in [('Cal',cal),('Holdout',hold)]:
            e=[float(rows[i][column])-y[i] for i in idx]
            near(r[prefix+name+'RMSE_dB'],math.sqrt(math.fsum(v*v for v in e)/len(e)))
        if prefix=='floating':
            near(r['floatingOffset_dB'],alpha-b)
            near(r['floatingHoldoutBias_dB'],math.fsum(float(rows[i][column])-y[i] for i in hold)/len(hold))
            near(r['floatingMaxHoldoutSensitivity'],max(math.sqrt(1/count+(v-mx)**2/ss) for v in [x[i] for i in hold]))
    e=[float(a['fsplPrediction_dB'])-float(a['observed_dB']) for a in [rows[i] for i in hold]]
    near(r['fsplHoldoutRMSE_dB'],math.sqrt(math.fsum(v*v for v in e)/len(hold)))


def audit(directory):
    p=Path(directory); design=load(p,True); total,_,_=indices(design)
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
            require('fixedUnconstrainedExponent' in run,'v2 diagnostics required')
        check(grouped[run['datasetId']],run,design)
    return dict(status='ARITHMETIC_VERIFIED',runs=len(runs),samples=len(samples),fixedRejected=sum(a['fixedStatus']!='FIT_OK' for a in runs),floatingRejected=sum(a['floatingStatus']!='FIT_OK' for a in runs),scope='Independent arithmetic by same AI author, not human approval')


if __name__=='__main__': print(json.dumps(audit(sys.argv[1]),indent=2))
