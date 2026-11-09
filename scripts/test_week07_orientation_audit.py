import csv,json,pathlib,shutil,tempfile,unittest
from week07_orientation_audit import audit

class OrientationAuditTests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(); self.addCleanup(self.tmp.cleanup)
        self.path=pathlib.Path(self.tmp.name)
        src=pathlib.Path(__file__).resolve().parents[1]/'evidence/week07-orientation-20261109'
        for name in ('orientation.csv','experiment.json'):
            shutil.copyfile(src/name,self.path/name)
    def test_actual_matlab_archive(self):
        self.assertEqual(audit(self.path)['rows'],94)
    def mutate(self,kind):
        p=self.path/'orientation.csv'
        with p.open(newline='') as f:
            reader=csv.DictReader(f); fields=reader.fieldnames; rows=list(reader)
        if kind=='missing': rows.pop()
        if kind=='duplicate': rows[1]=rows[0].copy()
        if kind=='link': rows[1]['link']='telemetry'
        if kind=='gain': rows[0]['gain_dBi']='9'
        if kind=='geometry': rows[0]['pan_deg']='1'
        if kind=='nan': rows[0]['gain_dBi']='NaN'
        with p.open('w',newline='') as f:
            w=csv.DictWriter(f,fieldnames=fields); w.writeheader(); w.writerows(rows)
        with self.assertRaises(AssertionError): audit(self.path)
    def test_missing(self): self.mutate('missing')
    def test_duplicate(self): self.mutate('duplicate')
    def test_link(self): self.mutate('link')
    def test_gain(self): self.mutate('gain')
    def test_geometry(self): self.mutate('geometry')
    def test_nonfinite(self): self.mutate('nan')
    def test_forged_admission(self):
        p=self.path/'experiment.json'; meta=json.loads(p.read_text())
        meta['fittingAuthorized']=True; p.write_text(json.dumps(meta))
        with self.assertRaises(AssertionError): audit(self.path)
