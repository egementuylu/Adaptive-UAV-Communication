"""Independent per-decision scalar-axis replay, not human/physical review."""
import json
import pathlib
import sys
import numpy as np
from week09_baseline_audit import expected, require

FIELDS={'caseID','decisionTime_s','available','velocityInitialized','latestObservationIndex',
        'measurementTime_s','positionAge_s','positionEnu_m','velocityEnu_m_s','covariance'}

def expected_rows():
    obs,dec=expected(); result=[]
    for row in dec:
        name=row['caseID']; d=row['decisionTime_s']
        used=[o for o in obs if o['caseID']==name and o['arrivalTime_s']<=d]
        out={k:row[k] for k in ['caseID','decisionTime_s','available','velocityInitialized',
                                'latestObservationIndex','measurementTime_s','positionAge_s']}
        if not used:
            out.update(positionEnu_m=[None]*3,velocityEnu_m_s=[None]*3,covariance=[[None]*6 for _ in range(6)])
        else:
            positions=[]; velocities=[]; C=np.zeros((6,6))
            for axis in range(3):
                field=['E','N','U'][axis]; x=np.array([used[0][field],0.]); P=np.diag([4.,25.])
                previous=used[0]['measurementTime_s']
                def project(x,P,dt):
                    F=np.array([[1.,dt],[0.,1.]])
                    Q=np.array([[dt**3/3,dt**2/2],[dt**2/2,dt]])
                    return F@x,F@P@F.T+Q
                for observation in used[1:]:
                    t=observation['measurementTime_s']; x,P=project(x,P,t-previous)
                    column=P[:,0].copy(); S=P[0,0]+4
                    x=x+column/S*(observation[field]-x[0])
                    P=P-np.outer(column,column)/S; previous=t
                x,P=project(x,P,d-previous)
                positions.append(float(x[0])); velocities.append(float(x[1]))
                C[np.ix_([axis,axis+3],[axis,axis+3])]=P
            out.update(positionEnu_m=positions,velocityEnu_m_s=velocities,covariance=C.tolist())
        result.append(out)
    return result

def compare(rows):
    wanted=expected_rows(); require(len(rows)==17,'Wrong count')
    require(all(set(r)==FIELDS for r in rows),'Wrong schema')
    keys=lambda r:(r['caseID'],r['decisionTime_s'])
    lookup={keys(r):r for r in rows}; require(len(lookup)==17,'Duplicate identity')
    for e in wanted:
        require(keys(e) in lookup,'Missing identity'); got=lookup[keys(e)]
        for field,value in e.items():
            if field in ('caseID','available','velocityInitialized','latestObservationIndex'):
                require(got[field]==value,'Wrong '+field)
            else:
                x=np.asarray(got[field],dtype=float); y=np.asarray(value,dtype=float)
                require(x.shape==y.shape and np.allclose(x,y,atol=1e-8,rtol=0,equal_nan=True),'Wrong '+field)

def audit(folder):
    folder=pathlib.Path(folder); m=json.loads((folder/'experiment.json').read_text())
    from re import fullmatch
    require(m.get('designID')=='W9-KALMAN-ANALYTICAL-REPLAY-V1' and m.get('schemaVersion')==1,'Wrong design')
    require(all(isinstance(m.get(k),str) and fullmatch('[a-f0-9]{40}',m[k]) for k in ('sourceSHA','sourceTree')),'Bad identity')
    require(m.get('inputProvenance')=='ASSUMED' and m.get('outputProvenance')=='DERIVED' and
            m.get('fittingAuthorized') is False and type(m.get('approvedMeasurements')) is int and
            m['approvedMeasurements']==0 and m.get('hardwareApplicability')=='NOT_ESTABLISHED' and
            m.get('decisionRows')==17,'Forged metadata')
    compare(json.loads((folder/'kalman.json').read_text()))
    return dict(status='PASS',decisionRows=17,sourceSHA=m['sourceSHA'],scope='Separate scalar arithmetic only')

if __name__=='__main__':
    require(len(sys.argv)==2,'Usage: week09_kalman_audit.py FOLDER')
    print(json.dumps(audit(sys.argv[1]),indent=2))
