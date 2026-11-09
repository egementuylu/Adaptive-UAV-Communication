"""Frozen W9 full-row arithmetic. Separate from MATLAB; same AI author."""
import csv
import functools
import json
import math
import pathlib
import re
import sys
import numpy as np
from week08_tracker_audit import direction, separation, play, clamp, link_numbers
from week09_baseline_audit import require, read, OBS

CASES=('stationary','cv','maneuver','dropout')
METHODS=('hold','cv','kalman')
PKEYS=[f'P{i}{j}' for i in range(1,7) for j in range(i,7)]
DEC=('caseID,method,decisionTime_s,available,velocityInitialized,latestObservationIndex,'
     'measurementTime_s,positionAge_s,truthE,truthN,truthU,estimateE,estimateN,estimateU,'
     'velocityE,velocityN,velocityU,positionError_m,losSeparation_deg').split(',')+PKEYS
RF=('caseID,method,link,time_s,truthAz_deg,truthEl_deg,range_m,pan_deg,tilt_deg,'
    'motorPanUnwrapped_deg,motorTilt_deg,outputPanUnwrapped_deg,commandAge_s,keyholeActive,'
    'poseError_deg,gain_dBi,attenuation_dB,pathLoss_dB,rxPower_dBm').split(',')
DS=('caseID,method,totalRows,availableRows,coldStartRows,positionRmse_m,positionMae_m,'
    'positionMax_m,losMean_deg,losMax_deg,ageMean_s,ageMax_s').split(',')
RS=('caseID,method,link,sampleCount,poseMean_deg,poseMax_deg,attenuationMean_dB,'
    'attenuationMax_dB,rxMean_dBm,rxMin_dBm').split(',')
NAN=float('nan')

def truth(name,t):
    if name=='stationary': return np.array([1000.,200.,100.])
    if name=='maneuver': return np.array([1000+8*t+.4*t*t,200-3*t,100+.2*t*t])
    return np.array([1000+10*t,200-2*t,100+t])

def los(p):
    e,n,u=p
    return math.degrees(math.atan2(e,n))%360, math.degrees(math.atan2(u,math.hypot(e,n))),float(np.linalg.norm(p))

def angle(a,b):
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b)
    return math.degrees(math.atan2(float(np.linalg.norm(np.cross(a,b))),float(a@b)))

def filter_at(used,d):
    # Rebuild each decision independently; scalar conditional-covariance form.
    p=[]; v=[]; C=np.zeros((6,6))
    for axis in range(3):
        x=np.array([used[0][2][axis],0.]); P=np.diag([4.,25.]); previous=used[0][0]
        def project(x,P,dt):
            F=np.array([[1.,dt],[0.,1.]])
            return F@x,F@P@F.T+np.array([[dt**3/3,dt**2/2],[dt**2/2,dt]])
        for t,_,z in used[1:]:
            x,P=project(x,P,t-previous); column=P[:,0].copy(); S=P[0,0]+4
            x=x+column/S*(z[axis]-x[0]); P=P-np.outer(column,column)/S; previous=t
        x,P=project(x,P,d-previous)
        p.append(x[0]); v.append(x[1]); C[np.ix_([axis,axis+3],[axis,axis+3])]=P
    return np.array(p),np.array(v),C

@functools.lru_cache(maxsize=1)
def expected():
    observations=[]; decisions=[]; rfrows=[]
    for name in CASES:
        samples=[]
        for i in range(21):
            if name=='dropout' and 8<=i<=11: continue
            t=float(i); a=t+.25+.05*(i%3)
            z=truth(name,t)+np.array([2*math.sin(.7*i),math.cos(.4*i),.5*math.sin(.3*i)])
            samples.append((t,a,z)); observations.append(dict(zip(OBS,[name,i,t,a,*z])))
        for method in METHODS:
            commands=[]
            for j in range(101):
                d=j/5; actual=truth(name,d); used=[o for o in samples if o[1]<=d]
                estimate=np.full(3,NAN); velocity=np.full(3,NAN); C=np.full((6,6),NAN)
                mt=age=err=sep=NAN
                if used:
                    mt=used[-1][0]; age=d-mt
                    if method=='kalman': estimate,velocity,C=filter_at(used,d)
                    elif method=='hold': estimate=used[-1][2]
                    else:
                        velocity=np.zeros(3) if len(used)==1 else (used[-1][2]-used[-2][2])/(mt-used[-2][0])
                        estimate=used[-1][2]+velocity*age
                    err=float(np.linalg.norm(estimate-actual)); sep=angle(estimate,actual)
                    az,el,_=los(estimate); commands.append((d,az,el))
                values=[name,method,d,int(bool(used)),int(len(used)>=2),len(used),mt,age,*actual,*estimate,*velocity,err,sep]
                values.extend(C[i,j] for i in range(6) for j in range(i,6))
                decisions.append(dict(zip(DEC,values)))
            # Independent motor/play event integration; fixed identical mount.
            x,z,y,w=80.,5.,80.,5.; current=0.; event=0; active=None
            def advance(stop):
                nonlocal x,z,y,w,current
                dt=stop-current
                if active is not None:
                    _,ca,ce=commands[active]; target=x if abs(ce)>=85 else ca
                    delta=(target-x+180)%360-180
                    x+=clamp(delta,-20*dt,20*dt)
                    z+=clamp(clamp(ce,-80,80)-z,-15*dt,15*dt)
                    y=play(x,y,2); w=play(z,w,1)
                current=stop
            for k in range(201):
                t=k/10
                while event<len(commands) and commands[event][0]+.25<=t:
                    advance(commands[event][0]+.25); active=event; event+=1
                advance(t)
                actual=truth(name,t); az,el,dist=los(actual); pan=y%360; tilt=w
                age=NAN if active is None else t-commands[active][0]
                pose=separation(direction(az,el),direction(pan,tilt))
                for link in ('telemetry','video'):
                    gain,atten,fspl1000,_=link_numbers(pan,tilt,az,el,link=='video')
                    fspl=fspl1000+20*math.log10(dist/1000)
                    values=[name,method,link,t,az,el,dist,pan,tilt,x,z,y,age,int(abs(el)>=85),pose,gain,atten,fspl,20+gain-fspl]
                    rfrows.append(dict(zip(RF,values)))
    return observations,decisions,rfrows

