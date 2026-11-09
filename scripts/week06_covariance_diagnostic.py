"""ASSUMED AR(1) covariance diagnostics; not a measured confidence interval."""
import csv
import json
import math
import sys
from pathlib import Path
from week06_design import load,indices


def quadratic(weights,rho):
    return math.fsum(a*b*rho**abs(i-j) for i,a in enumerate(weights) for j,b in enumerate(weights))


def analyze(directory):
    p=Path(directory); d=load(p,True); total,cal,hold=indices(d); sigma=d['noiseSigma_dB']; rho=d['correlationCoefficient']
    with (p/'samples.csv').open(newline='') as f: samples=list(csv.DictReader(f))
    with (p/'metrics.csv').open(newline='') as f: runs=list(csv.DictReader(f))
    output=[]
    for case in ['correlated-noise','narrow-calibration']:
        run=next(r for r in runs if r['caseId']==case and r['linkId']==d['linkIds'][0])
        rows=sorted((a for a in samples if a['datasetId']==run['datasetId']),key=lambda a:int(a['time_s']))
        x=[10*math.log10(float(a['distance_m'])/d['referenceDistance_m']) for a in rows]
        xc=[x[i] for i in cal]; mx=math.fsum(xc)/len(cal); ss=math.fsum((v-mx)**2 for v in xc)
        for model in ['fixed','floating']:
            record=dict(geometry=case,model=model)
            for corr,label in [(0,'iid'),(rho,'assumedAR')]:
                prediction=[]; residual=[]
                for h in hold:
                    w=[0.0]*total
                    for i in cal:
                        w[i]=x[h]*x[i]/math.fsum(v*v for v in xc) if model=='fixed' else 1/len(cal)+(x[h]-mx)*(x[i]-mx)/ss
                    prediction.append(sigma*math.sqrt(max(0,quadratic(w,corr))))
                    w[h]-=1
                    residual.append(sigma*math.sqrt(max(0,quadratic(w,corr))))
                record[label+'PredictionMaxStd_dB']=max(prediction)
                record[label+'ResidualMaxStd_dB']=max(residual)
            output.append(record)
    lag=hold[0]-cal[-1]
    return dict(assumption='sigma^2*rho^abs(i-j), stationary zero-mean AR(1), NOT MEASURED',
                rho=rho,sigma_dB=sigma,firstHoldoutLag=lag,firstHoldoutCorrelation=rho**lag,
                efoldingSamples=-1/math.log(rho),rows=output,
                residualFormula='v^T Sigma v with calibration weights and -1 at held-out index; includes cross covariance',
                note='AR columns for narrow geometry are counterfactual sensitivity only; that generator uses IID noise')


if __name__=='__main__': print(json.dumps(analyze(sys.argv[1]),indent=2))
