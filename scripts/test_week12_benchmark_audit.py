"""Tests for the independent W12-4 audit: the archived pack passes, and every
kind of tampering (a number, a status, a row, the manifest) is rejected."""
import csv
import json
import pathlib
import shutil
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import week12_benchmark_audit as a  # noqa: E402

PACK = a.ROOT / "evidence" / "week12-fixed-vs-adaptive-20261124"


class ArchivedPack(unittest.TestCase):
    def test_content_and_manifest(self):
        r = a.audit(PACK)
        self.assertEqual(r["status"], "PASS")
        self.assertEqual(r["converged"], 16)
        self.assertEqual(len(a.verify_manifest(PACK)), 7)

    def test_identity(self):
        sha = json.loads((PACK / "experiment.json").read_text(encoding="utf-8"))["sourceSHA"]
        known = subprocess.run(["git", "-C", str(a.ROOT), "cat-file", "-e", sha + "^{commit}"],
                               capture_output=True).returncode == 0
        if not known:
            self.skipTest("source commit not in this (shallow) clone; CLI audit fails closed instead")
        a.verify_identity(PACK)


class Tampering(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.p = pathlib.Path(self.tmp.name) / "pack"
        shutil.copytree(PACK, self.p)
        for f in self.p.iterdir():
            f.chmod(0o644)

    def tearDown(self):
        self.tmp.cleanup()

    def edit(self, name, row, key, value):
        path = self.p / name
        with open(path, newline="", encoding="utf-8") as f:
            rows = list(csv.DictReader(f))
            fields = list(rows[0].keys())
        rows[row][key] = value
        with open(path, "w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=fields, lineterminator="\n")
            w.writeheader()
            w.writerows(rows)

    def test_changed_metric_rejected(self):
        self.edit("summary.csv", 2, "dropped_bits", "0")   # bottleneck fixed: hide 1.28 Mbit drop
        with self.assertRaises(ValueError):
            a.audit(self.p)

    def test_changed_status_rejected(self):
        self.edit("events.csv", 0, "status", "INCREASE")
        with self.assertRaises(ValueError):
            a.audit(self.p)

    def test_changed_verdict_rejected(self):
        self.edit("convergence_verdict.csv", 2, "verdict", "NOT_CONVERGED")
        with self.assertRaises(ValueError):
            a.audit(self.p)

    def test_manifest_detects_any_edit(self):
        a.verify_manifest(self.p)
        self.edit("segments.csv", 5, "served_bits", "1")
        with self.assertRaises(ValueError):
            a.verify_manifest(self.p)


if __name__ == "__main__":
    unittest.main()
