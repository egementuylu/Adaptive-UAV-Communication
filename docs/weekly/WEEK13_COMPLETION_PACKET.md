# Week13 interaction study completion packet

2026-11-25, Claude (AI) under the owner's instruction. Proposed status:
**CLOSED / PASS for the bounded simulated scope of
[CP W13 001](../architecture/CHANGE_PROPOSAL_W13_001.md)**, recorded in the
[owner decision](../reviews/OWNER_DECISION_20261125_WEEK13_CLOSURE.md) and
effective when the owner merges the closure PR. Every output SIMULATED;
approved RF measurements 0. Human review by Student A/B NOT RECORDED
(optional under the 2026-11-09 amendment).

| Work item (WEEK13_PLAN) | Evidence |
| --- | --- |
| W13-1 Trajectories and window rule | `scripts/week13_extract_trajectory.py` (pymavlink, WGS84 → ENU, station at the first 3D fix of the longest armed interval); tables kept outside the repository, their SHA-256 in `tracks.csv` and SRC-040. Window rule frozen before scoring; start-sample deviation recorded in the [result](WEEK13_RESULT.md). |
| W13-2 Received power → capacity | `src/rf/modulationCapacity.m` (option A, datasheet thresholds − 3 dB ± tolerance, 802.11ac PHY rates, MAC efficiency); hand-value tests in MATLAB and an independent Python copy; registry P-139..P-154, SRC-037..SRC-039. |
| W13-3 Frozen design and single-run chain | `config/week13_interaction_design.json` (W13-INTERACTION-V1); `experiments/week13InteractionRun.m` chaining the Week09 predictors, Week08 tracker, video/telemetry pointing, capacity, Week12 adapter and exact fluid queue; `test_week13_interaction` (synthetic orbit). |
| W13-4 Monte Carlo, export, independent replay | 120 cells × 200 runs (deviation from ≥ 1000 recorded before scoring), 6751 s at `f673ef8`; [pack](../../evidence/week13-interaction-20261124) with manifest and commit-tree identity; Python audit PASS (all 24 000 draws regenerated, all cell statistics recomputed); archived-pack and tamper tests. |
| W13-5 Report, note, packet | [WEEK13_RESULT](WEEK13_RESULT.md) (pipeline, hand values, definitions frozen before scoring; results appended from the pack by `scripts/week13_result_tables.py`); Turkish note `Week13_Anlatim_Notu.docx` (outside the repository); this packet. |

Tests: Python 254 OK (all weeks, CI suite). MATLAB R2024b Update 9:
`test_week13_interaction` and `test_modulation_capacity` PASS in a clean clone
of `f673ef8`; the full MATLAB suite at the final commit of this PR is
recorded in [evidence/week13-closure-20261125](../../evidence/week13-closure-20261125)
when run (see the PR).

## Findings carried forward

- **Video payload was not at risk** in the four logged windows: no outage
  and no dropped bit in 24 000 runs, because of the short ranges and the
  ASSUMED 30 dB attenuation cap. The Week12 adaptive policy was therefore
  not exercised (identical to fixed). Whether adaptation helps needs a
  deeper null or longer range; any change to the cap is a model change.
- **Prediction matters for pointing**: Kalman never worse than hold or CV in
  any cell; hold reaches the cap at D = 5 s in the fast B0 window.
- **The close pass is tracker-limited** (20°/s pan), independent of the
  telemetry outage.
- **LiteBeam beamwidth is the dominant uncertain input** (median rank
  correlation −0.63 with mean loss); its datasheet/measured value would
  matter most.
- **Telemetry outage is imposed, not caused**: the Yagi's own loss reaches
  the cap in the worst runs, so a closed-loop outage model is a Week14
  candidate (change proposal).
- Carry forward unchanged: approved measurements 0, fittingAuthorized false,
  hardware applicability NOT ESTABLISHED, K2 (868 vs 900 MHz) open,
  CP-L1-002 OPEN (#33), #109 OPEN.

Next: Week14 (integrated digital twin, single command, paper figures).
