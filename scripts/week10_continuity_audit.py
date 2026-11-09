"""Frozen continuity arithmetic, not physical link-quality validation."""
import json
import math
import pathlib
import re
import sys
from week09_baseline_audit import require,read

RECEIPTS=['caseID','receptionIndex','receiveTime_s']
HEADER=['caseID','decisionTime_s','maxAge_s','hasReception','latestReceptionIndex','latestReceiveTime_s','receiveAge_s','isFresh','state']

def expected():
    cases=[('boundary',[.25,1.25,3],[0,.25,1.24,1.25,2.25,2.2501,3,4,4.01],1),
           ('irregular',[0,.7,2.4,6,9],[0,.5,.5001,.7,1.2,1.2001,2.4,6,9,10],.5),
           ('empty',[],[0,1,10],1)]
    receipts=[]; rows=[]
    for name,times,decisions,limit in cases:
        for i,t in enumerate(times,1): receipts.append(dict(zip(RECEIPTS,[name,i,t])))
        for d in decisions:
            available=[(i,t) for i,t in enumerate(times,1) if t<=d]
            if not available: values=[name,d,limit,0,0,math.nan,math.nan,0,'UNAVAILABLE']
            else:
                i,t=available[-1]; age=d-t; fresh=age<=limit
                values=[name,d,limit,1,i,t,age,int(fresh),'FRESH' if fresh else 'STALE']
            rows.append(dict(zip(HEADER,values)))
    return receipts,rows

def compare(rows,wanted,keys):
    require(len(rows)==len(wanted),'Wrong count')
    key=lambda r: tuple(r[k] if k=='caseID' else float(r[k]) for k in keys)
    lookup={key(r):r for r in rows}; require(len(lookup)==len(rows),'Duplicate identity')
    for e in wanted:
        require(key(e) in lookup,'Missing identity'); row=lookup[key(e)]
        for field,value in e.items():
            if isinstance(value,str): require(row[field]==value,'Wrong label/state'); continue
            v=float(row[field]); tol=0 if field in ('hasReception','latestReceptionIndex','isFresh','receptionIndex') else 1e-12
            require(math.isnan(v) if math.isnan(value) else math.isfinite(v) and abs(v-value)<=tol,'Wrong '+field)

def audit(folder):
    folder=pathlib.Path(folder); m=json.loads((folder/'experiment.json').read_text())
    require(m.get('schemaVersion')==1 and m.get('designID')=='W10-RECEIVE-CONTINUITY-V1','Wrong design')
    require(all(isinstance(m.get(k),str) and re.fullmatch('[a-f0-9]{40}',m[k]) for k in ('sourceSHA','sourceTree')),'Bad identity')
    require(m.get('inputProvenance')=='ASSUMED' and m.get('outputProvenance')=='DERIVED' and
            m.get('fittingAuthorized') is False and type(m.get('approvedMeasurements')) is int and
            m['approvedMeasurements']==0 and m.get('hardwareApplicability')=='NOT_ESTABLISHED','Forged admission')
    require(m.get('receptionRows')==8 and m.get('decisionRows')==22,'Wrong metadata count')
    receipts,rows=expected(); compare(read(folder/'receipts.csv',RECEIPTS),receipts,('caseID','receptionIndex'))
    compare(read(folder/'continuity.csv',HEADER),rows,('caseID','decisionTime_s'))
    return dict(status='PASS',receptionRows=8,decisionRows=22,sourceSHA=m['sourceSHA'],scope='Receipt freshness arithmetic, not packet loss or physical LQE')

if __name__=='__main__':
    require(len(sys.argv)==2,'Usage: week10_continuity_audit.py FOLDER')
    print(json.dumps(audit(sys.argv[1]),indent=2))
