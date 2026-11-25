"""Tests for the CP W14 003 hand-operator sensitivity audit."""
import pathlib
import shutil
import tempfile
import unittest

import week14_manual_sensitivity_audit as a

PACK = pathlib.Path(__file__).resolve().parents[1] / "evidence" / "week14-manual-sensitivity-20261125"


class ManualSensitivityAuditTests(unittest.TestCase):
    def test_archived_pack(self):
        r = a.audit(PACK)
        self.assertEqual((r["runs"], r["cells"]), (540, 27))
        self.assertEqual(len(a.verify_manifest(PACK)), 4)   # 3 files + .gitattributes

    def test_p95_nearest_rank(self):
        self.assertEqual(a.p95(list(range(1, 21))), 19)    # ceil(0.95*20) = 19th value
        self.assertEqual(a.p95([5.0]), 5.0)

    def _tampered(self, name, old, new):
        d = pathlib.Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, d)
        for f in PACK.iterdir():
            shutil.copy(f, d / f.name)
        text = (d / name).read_text(encoding="utf-8")
        self.assertIn(old, text)
        (d / name).write_text(text.replace(old, new, 1), encoding="utf-8")
        return d

    def test_changed_cell_statistic_rejected(self):
        line = (PACK / "cells.csv").read_text(encoding="utf-8").splitlines()[1]
        field = line.split(",")[4]
        d = self._tampered("cells.csv", "," + field + ",", "," + str(float(field) + 1) + ",")
        with self.assertRaises(AssertionError):
            a.audit(d)

    def test_missing_run_rejected(self):
        line = (PACK / "runs.csv").read_text(encoding="utf-8").splitlines()[5]
        d = self._tampered("runs.csv", line + "\n", "")
        with self.assertRaises(AssertionError):
            a.audit(d)


if __name__ == "__main__":
    unittest.main()
