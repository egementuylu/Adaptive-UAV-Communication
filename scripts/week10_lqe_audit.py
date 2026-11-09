"""W10 frozen synthetic replay. Closed-form EWMA history,not MATLAB calls."""
import csv
import functools
import json
import math
import pathlib
import re
import sys
from week09_baseline_audit import read,require

OBS='caseID,link,originalSampleIndex,intervalStart_s,metricTime_s,arrivalTime_s,signalProxy_dB,deliveredCount,sentCount'.split(',')
DEC=('caseID,link,method,decisionTime_s,hasReception,latestObservationIndex,latestArrivalTime_s,receiveAge_s,'
     'signalMetricTime_s,deliveryMetricTime_s,signalAge_s,deliveryAge_s,signalValid,deliveryValid,rawSignalProxy_dB,'
     'rawDeliveryFraction,filteredSignalProxy_dB,filteredDeliveryFraction,rawSignalNorm,rawDeliveryNorm,'
     'filteredSignalNorm,filteredDeliveryNorm,coverage,availability,compositeLowerBound,score,state,candidateState,'
     'candidateSince_s,filterUpdateCount').split(',')
SUMMARY=('caseID,link,method,totalRows,usableRows,unknownRows,goodRows,marginalRows,badRows,coverageMean,'
         'usableScoreMean,usableScoreMin,qualityTransitionCount,availabilityTransitionCount,filterUpdateCount,'
         'degradeLatency_s,recoveryLatency_s,degradeCensored,recoveryCensored').split(',')
CASES=('healthy','degrade_recover','missing','gap','jitter')
LINKS=('telemetry','video'); METHODS=('instant','filtered','hysteresis'); NAN=float('nan')

def observations():
    rows=[]
    for name in CASES:
        for link in LINKS:
            for i in range(1,31):
                if name=='gap' and 11<=i<=15: continue
                sig=20.; delivered=100.; arrival=i+(.1 if link=='telemetry' else .2)
                if name=='degrade_recover' and 9<=i<=17: sig=-10.; delivered=50.
                if name=='missing' and 11<=i<=16: sig=NAN
                if name=='jitter':
                    sig=14. if i%2 else 18.; delivered=90. if i%2 else 100.
                    arrival=i+(.1 if link=='telemetry' else .15)+.1*(i%3)
                rows.append(dict(zip(OBS,[name,link,i,i-1,float(i),arrival,sig,delivered,100.])))
    return rows

def history_value(points,tau):
    if not points: return NAN,NAN,NAN
    # Last reset segment,then direct exponential-weight expansion.
    start=0
    for i in range(1,len(points)):
        if points[i][0]-points[i-1][0]>3: start=i
    segment=points[start:]; end=segment[-1][0]
    terms=[segment[0][1]*math.exp(-(end-segment[0][0])/tau)]
    for previous,current in zip(segment,segment[1:]):
        t,x=current; terms.append(x*(-math.expm1(-(t-previous[0])/tau))*math.exp(-(end-t)/tau))
    return segment[-1][0],segment[-1][1],math.fsum(terms)

def norm(x,j):
    if math.isnan(x): return NAN
    lo,hi=(-10,30) if j==0 else (.7,1)
    return max(0.,min(1.,(x-lo)/(hi-lo)))

def classify(score):
    return 'BAD' if score<=.35 else 'GOOD' if score>=.75 else 'MARGINAL'

def step(memory,score,t):
    state,candidate,since=memory
    if state=='UNKNOWN': state='BAD' if score<=.35 else 'MARGINAL'; candidate='NONE'; since=NAN
    target='NONE'
    if score<=.35: state='BAD'
    elif state=='GOOD' and score<.65: state='MARGINAL'
    elif state=='BAD' and score>=.45: target='MARGINAL'
    elif state=='MARGINAL' and score>=.75: target='GOOD'
    if target=='NONE': candidate='NONE'; since=NAN
    elif target!=candidate: candidate=target; since=t
    elif t-since>=2: state=target; candidate='NONE'; since=NAN
    return state,candidate,since

