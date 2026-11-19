"""W12-3 registry rows stay identical to the frozen benchmark config.

Checks that every PARAMETER_REGISTRY row backed by SRC-036 points into
config/week12_benchmark_design.json and has exactly the config value, that
SRC-036 records the size and SHA-256 of the committed (LF) config bytes, that
every precommitted setting and every non-trivial case has a row, and that the
values inherited from Week 11 still equal the Week 11 rows P-103..P-116.
"""
import csv
import hashlib
import json
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
CONFIG = "config/week12_benchmark_design.json"
SOURCE = "SRC-036"


def rows(name):
    with (ROOT / name).open(encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def resolve(cfg, pointer):
    """JSON pointer with one extension: 'cases[caseID=x]' selects a case."""
    node = cfg
    for part in pointer.split("/"):
        m = re.fullmatch(r"(\w+)\[caseID=(\w+)\]", part)
        if m:
            node = next(c for c in node[m.group(1)] if c["caseID"] == m.group(2))
        else:
            node = node[part]
    return node


class Week12RegistryTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.lf = (ROOT / CONFIG).read_bytes().replace(b"\r\n", b"\n")
        cls.cfg = json.loads(cls.lf)
        cls.params = [r for r in rows("PARAMETER_REGISTRY.csv") if r["source_id"] == SOURCE]
        cls.sources = [r for r in rows("SOURCE_REGISTRY.csv") if r["source_id"] == SOURCE]

    def testSourceRowPinsCommittedBytes(self):
        self.assertEqual(len(self.sources), 1)
        s = self.sources[0]
        self.assertEqual(s["path"], CONFIG)
        self.assertEqual(int(s["size_bytes"]), len(self.lf))
        self.assertEqual(s["sha256"], hashlib.sha256(self.lf).hexdigest())
        self.assertEqual((s["provenance"], s["status"]), ("ASSUMED", "TO_BE_VERIFIED"))

    def testEveryRowEqualsConfig(self):
        self.assertEqual(len(self.params), 18)
        ids = [r["parameter_id"] for r in self.params]
        self.assertEqual(len(set(ids)), len(ids))
        for r in self.params:
            m = re.search(re.escape(CONFIG) + r"#/([^;]+);", r["notes"])
            self.assertIsNotNone(m, r["parameter_id"])
            self.assertEqual(json.loads(r["value"]), resolve(self.cfg, m.group(1)), r["parameter_id"])
            self.assertEqual((r["provenance"], r["status"]), ("ASSUMED", "TO_BE_VERIFIED"))

    def testPrecommittedSettingsCovered(self):
        names = {r["name"] for r in self.params}
        for n in ["ladder_bps", "requiredRecoveryEvents", "policies.fixed.payload_bps",
                  "policies.adaptive.initialPayload_bps", "policies.adaptive.initialRecoveryCount",
                  "scoringHorizon.end_s", "queueReference.refinementSteps_s",
                  "conservation.absolute_bits", "conservation.relative"]:
            self.assertIn("week12." + n, names)
        healthy = [[0, self.cfg["inherited"]["duration_s"], self.cfg["inherited"]["healthyCapacity_bps"]]]
        for c in self.cfg["cases"]:
            if c["truthSegments"] != healthy:
                self.assertIn(f"week12.cases.{c['caseID']}.truthSegments", names)
            if c["observationFaults"]:
                self.assertIn(f"week12.cases.{c['caseID']}.observationFaults", names)

    def testInheritedValuesMatchWeek11Rows(self):
        week11 = {r["name"][len("week11."):]: json.loads(r["value"])
                  for r in rows("PARAMETER_REGISTRY.csv") if r["name"].startswith("week11.")}
        for key, value in self.cfg["inherited"].items():
            if key == "target_bps":
                continue  # P-003, video target bitrate
            self.assertEqual(week11[key], value, key)


if __name__ == "__main__":
    unittest.main()
