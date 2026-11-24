"""Tests that the W12-3 kernel preview audit accepts a correct pack and rejects tampering."""
import csv
import json
import math
import pathlib
import subprocess
import tempfile
import unittest

import week12_kernel_preview_audit as a


class KernelPreviewAuditTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.p = pathlib.Path(self.temp.name)
        self.rows = a.expected()
        for key, rows in self.rows.items():
            self.write(key, rows)
        self.meta = dict(schemaVersion=1, designID="W12-KERNEL-PREVIEW-V1",
                         benchmarkDesignID="W12-BENCHMARK-PRECOMMIT-V1", scope=a.SCOPE,
                         sourceSHA="a" * 40, sourceTree="b" * 40, inputProvenance="ASSUMED",
                         outputProvenance="DERIVED", approvedMeasurements=0, fittingAuthorized=False,
                         hardwareApplicability="NOT_ESTABLISHED", truthRows=len(self.rows["truth"]),
                         probeRows=len(self.rows["probes"]), decisionRows=len(self.rows["decisions"]))
        self.save()

    def write(self, key, rows):
        with (self.p / (key + ".csv")).open("w", newline="") as f:
            w = csv.DictWriter(f, fieldnames=a.SCHEMA[key])
            w.writeheader()
            w.writerows(rows)

    def save(self):
        (self.p / "experiment.json").write_text(json.dumps(self.meta))

    def testValidPackPasses(self):
        r = a.audit(self.p)
        self.assertEqual(r["status"], "PASS")
        self.assertEqual((r["truthRows"], r["probeRows"], r["decisionRows"]), (23, 160, 155))

    def testPrecommittedEventsAppear(self):
        # The same golden events as testKernelLevelGoldenEvents (MATLAB).
        d = [r for r in self.rows["decisions"] if r["caseID"] == "bottleneck" and r["bitrate_bps"] != r["previous_bps"]]
        self.assertEqual([(r["arrivalTime_s"], r["bitrate_bps"]) for r in d],
                         [(8.25, 2e6), (9.25, 1e6), (15.25, 2e6), (18.25, 3e6)])
        late = [r for r in self.rows["decisions"] if r["afterHorizon"] == 1]
        self.assertTrue(late and all(r["arrivalTime_s"] == 20.25 for r in late))

    def testUnknownIsNeverKnown(self):
        for r in self.rows["decisions"]:
            if r["status"] == "UNKNOWN":
                self.assertTrue(math.isnan(r["payloadBudget_bps"]))
                self.assertEqual(r["budgetStatus"], "UNKNOWN")
                self.assertEqual(r["bitrate_bps"], 0)

    def testEveryFieldIsChecked(self):
        for key, rows in self.rows.items():
            for field, value in rows[0].items():
                changed = [dict(r) for r in rows]
                changed[0][field] = "wrong" if isinstance(value, str) else 123456789
                self.write(key, changed)
                with self.assertRaises(ValueError):
                    a.audit(self.p)
            self.write(key, rows)

    def testDroppedRowRejected(self):
        self.write("decisions", self.rows["decisions"][:-1])
        with self.assertRaises(ValueError):
            a.audit(self.p)

    def testMetadataAdmission(self):
        for key, value in [("fittingAuthorized", True), ("approvedMeasurements", True),
                           ("inputProvenance", "MEASURED"), ("sourceSHA", "main"),
                           ("scope", "W12_4_RESULT"), ("decisionRows", 154)]:
            old = self.meta[key]
            self.meta[key] = value
            self.save()
            with self.assertRaises(ValueError):
                a.audit(self.p)
            self.meta[key] = old
        self.save()

    def testSchemaRejected(self):
        p = self.p / "probes.csv"
        p.write_text(p.read_text().replace("served_bits", "wrong", 1))
        with self.assertRaises(ValueError):
            a.audit(self.p)

    def testManifestHashesEveryFile(self):
        digest = a.write_manifest(self.p)
        self.assertEqual(sorted(digest), [".gitattributes", "decisions.csv", "experiment.json", "probes.csv", "truth.csv"])
        self.assertTrue(all(len(h) == 64 for h in digest.values()))

    def testManifestNormalizesCrlf(self):
        p = self.p / "truth.csv"
        p.write_bytes(p.read_bytes().replace(b"\r\n", b"\n").replace(b"\n", b"\r\n"))
        a.write_manifest(self.p)
        self.assertNotIn(b"\r\n", p.read_bytes())
        self.assertEqual(a.audit(self.p)["status"], "PASS")

    def testManifestDetectsTamperedIdentity(self):
        # Regression: editing sourceSHA/sourceTree after archiving used to PASS.
        a.write_manifest(self.p)
        a.verify_manifest(self.p)
        self.meta["sourceSHA"], self.meta["sourceTree"] = "0" * 40, "f" * 40
        self.save()
        self.assertEqual(a.audit(self.p)["status"], "PASS")  # row content alone cannot see it
        with self.assertRaises(ValueError):
            a.verify_manifest(self.p)

    def testManifestFileSetEnforced(self):
        a.write_manifest(self.p)
        (self.p / "extra.csv").write_text("x\n")
        with self.assertRaises(ValueError):
            a.verify_manifest(self.p)
        (self.p / "extra.csv").unlink()
        (self.p / "truth.csv").unlink()
        with self.assertRaises(ValueError):
            a.verify_manifest(self.p)

    def testMissingManifestRejected(self):
        with self.assertRaises(ValueError):
            a.verify_manifest(self.p)

    def testIdentityMustMatchGitCommitTree(self):
        repo = pathlib.Path(self.temp.name) / "repo"
        repo.mkdir()
        git = lambda *x: subprocess.run(["git", "-C", str(repo), "-c", "user.name=t", "-c", "user.email=t@t", *x],
                                        check=True, capture_output=True, text=True).stdout.strip()
        git("init", "-q")
        (repo / "f.txt").write_text("x\n")
        git("add", "f.txt")
        git("commit", "-q", "-m", "c")
        sha, tree = git("rev-parse", "HEAD"), git("rev-parse", "HEAD^{tree}")
        self.meta["sourceSHA"], self.meta["sourceTree"] = sha, tree
        self.save()
        self.assertEqual(a.verify_identity(self.p, repo)["sourceTree"], tree)
        for bad in (dict(sourceTree="f" * 40), dict(sourceSHA="0" * 40), dict(sourceSHA=tree)):
            meta = dict(self.meta, **bad)
            (self.p / "experiment.json").write_text(json.dumps(meta))
            with self.assertRaises(ValueError):
                a.verify_identity(self.p, repo)


class ArchivedPackTests(unittest.TestCase):
    """The committed W12-3 pack must still verify against its own manifest and the expected rows."""
    PACK = a.ROOT / "evidence" / "week12-kernel-preview-20261119"

    def testArchivedPackContentAndManifest(self):
        self.assertEqual(a.audit(self.PACK)["status"], "PASS")
        self.assertEqual(len(a.verify_manifest(self.PACK)), 5)

    def testArchivedPackIdentity(self):
        sha = json.loads((self.PACK / "experiment.json").read_text(encoding="utf-8"))["sourceSHA"]
        known = subprocess.run(["git", "-C", str(a.ROOT), "cat-file", "-e", sha + "^{commit}"],
                               capture_output=True).returncode == 0
        if not known:
            self.skipTest("source commit not in this (shallow) clone; CLI audit fails closed instead")
        a.verify_identity(self.PACK)


if __name__ == "__main__":
    unittest.main()
