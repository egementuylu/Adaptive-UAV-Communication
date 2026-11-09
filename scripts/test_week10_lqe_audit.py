import copy
import csv
import json
import pathlib
import tempfile
import unittest
import week10_lqe_audit as a

class LqeAuditTests(unittest.TestCase):
    def setUp(self):
        tmp=tempfile.TemporaryDirectory(); self.addCleanup(tmp.cleanup); self.folder=pathlib.Path(tmp.name)
        self.obs,self.rows=copy.deepcopy(a.expected())
        self.meta=dict(schemaVersion=1,designID='W10-TRANSPARENT-LQE-V1',sourceSHA='a'*40,sourceTree='b'*40,
                       inputProvenance='ASSUMED',outputProvenance='DERIVED',fittingAuthorized=False,
                       approvedMeasurements=0,hardwareApplicability='NOT_ESTABLISHED',observationRows=290,decisionRows=3750)
        self.write()
    def write(self):
        (self.folder/'experiment.json').write_text(json.dumps(self.meta))
        for name,header,rows in [('observations.csv',a.OBS,self.obs),('decision.csv',a.DEC,self.rows)]:
            with (self.folder/name).open('w',newline='') as f:
                w=csv.DictWriter(f,fieldnames=header); w.writeheader(); w.writerows(rows)
    def testValidKnownStatesAndNoOverwrite(self):
        a.audit(self.folder,True); a.audit(self.folder)
        with self.assertRaises(FileExistsError): a.audit(self.folder,True)
        q=[r for r in self.rows if r['caseID']=='healthy' and r['link']=='telemetry' and r['method']=='hysteresis']
        self.assertEqual(q[5]['state'],'MARGINAL'); self.assertEqual(q[13]['state'],'GOOD')
    def testEveryDecisionNumericFieldAndStates(self):
        original=self.rows
        for field in a.DEC[3:]:
            changed=copy.deepcopy(original)
            if isinstance(changed[1200][field],str): changed[1200][field]='FORGED'
            else:
                v=changed[1200][field]; changed[1200][field]=1 if a.math.isnan(float(v)) else v+1
            with self.subTest(field=field):
                with self.assertRaises(ValueError): a.compare(changed,original,('caseID','link','method','decisionTime_s'))
    def testChangedInputsAndRowIdentities(self):
        for field in a.OBS[2:]:
            changed=copy.deepcopy(self.obs); changed[0][field]+=1
            with self.assertRaises(ValueError): a.compare(changed,self.obs,('caseID','link','originalSampleIndex'))
        for changed in (self.rows[:-1],self.rows+[self.rows[0]],self.rows[:-1]+[self.rows[0]]):
            with self.assertRaises(ValueError): a.compare(changed,self.rows,('caseID','link','method','decisionTime_s'))
    def testEverySummaryNumericField(self):
        summary=a.summaries(self.rows)
        for f in a.SUMMARY[3:]:
            changed=copy.deepcopy(summary); v=changed[6][f]; changed[6][f]=1 if a.math.isnan(float(v)) else v+1
            with self.assertRaises(ValueError): a.compare(changed,summary,('caseID','link','method'))
    def testNoGoodFromMissingNoSummaryFromCorrupt(self):
        self.rows[0]['score']=1; self.rows[0]['state']='GOOD'; self.write()
        with self.assertRaises(ValueError): a.audit(self.folder,True)
        self.assertFalse((self.folder/'summary.csv').exists())
    def testSchemaAndAdmission(self):
        p=self.folder/'decision.csv'; original=p.read_text(); p.write_text(original.replace('coverage','fakeCoverage',1))
        with self.assertRaises(ValueError): a.audit(self.folder,True)
        p.write_text(original); self.meta['fittingAuthorized']=True; self.write()
        with self.assertRaises(ValueError): a.audit(self.folder,True)
