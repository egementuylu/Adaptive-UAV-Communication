"""W14-TWIN-V2 keeps every V1 scenario and input unchanged (CP W14 002 is
additive) and only adds the legacy configuration and five scenarios."""
import json
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
V1 = json.loads((ROOT / "config" / "week14_twin_design.json").read_text(encoding="utf-8"))
V2 = json.loads((ROOT / "config" / "week14_twin_design_v2.json").read_text(encoding="utf-8"))


class V2Design(unittest.TestCase):
    def test_v1_inputs_unchanged(self):
        for key in ("telemetryLink", "lqeInputs", "nominal", "windows", "timeline"):
            self.assertEqual(V2[key], V1[key], key)
        for name, geo in V1["synthetic"].items():
            if name != "class":
                self.assertEqual(V2["synthetic"][name], geo, name)

    def test_v1_scenarios_kept_as_proposed(self):
        v2 = {s["id"]: s for s in V2["scenarios"]}
        for s in V1["scenarios"]:
            got = dict(v2[s["id"]])
            self.assertEqual(got.pop("configuration"), "proposed")
            self.assertEqual(got, s)

    def test_added_scenarios(self):
        added = [s for s in V2["scenarios"] if s["id"] not in {x["id"] for x in V1["scenarios"]}]
        self.assertEqual([s["id"] for s in added], ["LEGACY_B1_landing", "LEGACY_B0_fast", "LEGACY_SYN_far3km",
                                                   "SYN_far3km_hold_out60", "SYN_far3km_kalman_out60"])
        self.assertEqual({s["configuration"] for s in added[:3]}, {"legacy"})
        self.assertEqual(V2["designID"], "W14-TWIN-V2")


if __name__ == "__main__":
    unittest.main()
