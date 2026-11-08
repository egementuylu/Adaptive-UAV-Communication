import hashlib
import struct
import tempfile
import unittest
from pathlib import Path
from week05_recovery_confidence import inspect, audit


def fmt(tid=7, name=b'RAD', enc=b'Q', cols=b'TimeUS', size=11):
    return b'\xa3\x95\x80'+struct.pack('<BB4s16s64s',tid,size,name,enc,cols)


def record(t=10, tid=7):
    return b'\xa3\x95'+bytes([tid])+struct.pack('<Q',t)


class RecoveryConfidenceTests(unittest.TestCase):
    def test_prefix_and_recovery_never_approve(self):
        r=inspect(fmt()+record()+b'junk'+record(11)+record(12))
        self.assertEqual([c['records'] for c in r['chains']],[2,2])
        self.assertEqual(r['lastRAD']['classification'],'POST_RECOVERY_UNVERIFIED')
        self.assertFalse(r['approvedMask']); self.assertFalse(r['fittingAuthorized'])

    def test_header_inside_junk_remains_unverified(self):
        r=inspect(fmt()+b'x'+record()+b'z')
        self.assertEqual(r['lastRAD']['classification'],'POST_RECOVERY_UNVERIFIED')
        self.assertEqual(r['eof']['bytes'],1)

    def test_unknown_and_partial_markers(self):
        r=inspect(fmt()+b'\xa3\x95\xff'+record()+b'\xa3\x95')
        self.assertGreaterEqual(r['rejectedMarkerCount'],2)
        self.assertEqual(r['eof']['classification'],'EOF_UNVERIFIED')

    def test_truncated_record_is_not_candidate(self):
        self.assertIsNone(inspect(fmt()+record()[:-1])['lastRAD'])

    def test_payload_marker_not_boundary(self):
        r=inspect(fmt()+record(int.from_bytes(b'\xa3\x95\x07abcde','little')))
        self.assertEqual(r['counts']['RAD'],1); self.assertEqual(r['gaps'],[])

    def test_misleading_fmt(self):
        r=inspect(fmt(size=12)+record())
        self.assertIsNone(r['lastRAD']); self.assertEqual(r['schemaEvents'][0]['reason'],'MALFORMED_FMT')

    def test_redefinition_frozen(self):
        r=inspect(fmt()+fmt(name=b'BAT')+record())
        self.assertEqual(r['lastRAD']['type'],'RAD')
        self.assertEqual(r['lastRAD']['classification'],'POST_RECOVERY_UNVERIFIED')

    def test_post_gap_fmt_cannot_create_schema(self):
        r=inspect(fmt()+b'gap'+fmt(tid=8,name=b'BAT')+record(tid=8))
        self.assertNotIn('8',r['frozenSchemas']); self.assertNotIn('BAT',r['counts'])

    def test_eof_false_positive_no_endpoint(self):
        r=inspect(fmt()+b'junk'+record())
        self.assertEqual(r['eof']['bytes'],0)
        self.assertEqual(r['endpointStatus'],'BOUNDS_UNVERIFIED')
        self.assertEqual(r['lastRAD']['classification'],'POST_RECOVERY_UNVERIFIED')

    def test_exact_uint64_and_regression(self):
        r=inspect(fmt()+record(2**64-1)+record(1))
        self.assertEqual(r['clockAnomalies'][0]['TimeUSExact'],str(2**64-1))
        self.assertIn('REGRESSION_OR_REBOOT_UNRESOLVED',r['clockAnomalies'][1]['clockFlags'])

    def test_open_arm_never_closed_by_rad(self):
        r=inspect(fmt()+fmt(8,b'ARM',b'QB',b'TimeUS,ArmState',12)+
                  record(tid=8)+b'\x01'+record(20))
        self.assertEqual(r['armEvents'][0]['ArmState'],1)
        self.assertEqual(r['openARMStatus'],'UNRESOLVED_NO_ENDPOINT_ACCEPTANCE')

    def test_wrong_identity_size_and_hash(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/'synthetic'; p.write_bytes(b'bad')
            with self.assertRaisesRegex(ValueError,'SIZE'): audit(p,'B0')
            p.write_bytes(bytes(22515712))
            with self.assertRaisesRegex(ValueError,'HASH'): audit(p,'B0')


if __name__=='__main__': unittest.main()
