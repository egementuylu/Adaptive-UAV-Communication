# Week14 integrated twin completion packet

2026-11-25, Claude (AI) under the owner's instruction. Proposed status:
**CLOSED / PASS for the bounded simulated scope of option A** (the integrated
twin in one command), recorded in the
[owner decision](../reviews/OWNER_DECISION_20261125_WEEK14_CLOSURE.md) and
effective when the owner merges the closure PR. Every output SIMULATED;
approved RF measurements 0; the roadmap's "calibrated" final system is NOT
established. Human review by Student A/B NOT RECORDED.

| Work item (WEEK14_PLAN) | Evidence |
| --- | --- |
| W14-1 Frozen design | `config/week14_twin_design.json` (W14-TWIN-V1): telemetry RF values, LQE input mappings, nominal parameters, three real windows (DERIVED from the Week13 pack), three synthetic geometries, eight scenarios with stories; registry P-155..P-159, SRC-041. `week13InteractionRun` returns its intermediate state additively (Week13 tests unchanged and passing). |
| W14-2 Twin run | `experiments/digitalTwinRun.m`, `twinTrack.m`, `plotTwinScenario.m`; `test_digital_twin` (5 tests): identical video chain to Week13, L0 budget < 1e-9 dB, telemetry-margin hand value, LQE GOOD → UNKNOWN → GOOD around an outage, timeline shape and bit-identical repeat. |
| W14-3 Single command and pack | `scripts/runDigitalTwin.m` (clean-source guard, new folder outside the repo, ~45 s for 8 scenarios); [pack](../../evidence/week14-twin-20261125) at `b02d035`; `scripts/week14_twin_audit.py` PASS (both link budgets, modulation, capacity, summaries, identity, manifest) with archived-pack and tamper tests. |
| W14-4 Report, note, packet | [WEEK14_RESULT](WEEK14_RESULT.md); Turkish note `Week14_Anlatim_Notu.docx` (outside the repository); this packet. |

Tests: MATLAB R2024b Update 9, full suite in a clean clone of `e7a7ee8`:
**263 PASS / 0 failed / 0 incomplete** (`test_digital_twin` included);
Python 265 OK. [Logs](../../evidence/week14-closure-20261125/).

## Findings carried forward

- An outage's cost outlasts it: the tracker needs several seconds at 20°/s to
  re-acquire after a held position (B0: 8.7 s at the cap for a 5 s outage).
- The frozen W10 LQE detects telemetry availability, not dish pointing: the
  5 GHz signal proxy saturates its 30 dB normalisation ceiling at these
  ranges. Changing the range or the proxy is a change proposal.
- Range sets the margin, pointing spends it (2 km pass: 1.8 dB loss but 3.1 s
  below top; close passes: 30 dB loss, top modulation kept).
- Adaptive video still not exercised (no shortfall under the 30 dB cap).
- Not done this week by owner choice: Simulink tracker axis (owner prefers
  plain Simulink, ASSUMED ranges), paper-figure script, closed-loop outage.
- Carry forward unchanged: approved measurements 0, fittingAuthorized false,
  hardware applicability NOT ESTABLISHED, K2 open, CP-L1-002 OPEN (#33), #109
  OPEN.

Next: the Studio phase (present the whole project, using the twin timelines
as scenario inputs) and the corrections from the 2026-11-16 review.
