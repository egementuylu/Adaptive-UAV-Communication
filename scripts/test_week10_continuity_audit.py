import copy
import csv
import json
import pathlib
import tempfile
import unittest
import week10_continuity_audit as a

class ContinuityTests(unittest.TestCase):
    def testHandEqualityAndEveryNumericField(self):
        _,rows=a.expected(); self.assertEqual(rows[4]['state'],'FRESH'); self.assertEqual(rows[5]['state'],'STALE')
        a.compare(rows,rows,('caseID','decisionTime_s'))
        for field in a.HEADER[1:-1]:
            changed=copy.deepcopy(rows); changed[4][field]+=1
            with self.assertRaises(ValueError): a.compare(changed,rows,('caseID','decisionTime_s'))
    def testUnavailableFutureIdentityAndState(self):
        _,rows=a.expected()
        for mode in ('unavailable','future','state','missing','duplicate','extra'):
            changed=copy.deepcopy(rows)
            if mode=='unavailable': changed[0]['receiveAge_s']=0
            elif mode=='future': changed[1]['latestReceiveTime_s']=3
            elif mode=='state': changed[0]['state']='FRESH'
            elif mode=='missing': changed.pop()
            elif mode=='duplicate': changed[-1]=changed[0]
            else: changed.append(changed[0])
            with self.assertRaises(ValueError): a.compare(changed,rows,('caseID','decisionTime_s'))
    def testActualSchemaAndMetadata(self):
        with tempfile.TemporaryDirectory() as tmp:
            p=pathlib.Path(tmp); rec,rows=a.expected()
            meta=dict(schemaVersion=1,designID='W10-RECEIVE-CONTINUITY-V1',sourceSHA='a'*40,sourceTree='b'*40,
                      inputProvenance='ASSUMED',outputProvenance='DERIVED',fittingAuthorized=False,
                      approvedMeasurements=0,hardwareApplicability='NOT_ESTABLISHED',receptionRows=8,decisionRows=22)
            (p/'experiment.json').write_text(json.dumps(meta))
            for name,header,data in [('receipts.csv',a.RECEIPTS,rec),('continuity.csv',a.HEADER,rows)]:
                with (p/name).open('w',newline='') as f:
                    w=csv.DictWriter(f,fieldnames=header); w.writeheader(); w.writerows(data)
            a.audit(p)
            file=p/'continuity.csv'; original=file.read_text(); file.write_text(original.replace('receiveAge_s','fakeAge',1))
            with self.assertRaises(ValueError): a.audit(p)
            file.write_text(original); meta['approvedMeasurements']=True; (p/'experiment.json').write_text(json.dumps(meta))
            with self.assertRaises(ValueError): a.audit(p)
