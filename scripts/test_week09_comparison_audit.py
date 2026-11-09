import copy
import csv
import json
import pathlib
import tempfile
import unittest
import week09_comparison_audit as a

class ComparisonAuditTests(unittest.TestCase):
    def setUp(self):
        temp=tempfile.TemporaryDirectory(); self.addCleanup(temp.cleanup); self.folder=pathlib.Path(temp.name)
        self.obs,self.dec,self.rf=copy.deepcopy(a.expected())
        self.meta=dict(schemaVersion=1,designID='W9-PREDICTION-COMPARISON-V1',sourceSHA='a'*40,sourceTree='b'*40,
                       inputProvenance='ASSUMED',outputProvenance='DERIVED',fittingAuthorized=False,
                       approvedMeasurements=0,hardwareApplicability='NOT_ESTABLISHED',observationRows=80,decisionRows=1212,trackerRows=4824)
        self.write()
    def write(self):
        (self.folder/'experiment.json').write_text(json.dumps(self.meta))
        for name,header,rows in [('observations.csv',a.OBS,self.obs),('decision.csv',a.DEC,self.dec),('tracker.csv',a.RF,self.rf)]:
            with (self.folder/name).open('w',newline='') as f:
                w=csv.DictWriter(f,fieldnames=header); w.writeheader(); w.writerows(rows)
    def testValidCountsAndExclusiveSummaries(self):
        self.assertEqual(a.audit(self.folder,True)['trackerRows'],4824)
        a.audit(self.folder)
        with self.assertRaises(ValueError): a.audit(self.folder,True)
    def testEveryDecisionAndTrackerNumericField(self):
        for rows,header,keys,index in [(self.dec,a.DEC,('caseID','method','decisionTime_s'),1100),
                                       (self.rf,a.RF,('caseID','method','link','time_s'),4000)]:
            original=copy.deepcopy(rows)
            for field in header:
                if field in ('caseID','method','link'): continue
                changed=copy.deepcopy(original); value=changed[index][field]
                changed[index][field]=1 if a.math.isnan(float(value)) else value+1
                with self.subTest(field=field):
                    with self.assertRaises(ValueError): a.compare(changed,original,keys)
    def testChangedObservationClockAndIdentity(self):
        for field in a.OBS[1:]:
            changed=copy.deepcopy(self.obs); changed[0][field]+=1
            with self.assertRaises(ValueError): a.compare(changed,self.obs,('caseID','index'))
        for changed in (self.dec[:-1],self.dec+[self.dec[0]],self.dec[:-1]+[self.dec[0]]):
            with self.assertRaises(ValueError): a.compare(changed,self.dec,('caseID','method','decisionTime_s'))
    def testSummaryStatisticsAndGroups(self):
        a.audit(self.folder,True)
        for name in ('decision-summary.csv','RF-summary.csv'):
            p=self.folder/name; original=p.read_text()
            lines=list(csv.DictReader(original.splitlines())); header=list(lines[0]); lines[0][header[-1]]=str(float(lines[0][header[-1]])+1)
            with p.open('w',newline='') as f:
                w=csv.DictWriter(f,fieldnames=header); w.writeheader(); w.writerows(lines)
            with self.assertRaises(ValueError): a.audit(self.folder)
            p.write_text(original)
    def testNoSummaryFromCorruptRowsOrForgedMetadata(self):
        self.dec[0]['estimateE']=1000; self.write()
        with self.assertRaises(ValueError): a.audit(self.folder,True)
        self.assertFalse((self.folder/'decision-summary.csv').exists())
        self.meta['fittingAuthorized']=True; self.write()
        with self.assertRaises(ValueError): a.audit(self.folder,True)
    def testMalformedSchemaAndCells(self):
        p=self.folder/'tracker.csv'; original=p.read_text()
        p.write_text(original.replace('rxPower_dBm','fakeRx',1))
        with self.assertRaises(ValueError): a.audit(self.folder,True)
        lines=original.splitlines(); lines[1]+=',1'; p.write_text('\n'.join(lines)+'\n')
        with self.assertRaises(ValueError): a.audit(self.folder,True)
