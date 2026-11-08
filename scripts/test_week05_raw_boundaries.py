import struct
import tempfile
import unittest
from pathlib import Path
from week05_raw_boundaries import audit, scan


def fmt(size=11, enc=b'Q', cols=b'TimeUS'):
    return b'\xa3\x95\x80'+bytes([7, size])+b'RAD\0'+enc.ljust(16,b'\0')+cols.ljust(64,b'\0')


def rad(t=10):
    return b'\xa3\x95\x07'+struct.pack('<Q',t)


class RawBoundaryTests(unittest.TestCase):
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


if __name__ == '__main__':
    unittest.main()
