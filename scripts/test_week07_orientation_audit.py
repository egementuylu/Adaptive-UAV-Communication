import csv,json,pathlib,shutil,tempfile,unittest,subprocess,sys
from week07_orientation_audit import audit, angular_loss

class OrientationAuditTests(unittest.TestCase):
    def test_asymmetric_beamwidth_axes(self):
        self.assertAlmostEqual(angular_loss(0,5,30,10),3)
        self.assertAlmostEqual(angular_loss(15,0,30,10),3)
        self.assertAlmostEqual(angular_loss(0,5,10,30),1/3)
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
    def test_optimized_python_rejected(self):
        script=pathlib.Path(__file__).with_name('week07_orientation_audit.py')
        p=subprocess.run([sys.executable,'-O',str(script),str(self.path)],capture_output=True,text=True)
        self.assertNotEqual(p.returncode,0)
        self.assertIn('without -O',p.stderr)
    def test_duplicate_header_rejected(self):
        p=self.path/'orientation.csv'
        p.write_text(p.read_text().replace('gain_dBi,attenuation_dB','gain_dBi,gain_dBi',1))
        with self.assertRaises(AssertionError): audit(self.path)
    def test_extra_value_rejected(self):
        p=self.path/'orientation.csv'; lines=p.read_text().splitlines()
        lines[1]+=',unexpected'; p.write_text('\n'.join(lines)+'\n')
        with self.assertRaises(AssertionError): audit(self.path)