def snapshot(points,d,last):
    info=[history_value(points[j],tau) for j,tau in enumerate([2.,1.])]
    epochs=[x[0] for x in info]; ages=[d-t for t in epochs]
    valid=[math.isfinite(t) and age<=2 for t,age in zip(epochs,ages)]
    raw=[x[1] if valid[j] else NAN for j,x in enumerate(info)]
    filt=[x[2] if valid[j] else NAN for j,x in enumerate(info)]
    rn=[norm(x,j) for j,x in enumerate(raw)]; fn=[norm(x,j) for j,x in enumerate(filt)]
    coverage=sum(w for w,v in zip([.6,.4],valid) if v)
    rb=sum(w*x for w,x,v in zip([.6,.4],rn,valid) if v) if any(valid) else NAN
    fb=sum(w*x for w,x,v in zip([.6,.4],fn,valid) if v) if any(valid) else NAN
    available='STALE' if d-last>1.5 else 'VALID' if all(valid) else 'PARTIAL'
    return epochs,ages,valid,raw,filt,rn,fn,coverage,rb,fb,available

@functools.lru_cache(maxsize=1)
def expected():
    obs=observations(); result=[]
    for name in CASES:
        for link in LINKS:
            samples=[r for r in obs if r['caseID']==name and r['link']==link]
            points=[[],[]]; events=[]; memory=('UNKNOWN','NONE',NAN); deadline=-math.inf; count=0
            for row in samples:
                t=row['metricTime_s']; a=row['arrivalTime_s']
                if a>deadline: memory=('UNKNOWN','NONE',NAN)
                for j,value in enumerate([row['signalProxy_dB'],row['deliveredCount']/row['sentCount']]):
                    if math.isfinite(value): points[j].append((t,value)); count+=1
                e=snapshot(points,a,a)
                if e[-1]=='VALID':
                    memory=step(memory,e[-2],a); deadline=min(a+1.5,*[epoch+2 for epoch in e[0]])
                else: memory=('UNKNOWN','NONE',NAN); deadline=-math.inf
                # Copy all metric histories:queries must not mutate event state.
                events.append((a,[list(p) for p in points],memory,count))
            for method in METHODS:
                for k in range(125):
                    d=k/4; used=[e for e in events if e[0]<=d]
                    row=dict.fromkeys(DEC,NAN); row.update(caseID=name,link=link,method=method,decisionTime_s=d,
                        hasReception=0,latestObservationIndex=0,signalValid=0,deliveryValid=0,coverage=0,
                        availability='UNAVAILABLE',state='UNKNOWN',candidateState='NONE',filterUpdateCount=0)
                    if used:
                        a,points,memory,count=used[-1]
                        epochs,ages,valid,raw,filt,rn,fn,coverage,rb,fb,availability=snapshot(points,d,a)
                        usable=availability=='VALID'; instant=method=='instant'
                        row.update(hasReception=1,latestObservationIndex=len(used),latestArrivalTime_s=a,receiveAge_s=d-a,
                            signalMetricTime_s=epochs[0],deliveryMetricTime_s=epochs[1],signalAge_s=ages[0],deliveryAge_s=ages[1],
                            signalValid=int(valid[0]),deliveryValid=int(valid[1]),rawSignalProxy_dB=raw[0],rawDeliveryFraction=raw[1],
                            filteredSignalProxy_dB=NAN if instant else filt[0],filteredDeliveryFraction=NAN if instant else filt[1],
                            rawSignalNorm=rn[0],rawDeliveryNorm=rn[1],filteredSignalNorm=NAN if instant else fn[0],
                            filteredDeliveryNorm=NAN if instant else fn[1],coverage=coverage,availability=availability,
                            compositeLowerBound=rb if instant else fb,score=(rb if instant else fb) if usable else NAN,
                            filterUpdateCount=0 if instant else count)
                        if usable:
                            row['state']=memory[0] if method=='hysteresis' else classify(row['score'])
                            if method=='hysteresis': row['candidateState']=memory[1]; row['candidateSince_s']=memory[2]
                    result.append(row)
    return obs,result

