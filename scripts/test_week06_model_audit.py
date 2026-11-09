import math
import unittest
from test_week06_robustness_audit import fixture
from week06_model_audit import check


def model_fixture():
    rows,r=fixture()
    for a in rows: a['floatingPrediction_dB']=a['fittedPrediction_dB']
    m=dict(linkId='telemetry900',fixedStatus='FIT_OK',floatingStatus='FIT_OK',
           fixedExponent='3',floatingExponent='3',fixedCalRMSE_dB='0',fixedHoldoutRMSE_dB='0',
           floatingCalRMSE_dB='0',floatingHoldoutRMSE_dB='0',floatingHoldoutBias_dB='0',
           floatingOffset_dB='0',fsplHoldoutRMSE_dB=r['fsplHoldoutRMSE_dB'])
    mx=8.5; ss=sum((i-mx)**2 for i in range(1,17))
    m['floatingMaxHoldoutSensitivity']=str(max(math.sqrt(1/16+(i-mx)**2/ss) for i in range(21,45)))
    return rows,m


class ModelAuditTests(unittest.TestCase):
    def test_hand_oracle(self): check(*model_fixture())
    def test_corruption_rejected(self):
        for key in ['floatingExponent','floatingOffset_dB','floatingHoldoutRMSE_dB','floatingMaxHoldoutSensitivity']:
            a,r=model_fixture(); r[key]='123'
            with self.subTest(key=key),self.assertRaises(ValueError): check(a,r)
    def test_leakage_rejected(self):
        a,r=model_fixture(); a[20]['role']='CALIBRATION'
        with self.assertRaises(ValueError): check(a,r)
