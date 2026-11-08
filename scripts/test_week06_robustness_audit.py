import copy
import math
import unittest
from week06_robustness_audit import check_run


def fixture(n=3):
    b=20*math.log10(4*math.pi*10*900e6/299792458)
    rows=[]
    for t in range(48):
        role,block=('CALIBRATION','cal') if t<16 else (('GUARD','guard') if t<20 else (('HOLDOUT','hold') if t<44 else ('EXCLUDED','excluded')))
        x=t+1
        rows.append(dict(time_s=str(t),role=role,blockId=block,distance_m=str(10*10**(x/10)),
                         observed_dB=str(b+n*x),fittedPrediction_dB=str(b+n*x if n>0 else float('nan')),
                         fsplPrediction_dB=str(b+2*x)))
    run=dict(linkId='telemetry900',status='FIT_OK' if n>0 else 'REJECTED_NONPOSITIVE_EXPONENT',
             exponent=str(n if n>0 else float('nan')),slopeSensitivity_per_dB=str(1/math.sqrt(sum(x*x for x in range(1,17)))),
             maxCalibrationDistance_m=rows[15]['distance_m'],maxHoldoutDistance_m=rows[43]['distance_m'],
             calibrationRMSE_dB='0',holdoutRMSE_dB='0',holdoutMAE_dB='0',holdoutBias_dB='0',
             fsplHoldoutRMSE_dB=str(abs(2-n)*math.sqrt(sum(x*x for x in range(21,45))/24)))
    if n<=0:
        for key in ['calibrationRMSE_dB','holdoutRMSE_dB','holdoutMAE_dB','holdoutBias_dB']: run[key]='nan'
    return rows,run


class RobustnessAuditTests(unittest.TestCase):
    def test_hand_constructed_fit_and_failure(self):
        for n in [3,-1]: check_run(*fixture(n))

    def test_forged_predictions_and_partitions(self):
        for field,value in [('role','CALIBRATION'),('blockId','cal'),('time_s','0'),
                            ('fittedPrediction_dB','nan'),('fsplPrediction_dB','0')]:
            rows,run=fixture(); rows[20][field]=value
            with self.subTest(field=field), self.assertRaises(ValueError): check_run(rows,run)

    def test_failure_cannot_be_silently_scored(self):
        rows,run=fixture(-1); run['holdoutRMSE_dB']='0'
        with self.assertRaises(ValueError): check_run(rows,run)
        rows,run=fixture(); run['exponent']='2'
        with self.assertRaises(ValueError): check_run(rows,run)