def compare(actual,wanted,keys):
    require(len(actual)==len(wanted),'Wrong row count')
    key=lambda r:tuple(r[k] if k in ('caseID','link','method') else float(r[k]) for k in keys)
    lookup={key(r):r for r in actual}; require(len(lookup)==len(actual),'Duplicate identity')
    exact={'hasReception','latestObservationIndex','signalValid','deliveryValid','filterUpdateCount','originalSampleIndex',
           'deliveredCount','sentCount','totalRows','usableRows','unknownRows','goodRows','marginalRows','badRows',
           'qualityTransitionCount','availabilityTransitionCount','degradeCensored','recoveryCensored'}
    for e in wanted:
        require(key(e) in lookup,'Missing identity'); got=lookup[key(e)]
        for f,value in e.items():
            if isinstance(value,str): require(got[f]==value,'Wrong '+f); continue
            x=float(got[f]); tol=0 if f in exact else 1e-10
            require(math.isnan(x) if math.isnan(value) else math.isfinite(x) and abs(x-value)<=tol,
                    f'{key(e)} {f}: {x} != {value}')

def summaries(rows):
    output=[]
    for name in CASES:
        for link in LINKS:
            for method in METHODS:
                g=[r for r in rows if r['caseID']==name and r['link']==link and r['method']==method]
                g=sorted(g,key=lambda r:float(r['decisionTime_s'])); usable=[r for r in g if r['availability']=='VALID']
                scores=[float(r['score']) for r in usable]; states=[r['state'] for r in g]
                quality=sum(x!='UNKNOWN' and y!='UNKNOWN' and x!=y for x,y in zip(states,states[1:]))
                avail=sum((x=='UNKNOWN')!=(y=='UNKNOWN') for x,y in zip(states,states[1:]))
                latencies=[NAN,NAN]; censored=[0,0]
                if name=='degrade_recover':
                    for j,(i,state) in enumerate([(9,'BAD'),(18,'GOOD')]):
                        origin=i+(.1 if link=='telemetry' else .2)
                        hits=[float(r['decisionTime_s']) for r in g if float(r['decisionTime_s'])>=origin and r['state']==state]
                        latencies[j]=hits[0]-origin if hits else NAN; censored[j]=int(not hits)
                values=[name,link,method,len(g),len(usable),states.count('UNKNOWN'),states.count('GOOD'),
                        states.count('MARGINAL'),states.count('BAD'),math.fsum(float(r['coverage']) for r in g)/len(g),
                        math.fsum(scores)/len(scores) if scores else NAN,min(scores) if scores else NAN,
                        quality,avail,float(g[-1]['filterUpdateCount']),*latencies,*censored]
                output.append(dict(zip(SUMMARY,values)))
    return output

def audit(folder,write_summary=False):
    folder=pathlib.Path(folder); m=json.loads((folder/'experiment.json').read_text())
    require(m.get('schemaVersion')==1 and m.get('designID')=='W10-TRANSPARENT-LQE-V1','Wrong design')
    require(all(isinstance(m.get(k),str) and re.fullmatch('[a-f0-9]{40}',m[k]) for k in ('sourceSHA','sourceTree')),'Bad source')
    require(m.get('inputProvenance')=='ASSUMED' and m.get('outputProvenance')=='DERIVED' and
            m.get('fittingAuthorized') is False and type(m.get('approvedMeasurements')) is int and
            m['approvedMeasurements']==0 and m.get('hardwareApplicability')=='NOT_ESTABLISHED','Forged admission')
    require(m.get('observationRows')==290 and m.get('decisionRows')==3750,'Wrong metadata count')
    obs,expected_rows=expected(); compare(read(folder/'observations.csv',OBS),obs,('caseID','link','originalSampleIndex'))
    actual=read(folder/'decision.csv',DEC); compare(actual,expected_rows,('caseID','link','method','decisionTime_s'))
    summary=summaries(actual); p=folder/'summary.csv'
    if write_summary:
        with p.open('x',newline='',encoding='utf-8') as f:
            w=csv.DictWriter(f,fieldnames=SUMMARY); w.writeheader(); w.writerows(summary)
    compare(read(p,SUMMARY),summary,('caseID','link','method'))
    return dict(status='PASS',observationRows=290,decisionRows=3750,summaryGroups=30,sourceSHA=m['sourceSHA'],
                scope='Synthetic rule arithmetic,not calibrated radio-quality accuracy or human review')

if __name__=='__main__':
    require(len(sys.argv) in (2,3) and (len(sys.argv)==2 or sys.argv[2]=='--write-summary'),'Usage: FOLDER [--write-summary]')
    print(json.dumps(audit(sys.argv[1],len(sys.argv)==3),indent=2))
