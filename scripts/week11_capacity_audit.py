"""Separate closed-form/discrete arithmetic audit;synthetic only,no model fit."""
import csv,json,math,pathlib,re,sys
CASES=['healthy','bottleneck','outage_recovery','missing','stale','unsaturated']
SCHEMA=json.loads((pathlib.Path(__file__).resolve().parents[1]/'config/week11_capacity_schema.json').read_text())
def require(ok,message):
    if not ok:raise ValueError(message)
def expected():
    out={key:[] for key in SCHEMA}
    for case in CASES:
        truth=[(2e6 if case=='bottleneck' else 0) if case in ('bottleneck','outage_recovery') and 7<=i<12 else 6e6 for i in range(20)]
        obs=[]
        for i in range(1,21):
            if case=='stale' and 7<=i<=11:continue
            bits=truth[i-1]*(.9,1,1.1)[(i-1)%3]
            if case=='missing' and 7<=i<=10:bits=math.nan
            obs.append([case,i,i-1,i,i+.25,bits,0 if case=='unsaturated' and 7<=i<=10 else 1])
        out['observations']+=obs
        dec=[];errors=[]
        for k in range(85):
            t=k/4;arrived=[x for x in obs if x[4]<=t];j=len(arrived)
            metric=receive=capacity=budget=math.nan;good=0;state='UNKNOWN'
            if j:
                x=arrived[-1];metric=t-x[3];receive=t-x[4]
                good=int(x[6]==1 and math.isfinite(x[5]) and metric<=2 and receive<=1.5)
                if good:
                    capacity=x[5]/(x[3]-x[2]);budget=capacity*2/3
                    state='FEASIBLE' if capacity*.8>=3.6e6 else 'OVER_BUDGET'
            actual=truth[min(int(t),19)]
            if good:errors.append((capacity-actual)**2)
            dec.append([case,t,actual,good,j,metric,receive,capacity,budget,state])
        out['decisions']+=dec
        q=0;que=[]
        for i in range(20):
            incoming=3.6e6;start=q;available=truth[i]*.8
            # conservation:overflow first,then service bounded by admitted total
            total=min(7.2e6,start+incoming);drop=max(0,start+incoming-7.2e6)
            q=max(0,total-available);served=total-q;admit=incoming-drop
            clearance=0 if q==0 else q/available if available else math.inf
            que.append([case,i,i+1,truth[i],available,start,incoming,admit,drop,served,q,clearance])
        out['queue']+=que
        out['summary'].append([case,len(errors)/85,math.sqrt(sum(errors)/len(errors)),72e6,sum(x[9] for x in que),sum(x[8] for x in que),q,max(x[10] for x in que),sum(x[10] for x in que)/20,sum(1 for x in truth if x*.8<3.6e6)])
    return {key:[dict(zip(SCHEMA[key],row)) for row in rows] for key,rows in out.items()}
def equal(actual,wanted):
    if isinstance(wanted,str):return actual==wanted
    try:v=float(actual)
    except (ValueError,TypeError):return False
    if math.isnan(wanted):return math.isnan(v)
    if math.isinf(wanted):return v==wanted
    return math.isfinite(v) and math.isclose(v,wanted,rel_tol=1e-10,abs_tol=1e-6)
def audit(folder):
    folder=pathlib.Path(folder);m=json.loads((folder/'experiment.json').read_text())
    require(m.get('schemaVersion')==1 and m.get('designID')=='W11-PROBE-FIXED-QUEUE-V1','design')
    for key in ('sourceSHA','sourceTree'):require(isinstance(m.get(key),str) and re.fullmatch('[a-f0-9]{40}',m[key]),'identity')
    require(m.get('inputProvenance')=='ASSUMED' and m.get('outputProvenance')=='DERIVED' and m.get('hardwareApplicability')=='NOT_ESTABLISHED' and m.get('fittingAuthorized') is False and type(m.get('approvedMeasurements')) is int and m['approvedMeasurements']==0,'admission')
    for key,count in [('observationRows',115),('decisionRows',510),('queueRows',120),('summaryRows',6)]:require(m.get(key)==count,'counts')
    for key,wanted in expected().items():
        with (folder/(key+'.csv')).open(encoding='utf-8-sig',newline='') as f:
            reader=csv.DictReader(f);require(reader.fieldnames==SCHEMA[key],key+' schema');actual=list(reader)
        require(len(actual)==len(wanted),key+' rows')
        for i,(row,w) in enumerate(zip(actual,wanted)):
            for field in SCHEMA[key]:require(equal(row[field],w[field]),f'{key}[{i}].{field}')
    return dict(status='PASS',observationRows=115,decisionRows=510,queueRows=120,summaryRows=6,sourceSHA=m['sourceSHA'],scope='Frozen synthetic probe arithmetic and discrete queue,not hardware throughput/loss/QoE or human review')
if __name__=='__main__':
    require(len(sys.argv)==2,'Usage:FOLDER');print(json.dumps(audit(sys.argv[1]),indent=2))
