import copy
import unittest
import week09_kalman_audit as a

class KalmanReplayTests(unittest.TestCase):
    def testValid(self):
        a.compare(a.expected_rows())
    def testEveryStateAndCovarianceCell(self):
        for field in ('positionEnu_m','velocityEnu_m_s','covariance'):
            for i in range(6 if field=='covariance' else 3):
                for j in (range(6) if field=='covariance' else [None]):
                    rows=copy.deepcopy(a.expected_rows())
                    if j is None: rows[3][field][i]+=1
                    else: rows[3][field][i][j]+=1
                    with self.assertRaises(ValueError): a.compare(rows)
    def testUnavailableFutureSchemaDuplicate(self):
        for mode in ('unavailable','future','schema','duplicate','missing','extra'):
            rows=a.expected_rows()
            if mode=='unavailable': rows[0]['positionEnu_m']=[0,0,0]
            elif mode=='future': rows[1]['latestObservationIndex']=3
            elif mode=='schema': rows[0]['extra']=1
            elif mode=='duplicate': rows[-1]=rows[0]
            elif mode=='missing': rows.pop()
            else: rows.append(rows[0])
            with self.assertRaises(ValueError): a.compare(rows)