def compare(actual,wanted,keys):
    require(len(actual)==len(wanted),'Wrong row count')
    def key(row): return tuple(row[k] if k in ('caseID','method','link') else float(row[k]) for k in keys)
    lookup={key(r):r for r in actual}; require(len(lookup)==len(actual),'Duplicate identity')
    for e in wanted:
        require(key(e) in lookup,'Missing identity'); got=lookup[key(e)]
        for field,value in e.items():
            if isinstance(value,str): require(got[field]==value,'Wrong label'); continue
            x=float(got[field]); value=float(value)
            tol=1e-7 if field.endswith('_deg') else 1e-8
            if field in ('available','velocityInitialized','latestObservationIndex','index','keyholeActive',
                         'totalRows','availableRows','coldStartRows','sampleCount'): tol=0
            require(math.isnan(x) if math.isnan(value) else math.isfinite(x) and abs(x-value)<=tol,
                    f'{key(e)} {field}: {x} != {value}')

def summaries(decisions,rfrows):
    d=[]; r=[]
    mean=lambda xs: math.fsum(xs)/len(xs)
    for name in CASES:
        for method in METHODS:
            group=[x for x in decisions if x['caseID']==name and x['method']==method]
            valid=[x for x in group if float(x['available'])==1]
            errors=[float(x['positionError_m']) for x in valid]; loserrors=[float(x['losSeparation_deg']) for x in valid]
            ages=[float(x['positionAge_s']) for x in valid]
            values=[name,method,len(group),len(valid),sum(float(x['velocityInitialized'])==0 for x in valid),
                    math.sqrt(mean([x*x for x in errors])),mean(errors),max(errors),mean(loserrors),max(loserrors),mean(ages),max(ages)]
            d.append(dict(zip(DS,values)))
            for link in ('telemetry','video'):
                group=[x for x in rfrows if x['caseID']==name and x['method']==method and x['link']==link]
                pose=[float(x['poseError_deg']) for x in group]; atten=[float(x['attenuation_dB']) for x in group]; rx=[float(x['rxPower_dBm']) for x in group]
                r.append(dict(zip(RS,[name,method,link,len(group),mean(pose),max(pose),mean(atten),max(atten),mean(rx),min(rx)])))
    return d,r

def audit(folder,write_summaries=False):
    folder=pathlib.Path(folder); m=json.loads((folder/'experiment.json').read_text())
    require(m.get('schemaVersion')==1 and m.get('designID')=='W9-PREDICTION-COMPARISON-V1','Wrong design')
    require(all(isinstance(m.get(k),str) and re.fullmatch('[0-9a-f]{40}',m[k]) for k in ('sourceSHA','sourceTree')),'Bad source identity')
    require(m.get('inputProvenance')=='ASSUMED' and m.get('outputProvenance')=='DERIVED' and
            m.get('fittingAuthorized') is False and type(m.get('approvedMeasurements')) is int and m['approvedMeasurements']==0 and
            m.get('hardwareApplicability')=='NOT_ESTABLISHED','Forged admission')
    require([m.get(k) for k in ('observationRows','decisionRows','trackerRows')]==[80,1212,4824],'Bad counts')
    obs,dec,rf=expected()
    compare(read(folder/'observations.csv',OBS),obs,('caseID','index'))
    actualD=read(folder/'decision.csv',DEC); actualR=read(folder/'tracker.csv',RF)
    compare(actualD,dec,('caseID','method','decisionTime_s'))
    compare(actualR,rf,('caseID','method','link','time_s'))
    ds,rs=summaries(actualD,actualR)
    outputs=[('decision-summary.csv',DS,ds,('caseID','method')),('RF-summary.csv',RS,rs,('caseID','method','link'))]
    if write_summaries:
        require(all(not (folder/name).exists() for name,_,_,_ in outputs),'Summary already exists')
        for name,header,rows,_ in outputs:
            with (folder/name).open('x',newline='',encoding='utf-8') as stream:
                writer=csv.DictWriter(stream,fieldnames=header); writer.writeheader(); writer.writerows(rows)
    for name,header,rows,keys in outputs: compare(read(folder/name,header),rows,keys)
    return dict(status='PASS',observationRows=80,decisionRows=1212,trackerRows=4824,
                decisionGroups=12,rfGroups=24,sourceSHA=m['sourceSHA'],scope='Separate synthetic arithmetic; no human or physical acceptance')

if __name__=='__main__':
    require(len(sys.argv) in (2,3) and (len(sys.argv)==2 or sys.argv[2]=='--write-summaries'),'Usage: FOLDER [--write-summaries]')
    print(json.dumps(audit(sys.argv[1],len(sys.argv)==3),indent=2))
