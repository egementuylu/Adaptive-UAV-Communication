"""Week13 registry rows stay identical to the frozen interaction design.
Every PARAMETER_REGISTRY row that points into config/week13_interaction_design.json
must carry exactly the config value; SRC-037 pins the size and SHA-256 of the
committed (LF) config bytes; the new literature/derived sources exist."""
import csv
import hashlib
import json
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
CONFIG = "config/week13_interaction_design.json"


def rows(name):
    with (ROOT / name).open(encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


class Week13RegistryTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.lf = (ROOT / CONFIG).read_bytes().replace(b"\r\n", b"\n")
        cls.cfg = json.loads(cls.lf)
        cls.params = [r for r in rows("PARAMETER_REGISTRY.csv") if CONFIG + "#/" in r["notes"]]
        cls.sources = {r["source_id"]: r for r in rows("SOURCE_REGISTRY.csv")}

    def test_source_pins_committed_bytes(self):
        s = self.sources["SRC-037"]
        self.assertEqual(s["path"], CONFIG)
        self.assertEqual(int(s["size_bytes"]), len(self.lf))
        self.assertEqual(s["sha256"], hashlib.sha256(self.lf).hexdigest())

    def test_every_row_equals_config(self):
        self.assertEqual(len(self.params), 16)
        for r in self.params:
            ptr = re.search(re.escape(CONFIG) + r"#/([^;]+);", r["notes"]).group(1)
            node = self.cfg
            for part in ptr.split("/"):
                node = node[part]
            got = json.loads(r["value"])
            self.assertEqual(got, node, r["parameter_id"])

    def test_classes_and_sources(self):
        allowed = {"MEASURED", "USER_RECORDED", "DATASHEET", "LITERATURE", "FITTED", "DERIVED", "ASSUMED"}
        for r in self.params:
            self.assertIn(r["provenance"], allowed, r["parameter_id"])
            self.assertIn(r["source_id"], self.sources, r["parameter_id"])
        for sid in ("SRC-038", "SRC-039", "SRC-040"):
            self.assertEqual(self.sources[sid]["status"] in ("TO_BE_VERIFIED", "OWNER_SUPPLIED_LOG"), True, sid)


if __name__ == "__main__":
    unittest.main()
