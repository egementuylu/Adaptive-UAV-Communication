"""Read-only arithmetic check of fixed/floating model exports."""
import csv
import json
import math
import sys
from pathlib import Path
from week06_robustness_audit import near
from week06_export_audit import require


def check(rows, r):
    require(len(rows)==48, 'sample count')
    rows=sorted(rows,key=lambda a:int(a['time_s']))
    require([int(a['time_s']) for a in rows]==list(range(48)), 'sample identity')
    for i,a in enumerate(rows):
        role,block=('CALIBRATION','cal') if i<16 else (('GUARD','guard') if i<20 else (('HOLDOUT','hold') if i<44 else ('EXCLUDED','excluded')))
        require(a['role']==role and a['blockId']==block, 'partition')
    x=[10*math.log10(float(a['distance_m'])/10) for a in rows]
    y=[float(a['observed_dB']) for a in rows]
    require(all(math.isfinite(v) for v in x+y), 'finite inputs')
    f={'telemetry900':900e6,'video5735':5735e6}[r['linkId']]
    b=20*math.log10(4*math.pi*10*f/299792458)
    mx=math.fsum(x[:16])/16; my=math.fsum(y[:16])/16
    centered=[v-mx for v in x[:16]]; ss=math.fsum(v*v for v in centered)
    require(ss>0, 'calibration rank')
    nf=math.fsum(centered[i]*(y[i]-my) for i in range(16))/ss
    af=my-nf*mx
    nc=math.fsum(x[i]*(y[i]-b) for i in range(16))/math.fsum(v*v for v in x[:16])
    for prefix,n,alpha,column in [('fixed',nc,b,'fittedPrediction_dB'),('floating',nf,af,'floatingPrediction_dB')]:
        if n<=0:
            require(r[prefix+'Status']!='FIT_OK','retained rejection')
            for key in ['Exponent','CalRMSE_dB','HoldoutRMSE_dB']:
                require(math.isnan(float(r[prefix+key])), 'failed metric')
            require(all(math.isnan(float(a[column])) for a in rows), 'failed predictions')
            continue
        require(r[prefix+'Status']=='FIT_OK','success status'); near(r[prefix+'Exponent'],n)
        for i,a in enumerate(rows): near(a[column],alpha+n*x[i])
        for name,idx in [('Cal',range(16)),('Holdout',range(20,44))]:
            e=[float(rows[i][column])-y[i] for i in idx]
            near(r[prefix+name+'RMSE_dB'],math.sqrt(math.fsum(v*v for v in e)/len(e)))
        if prefix=='floating':
            near(r['floatingOffset_dB'],alpha-b)
            near(r['floatingHoldoutBias_dB'],math.fsum(float(rows[i][column])-y[i] for i in range(20,44))/24)
            near(r['floatingMaxHoldoutSensitivity'],max(math.sqrt(1/16+(v-mx)**2/ss) for v in x[20:44]))
    e=[float(a['fsplPrediction_dB'])-float(a['observed_dB']) for a in rows[20:44]]
    near(r['fsplHoldoutRMSE_dB'],math.sqrt(math.fsum(v*v for v in e)/24))


def audit(directory):
    p=Path(directory)
    def read(name):
        with (p/name).open(newline='') as f: return list(csv.DictReader(f))
    samples,runs=read('samples.csv'),read('metrics.csv')
    require(len(samples)==13440 and len(runs)==280,'cohort counts')
    require(len({r['datasetId'] for r in runs})==280,'duplicate runs')
    grouped={r['datasetId']:[] for r in runs}
    for a in samples: grouped[a['datasetId']].append(a)
    for r in runs:
        require(101<=int(r['seed'])<=120,'fresh seed cohort')
        check(grouped[r['datasetId']],r)
    return dict(status='ARITHMETIC_VERIFIED',runs=280,samples=13440,
                fixedRejected=sum(r['fixedStatus']!='FIT_OK' for r in runs),
                floatingRejected=sum(r['floatingStatus']!='FIT_OK' for r in runs),
                scope='Same AI author; does not audit RNG or provide human/hardware acceptance')


if __name__=='__main__': print(json.dumps(audit(sys.argv[1]),indent=2))
