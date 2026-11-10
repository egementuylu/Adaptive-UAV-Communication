import csv,json,pathlib,tempfile,unittest,math
import week11_capacity_audit as a
class CapacityAuditTests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory();self.addCleanup(self.temp.cleanup);self.p=pathlib.Path(self.temp.name)
        for key,rows in a.expected().items():
            with (self.p/(key+'.csv')).open('w',newline='') as f:
                w=csv.DictWriter(f,fieldnames=a.SCHEMA[key]);w.writeheader();w.writerows(rows)
        self.meta=dict(schemaVersion=1,designID='W11-PROBE-FIXED-QUEUE-V1',sourceSHA='a'*40,sourceTree='b'*40,inputProvenance='ASSUMED',outputProvenance='DERIVED',approvedMeasurements=0,fittingAuthorized=False,hardwareApplicability='NOT_ESTABLISHED',observationRows=115,decisionRows=510,queueRows=120,summaryRows=6)
        self.save()
    def save(self):(self.p/'experiment.json').write_text(json.dumps(self.meta))
    def mutate(self,key,field,value):
        p=self.p/(key+'.csv')
        with p.open() as f:rows=list(csv.DictReader(f))
        rows[0][field]=value
        with p.open('w',newline='') as f:
            w=csv.DictWriter(f,fieldnames=a.SCHEMA[key]);w.writeheader();w.writerows(rows)
    def testValidAndAnalyticalConservation(self):
        self.assertEqual(a.audit(self.p)['status'],'PASS')
        x=a.expected();healthy=x['summary'][0];self.assertEqual(healthy['dropped_bits'],0)
        for q in x['queue']:self.assertEqual(q['queueStart_bits']+q['arrived_bits'],q['dropped_bits']+q['served_bits']+q['queueEnd_bits'])
    def testEveryNumericAndStateField(self):
        for key,rows in a.expected().items():
            for field,value in rows[0].items():
                wrong='wrong' if isinstance(value,str) else 123456789
                self.mutate(key,field,wrong)
                with self.assertRaises(ValueError):a.audit(self.p)
                self.mutate(key,field,value)
    def testMissingCannotBecomeKnown(self):
        self.mutate('decisions','capacity_bps',0)
        with self.assertRaises(ValueError):a.audit(self.p)
    def testMetadataAdmission(self):
        for key,value in [('fittingAuthorized',True),('approvedMeasurements',True),('inputProvenance','MEASURED'),('sourceSHA','main'),('queueRows',119)]:
            old=self.meta[key];self.meta[key]=value;self.save()
            with self.assertRaises(ValueError):a.audit(self.p)
            self.meta[key]=old
        self.save()
    def testSchemaAndIdentity(self):
        p=self.p/'queue.csv';p.write_text(p.read_text().replace('queueStart_bits','wrong',1))
        with self.assertRaises(ValueError):a.audit(self.p)
    def testUnknownAndInfOracles(self):
        self.assertTrue(a.equal('NaN',math.nan));self.assertFalse(a.equal('0',math.nan))
        self.assertTrue(a.equal('Inf',math.inf));self.assertFalse(a.equal('-Inf',math.inf))
        outage=[q for q in a.expected()['queue'] if q['caseID']=='outage_recovery' and q['queueEnd_bits']>0 and q['service_bps']==0]
        self.assertTrue(outage);self.assertTrue(all(math.isinf(q['clearanceTime_s']) for q in outage))
if __name__=='__main__':unittest.main()
