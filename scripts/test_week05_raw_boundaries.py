import struct
import tempfile
import unittest
import hashlib
from unittest.mock import patch
from pathlib import Path
from week05_raw_boundaries import audit, scan, EXPECTED, canonical_identities


def fmt(size=11, enc=b'Q', cols=b'TimeUS'):
    return b'\xa3\x95\x80'+bytes([7, size])+b'RAD\0'+enc.ljust(16,b'\0')+cols.ljust(64,b'\0')


def rad(t=10):
    return b'\xa3\x95\x07'+struct.pack('<Q',t)


class RawBoundaryTests(unittest.TestCase):
    def test_canonical_fmt_self_definition_is_not_corruption(self):
        own=b'\xa3\x95\x80'+bytes([128,89])+b'FMT\0'+b'BBnNZ'.ljust(16,b'\0')+b'Type,Length,Name,Format,Columns'.ljust(64,b'\0')
        r=scan(own+fmt()+rad())
        self.assertEqual(r['rejectedFormats'],[])
        self.assertFalse(r['selectedRecords'][0]['recoveryTainted'])

    def test_noncanonical_reserved_definition_is_tainted(self):
        bad=fmt().replace(bytes([7,11]),bytes([128,11]),1)
        r=scan(bad+fmt()+rad())
        self.assertEqual(len(r['rejectedFormats']),1)
        self.assertTrue(r['selectedRecords'][0]['recoveryTainted'])

    def audit_fixture(self, data):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/'fixture'; p.write_bytes(data)
            return audit(p,'B0',expected=(len(data),hashlib.sha256(data).hexdigest().upper()))

    def test_pass_eof_and_open_arm_stay_unverified(self):
        r=self.audit_fixture(fmt()+rad()+b'tail')
        self.assertEqual(r['rawVerification'],'PASS')
        self.assertEqual(r['lastRAD']['end'],100)
        self.assertEqual(r['lastRADToPhysicalEOFBytes'],4)
        self.assertEqual(r['endpointStatus'],'BOUNDS_UNVERIFIED')
        self.assertEqual(r['approvedMeasurements'],0)
        self.assertFalse(r['fittingAuthorized'])

    def test_same_size_wrong_hash(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/'fixture'; p.write_bytes(rad())
            self.assertEqual(audit(p,'B0',expected=(11,'0'*64))['status'],'IDENTITY_MISMATCH')

    def test_ingestion_changes_between_reads(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/'fixture'; data=fmt()+rad();p.write_bytes(data)
            original=Path.open; calls=[]
            def changing(path,*a,**kw):
                if path==p:
                    calls.append(1)
                    if len(calls)==2:
                        with original(path,'wb') as f: f.write(fmt()+rad(99))
                return original(path,*a,**kw)
            with patch.object(Path,'open',changing):
                self.assertEqual(audit(p,'B0',expected=(len(data),hashlib.sha256(data).hexdigest().upper()))['status'],'INGESTION_CHANGED')

    def test_size_rejected_before_open(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/'fixture';p.write_bytes(b'x')
            with patch.object(Path,'open',side_effect=AssertionError('must not open')):
                self.assertEqual(audit(p,'B0')['status'],'IDENTITY_MISMATCH')

    def test_invalid_redefinition_is_reported_and_tainted(self):
        r=scan(fmt()+rad()+fmt(enc=b'!')+rad())
        self.assertEqual(r['rejectedFormats'][0]['offset'],100)
        self.assertTrue(r['selectedRecords'][-1]['recoveryTainted'])

    def test_valid_conflict_is_reported(self):
        r=scan(fmt()+rad()+fmt(size=12,enc=b'QB',cols=b'TimeUS,X'))
        self.assertEqual(r['formatWarnings'][0]['reason'],'FMT_CHANGED')

    def test_duplicate_name_does_not_replace_primary_rad(self):
        second=fmt().replace(bytes([7,11]),bytes([10,11]),1)
        r=self.audit_fixture(fmt()+rad(5)+second+rad(999).replace(b'\x07',b'\x0a',1))
        self.assertEqual(r['lastRAD']['typeId'],7)
        self.assertEqual(r['lastRAD']['TimeUS'],5)
        self.assertEqual(r['formatWarnings'][0]['reason'],'DUPLICATE_TYPE_NAME')

    def test_final_forward_jump_and_regression(self):
        r=self.audit_fixture(fmt()+rad(10)+rad(5)+rad(100_000_000))
        self.assertTrue(any('REGRESSION' in x['reasons'] for x in r['clockAnomalies']))
        # Separate normal reference followed by a final jump.
        r=self.audit_fixture(fmt()+rad(10)+rad(100_000_000))
        self.assertIn('FORWARD_FROM_UNTAINTED_REFERENCE',r['clockAnomalies'][-1]['reasons'])

    def test_corrupt_last_rad_cannot_hide_other_type_final_jump(self):
        att=fmt().replace(bytes([7,11]),bytes([8,11]),1).replace(b'RAD\0',b'ATT\0')
        r=self.audit_fixture(fmt()+att+rad(10**18)+rad(1).replace(b'\x07',b'\x08',1)+rad(10**17).replace(b'\x07',b'\x08',1))
        self.assertTrue(any(x['current']['type']=='ATT' for x in r['clockAnomalies']))
        self.assertEqual(r['lastRAD']['TimeUSExact'],str(10**18))

    def test_config_is_single_identity_source(self):
        self.assertEqual(EXPECTED,canonical_identities())

    def test_pass_without_rad(self):
        self.assertIsNone(self.audit_fixture(fmt())['lastRAD'])

    def test_missing_blocks(self):
        r=audit(None,'B0')
        self.assertEqual(r['status'],'RAW_MISSING')
        self.assertFalse(r['fittingAuthorized'])

    def test_identity_mismatch(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/'fixture';p.write_bytes(fmt()+rad())
            self.assertEqual(audit(p,'B0')['status'],'IDENTITY_MISMATCH')

    def test_contiguous_offsets(self):
        r=scan(fmt()+rad()+rad(20))
        self.assertEqual([(x['start'],x['end']) for x in r['selectedRecords']],[(89,100),(100,111)])
        self.assertFalse(r['selectedRecords'][-1]['recoveryTainted'])

    def test_corruption_taints_all_recovery(self):
        r=scan(fmt()+rad()+b'broken'+rad()+rad())
        self.assertEqual(r['unverifiedSpans'],[[100,106]])
        self.assertTrue(r['selectedRecords'][-1]['recoveryTainted'])

    def test_payload_marker_is_not_boundary(self):
        r=scan(fmt()+rad(int.from_bytes(b'\xa3\x95\x07\0\0\0\0\0','little'))+rad())
        self.assertEqual(r['counts']['RAD'],2)
        self.assertEqual(r['unverifiedSpans'],[])

    def test_unknown_id(self):
        self.assertEqual(scan(fmt()+b'\xa3\x95\xff'+rad())['unverifiedSpans'],[[89,92]])

    def test_truncated_tail(self):
        r=scan(fmt()+rad()+rad()[:-1])
        self.assertEqual(r['counts']['RAD'],1)
        self.assertEqual(r['unverifiedSpans'],[[100,110]])

    def test_invalid_fmt_length(self):
        self.assertNotIn('RAD',scan(fmt(size=12)+rad())['counts'])

    def test_truncated_fmt(self):
        self.assertEqual(scan(fmt()[:-1])['unverifiedSpans'],[[0,88]])

    def test_clock_regression_preserved_not_repaired(self):
        self.assertEqual([r['TimeUS'] for r in scan(fmt()+rad(20)+rad(1))['selectedRecords']],[20,1])

    def test_header_only_tail(self):
        self.assertEqual(scan(fmt()+b'\xa3\x95')['unverifiedSpans'],[[89,91]])

    # Review R-3/R-4 (2026-11-08): forward rule after taint and logging pauses.
    def arm_fmt(self):
        return (b'\xa3\x95\x80'+bytes([9, 18])+b'ARM\0'+b'QBIBB'.ljust(16,b'\0')
                +b'TimeUS,ArmState,ArmChecks,Forced,Method'.ljust(64,b'\0'))

    def arm(self, t, state):
        return b'\xa3\x95\x09'+struct.pack('<QBIBB', t, state, 0, 0, 2)

    def test_post_recovery_forward_spike_is_reported(self):
        r=self.audit_fixture(fmt()+rad(1_000_000)+b'gap'+rad(2_000_000)+rad(10**12)+rad(3_000_000)+rad(10**12+5))
        spikes=[x for x in r['clockAnomalies'] if 'FORWARD_FROM_TAINTED_OR_ANOMALOUS_REFERENCE' in x['reasons']]
        self.assertEqual([x['current']['TimeUS'] for x in spikes],[10**12,10**12+5])

    def test_disarmed_logging_pause_is_not_clock_anomaly(self):
        data=fmt()+self.arm_fmt()+rad(1_000_000)+self.arm(2_000_000,0)+self.arm(200_000_000,1)+rad(200_100_000)
        r=self.audit_fixture(data)
        self.assertEqual(r['clockAnomalies'],[])
        self.assertEqual(r['loggingPauseCandidates'][0]['armOnTimeUS'],[200_000_000])

    def test_forward_jump_without_arm_on_stays_anomaly(self):
        r=self.audit_fixture(fmt()+self.arm_fmt()+rad(1_000_000)+rad(200_100_000))
        self.assertEqual(r['loggingPauseCandidates'],[])
        self.assertIn('FORWARD_FROM_UNTAINTED_REFERENCE',r['clockAnomalies'][0]['reasons'])

    def test_sparse_event_types_have_no_forward_rule(self):
        r=self.audit_fixture(fmt()+self.arm_fmt()+self.arm(1_000_000,1)+self.arm(500_000_000,0))
        self.assertEqual(r['clockAnomalies'],[])


if __name__ == '__main__':
    unittest.main()
