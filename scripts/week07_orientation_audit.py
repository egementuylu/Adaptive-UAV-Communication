"""Frozen W7 design audit. Separate Python arithmetic, same AI author."""
import csv, json, math, pathlib, re, sys

# Validation below uses assertions: optimized Python must fail, never print PASS.
if not __debug__:
    raise RuntimeError('Run this auditor without -O/-OO; validation is mandatory')

def angular_loss(az, el, width_az, width_el, cap=30):
    return min(cap, 12*((az/width_az)**2+(el/width_el)**2))

def audit(folder):
    folder=pathlib.Path(folder)
    meta=json.loads((folder/'experiment.json').read_text())
    assert meta['schemaVersion']==1 and meta['designID']=='W7-STATIC-ORIENTATION-V1'
    assert re.fullmatch('[0-9a-f]{40}',meta['sourceSHA'])
    assert meta['rowCount']==94 and meta['inputProvenance']=='ASSUMED'
    assert meta['outputProvenance']=='DERIVED'
    assert meta['fittingAuthorized'] is False and meta['approvedMeasurements']==0
    assert meta['hardwareApplicability']=='NOT_ESTABLISHED'
    with (folder/'orientation.csv').open(newline='') as stream:
        reader=csv.DictReader(stream)
        assert reader.fieldnames==['poseID','pan_deg','tilt_deg','losAz_deg',
            'losEl_deg','gain_dBi','attenuation_dB','localAz_deg','localEl_deg',
            'separation_deg','link'], 'Unexpected CSV schema'
        rows=list(reader)
        assert all(None not in row for row in rows), 'Extra CSV values'
    assert len(rows)==94
    poses=[(p,t,p+d,t) for p in (0,90,359) for t in (0,60,85) for d in (-30,-15,0,15,30)]
    poses += [(0,90,float('nan'),90),(0,-90,float('nan'),-90)]
    def sin(x): return math.sin(math.radians(x))
    def cos(x): return math.cos(math.radians(x))
    def dot(a,b): return sum(x*y for x,y in zip(a,b))
    def angle(x): return math.degrees(x)
    for i,row in enumerate(rows):
        p,t,a,e=poses[i//2]; video=i%2==1
        assert row['link']==('video' if video else 'telemetry')
        assert float(row['poseID'])==i//2+1
        for key,value in zip(('pan_deg','tilt_deg','losAz_deg','losEl_deg'),(p,t,a,e)):
            actual=float(row[key])
            assert (math.isnan(actual) and math.isnan(value)) or actual==value,key
        # Rotate LOS into mount coordinates first, then apply inverse local yaw.
        a=p if math.isnan(a) else a
        u=(sin(a)*cos(e),cos(a)*cos(e),sin(e))
        f=(sin(p)*cos(t),cos(p)*cos(t),sin(t))
        r=(cos(p),-sin(p),0)
        up=(-sin(p)*sin(t),-cos(p)*sin(t),cos(t))
        x,y,z=dot(u,f),dot(u,r),dot(u,up)
        offset=5 if video else 0
        along=cos(offset)*x+sin(offset)*y
        right=-sin(offset)*x+cos(offset)*y
        az=angle(math.atan2(right,along)); el=angle(math.asin(max(-1,min(1,z))))
        sep=angle(math.atan2(math.hypot(right,z),along))
        width_az,width_el=(20,20) if video else (30,30); peak=12 if video else 10
        loss=angular_loss(az,el,width_az,width_el)
        for key,expected in [('gain_dBi',peak-loss),('attenuation_dB',loss),('localAz_deg',az),('localEl_deg',el),('separation_deg',sep)]:
            actual=float(row[key]); assert math.isfinite(actual),key
            # acos near 1 is ill-conditioned; predeclared endpoint tolerance.
            tol=1e-7 if key=='separation_deg' else 1e-9
            assert abs(actual-expected)<=tol,(i,key,actual,expected)
    return {'status':'PASS','rows':len(rows),'sourceSHA':meta['sourceSHA'],
            'scope':'Synthetic arithmetic; not independent human review or source authentication'}

if __name__=='__main__':
    print(json.dumps(audit(sys.argv[1]),indent=2))
