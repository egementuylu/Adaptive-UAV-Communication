"""Frozen causal baseline oracle. Same AI author, separate arithmetic, not human review."""
import csv
import json
import math
import pathlib
import re
import sys

OBS = 'caseID,index,measurementTime_s,arrivalTime_s,E,N,U'.split(',')
DEC = ('caseID,decisionTime_s,available,velocityInitialized,latestObservationIndex,'
       'measurementTime_s,positionAge_s,heldE,heldN,heldU,cvE,cvN,cvU').split(',')

def require(ok, message):
    if not ok:
        raise ValueError(message)

def expected():
    fixtures = [
        ('hand', [0, 1, 2], [.25, 1.25, 2.25],
         [(1000,200,100),(1010,200,100),(1020,200,100)], [.2,.25,1.24,1.25,1.4]),
        ('irregular', [0,2,5], [1,4,8], [(100,0,10),(106,-4,10),(115,-10,10)], [0,1,3,4,7,8,20]),
        ('stationary', [0,1], [0,2], [(3,4,5)]*2, [0,2,20]),
        ('empty', [], [], [], [0,1])]
    observations, decisions = [], []
    for name, times, arrivals, positions, clocks in fixtures:
        for i, (t,a,z) in enumerate(zip(times,arrivals,positions),1):
            observations.append(dict(zip(OBS,[name,i,t,a,*z])))
        for d in clocks:
            used = [(i,t,z) for i,(t,a,z) in enumerate(zip(times,arrivals,positions),1) if a<=d]
            if not used:
                values = [name,d,0,0,0,*([math.nan]*8)]
            else:
                i,t,z = used[-1]; age=d-t; cv=z
                if len(used)>=2:
                    _,previous_t,previous_z=used[-2]
                    cv=tuple(x+(x-y)*age/(t-previous_t) for x,y in zip(z,previous_z))
                values=[name,d,1,int(len(used)>=2),i,t,age,*z,*cv]
            decisions.append(dict(zip(DEC,values)))
    return observations,decisions

def read(path, header):
    with path.open(newline='',encoding='utf-8') as stream:
        reader=csv.DictReader(stream)
        require(reader.fieldnames==header,'Wrong header')
        rows=list(reader)
    require(all(None not in row and all(v is not None for v in row.values()) for row in rows),'Malformed CSV')
    return rows

def compare(actual, expected_rows, keys):
    require(len(actual)==len(expected_rows),'Wrong row count')
    def key(row):
        return tuple(row[k] if k=='caseID' else float(row[k]) for k in keys)
    lookup={key(row):row for row in actual}
    require(len(lookup)==len(actual),'Duplicate identity')
    for row in expected_rows:
        require(key(row) in lookup,'Missing identity')
        observed=lookup[key(row)]
        for field,value in row.items():
            if isinstance(value,str):
                require(observed[field]==value,'Wrong label')
            else:
                got=float(observed[field])
                require(math.isnan(got) if math.isnan(value) else math.isfinite(got) and abs(got-value)<=1e-12,
                        'Wrong '+field)

def audit(folder):
    folder=pathlib.Path(folder)
    meta=json.loads((folder/'experiment.json').read_text())
    require(meta.get('schemaVersion')==1 and meta.get('designID')=='W9-CAUSAL-REPLAY-V1','Wrong design')
    for field in ('sourceSHA','sourceTree'):
        require(isinstance(meta.get(field),str) and re.fullmatch('[a-f0-9]{40}',meta[field]),'Bad identity')
    require(meta.get('inputProvenance')=='ASSUMED' and meta.get('outputProvenance')=='DERIVED','Wrong provenance')
    require(meta.get('fittingAuthorized') is False and type(meta.get('approvedMeasurements')) is int
            and meta['approvedMeasurements']==0 and meta.get('hardwareApplicability')=='NOT_ESTABLISHED','Forged admission')
    obs,dec=expected()
    require(meta.get('observationRows')==8 and meta.get('decisionRows')==17,'Wrong metadata counts')
    compare(read(folder/'observations.csv',OBS),obs,('caseID','index'))
    compare(read(folder/'decisions.csv',DEC),dec,('caseID','decisionTime_s'))
    return dict(status='PASS',observationRows=8,decisionRows=17,sourceSHA=meta['sourceSHA'],
                scope='Separate arithmetic; not source authentication, human review or physical validation')

if __name__=='__main__':
    require(len(sys.argv)==2,'Usage: week09_baseline_audit.py FOLDER')
    print(json.dumps(audit(sys.argv[1]),indent=2))
