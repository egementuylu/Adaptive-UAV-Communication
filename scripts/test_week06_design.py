import json
import math
import tempfile
import unittest
from pathlib import Path
from week06_design import legacy,load,labels,indices
from week06_model_audit import check


class DesignTests(unittest.TestCase):
    def test_covariance_quadratic_oracle(self):
        from week06_covariance_diagnostic import quadratic
        self.assertAlmostEqual(quadratic([1,-1],0.9),0.2)
        self.assertAlmostEqual(quadratic([1,2,-3],0),14)
        self.assertAlmostEqual(quadratic([1,2,-3],1),0)

    def test_changed_reference_frequency_and_partition(self):
        d=legacy(True); d.update(referenceDistance_m=20,frequencies_Hz=[915e6,5600e6],partitionCounts=[5,1,6,0])
        b=20*math.log10(4*math.pi*20*915e6/299792458)
        total,cal,hold=indices(d); x=list(range(1,total+1)); rows=[]
        for i,(role,block) in enumerate(labels(d)):
            y=b+3*x[i]
            rows.append(dict(time_s=str(i),role=role,blockId=block,distance_m=str(20*10**(x[i]/10)),
                observed_dB=str(y),fittedPrediction_dB=str(y),floatingPrediction_dB=str(y),fsplPrediction_dB=str(b+2*x[i])))
        mx=3; ss=10; ncal=5
        r=dict(linkId='telemetry900',fixedStatus='FIT_OK',floatingStatus='FIT_OK',fixedExponent=3,floatingExponent=3,
               fixedCalRMSE_dB=0,fixedHoldoutRMSE_dB=0,floatingCalRMSE_dB=0,floatingHoldoutRMSE_dB=0,
               floatingOffset_dB=0,floatingHoldoutBias_dB=0,
               floatingMaxHoldoutSensitivity=max(math.sqrt(1/ncal+(x[i]-mx)**2/ss) for i in hold),
               fsplHoldoutRMSE_dB=math.sqrt(sum(x[i]**2 for i in hold)/len(hold)))
        check(rows,r,d)
        with self.assertRaises(ValueError): check(rows,r,legacy(True))

    def test_v2_requires_serialized_design(self):
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp)/'experiment.json'
            p.write_text(json.dumps(dict(schemaVersion=2,designRef='x')))
            with self.assertRaises(ValueError): load(tmp,True)
            d=legacy(True); p.write_text(json.dumps(dict(schemaVersion=2,designRef=d['designId'],design=d)))
            self.assertEqual(load(tmp,True,verify_source=False),d)

    def test_serialized_design_matches_exact_source_config(self):
        import subprocess
        from week06_design import verify_committed_design
        root=Path(__file__).resolve().parents[1]
        sha=subprocess.check_output(['git','-c',f'safe.directory={root}','rev-parse','HEAD'],cwd=root,text=True).strip()
        config=json.loads(subprocess.check_output(['git','-c',f'safe.directory={root}','show',
            sha+':config/week06_robustness_design.json'],cwd=root))
        config['seeds']=config['comparisonSeeds']; config['designId']=config['comparisonDesignId']
        verify_committed_design(dict(testedSourceSHA=sha),config,True)
        config['referenceDistance_m']+=1
        with self.assertRaises(ValueError): verify_committed_design(dict(testedSourceSHA=sha),config,True)
