import csv
import json
import pathlib
import tempfile
import unittest
import week09_baseline_audit as a

class ReplayTests(unittest.TestCase):
    def setUp(self):
        tmp=tempfile.TemporaryDirectory(); self.addCleanup(tmp.cleanup)
        self.folder=pathlib.Path(tmp.name)
        self.obs,self.dec=a.expected()
        self.meta=dict(schemaVersion=1,designID='W9-CAUSAL-REPLAY-V1',sourceSHA='a'*40,
                       sourceTree='b'*40,inputProvenance='ASSUMED',outputProvenance='DERIVED',
                       fittingAuthorized=False,approvedMeasurements=0,hardwareApplicability='NOT_ESTABLISHED',
                       observationRows=8,decisionRows=17)
        self.write()
    def write(self):
        (self.folder/'experiment.json').write_text(json.dumps(self.meta))
        for name,rows,header in [('observations',self.obs,a.OBS),('decisions',self.dec,a.DEC)]:
            with (self.folder/(name+'.csv')).open('w',newline='') as stream:
                writer=csv.DictWriter(stream,fieldnames=header); writer.writeheader(); writer.writerows(rows)
    def testValidAndKnownHandValues(self):
        self.assertEqual(a.audit(self.folder)['decisionRows'],17)
        self.assertEqual(self.dec[3]['cvE'],1012.5)
        self.assertEqual(self.dec[11]['positionAge_s'],15)
    def testTamperEveryNumericColumn(self):
        for field in a.DEC[1:]:
            with self.subTest(field=field):
                self.obs,self.dec=a.expected(); self.dec[3][field]+=1; self.write()
                with self.assertRaises(ValueError): a.audit(self.folder)
    def testChangedObservationAndArrival(self):
        for field in a.OBS[1:]:
            self.obs,self.dec=a.expected(); self.obs[0][field]+=1; self.write()
            with self.assertRaises(ValueError): a.audit(self.folder)
    def testMissingDuplicateExtraAndLabel(self):
        for mode in ('missing','duplicate','extra','label'):
            self.obs,self.dec=a.expected()
            if mode=='missing': self.dec.pop()
            elif mode=='duplicate': self.dec[-1]=self.dec[0]
            elif mode=='extra': self.dec.append(self.dec[0])
            else: self.dec[0]['caseID']='forged'
            self.write()
            with self.assertRaises(ValueError): a.audit(self.folder)
    def testFutureLeakAndUnavailableSubstitution(self):
        self.dec[0]['cvE']=1002; self.write()
        with self.assertRaises(ValueError): a.audit(self.folder)
        self.dec[0]['cvE']=float('inf'); self.write()
        with self.assertRaises(ValueError): a.audit(self.folder)
    def testMetadataAndSchema(self):
        self.meta['fittingAuthorized']=True; self.write()
        with self.assertRaises(ValueError): a.audit(self.folder)
        self.meta['fittingAuthorized']=False; self.write()
        p=self.folder/'decisions.csv'; p.write_text(p.read_text().replace('heldE','heldEast'))
        with self.assertRaises(ValueError): a.audit(self.folder)
    def testSurplusCells(self):
        p=self.folder/'decisions.csv'; lines=p.read_text().splitlines(); lines[1]+=',1'; p.write_text('\n'.join(lines)+'\n')
        with self.assertRaises(ValueError): a.audit(self.folder)
