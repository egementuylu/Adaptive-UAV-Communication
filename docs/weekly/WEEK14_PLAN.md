# Week14: integrated digital twin, one command

2026-11-25. ACTIVE; same day CLOSED / PASS for the bounded simulated scope on
owner merge ([result](WEEK14_RESULT.md), [packet](WEEK14_COMPLETION_PACKET.md)). Scope chosen by the owner on 2026-11-25: **option A only**
(one command that runs the integrated chain). Not in scope this week: the
Simulink tracker-axis model (B), the paper-figure script (C) and the Week13
follow-ups (closed-loop outage, no 30 dB cap) (D); for B the owner prefers
plain Simulink and ASSUMED parameter ranges when it is taken up.
AI-authored (Claude); human review NOT RECORDED. Every output SIMULATED;
approved RF measurements 0.

## Question

Can the whole research chain of the project be run, inspected and
reproduced with one command, scenario by scenario, so that the Week08–13
results are seen together instead of piece by piece?

    UAV motion → GPS fixes → telemetry (outage, latency, noise)
    → position prediction (hold / CV / Kalman) → common pan/tilt tracker
    → pointing error on BOTH antennas → 900 MHz telemetry margin and
    5 GHz received power → modulation → capacity → fixed and adaptive video
    through the exact queue → link-quality estimate of both links

## What is new and what is reused

| Part | Source | Status |
| --- | --- | --- |
| Geometry, prediction, tracker, video pointing, capacity, adapter, queue | `week13InteractionRun` (Weeks 08, 09, 12, 13) | Reused unchanged; it now also returns its intermediate state (`R.chain`), additively |
| Telemetry margin | Week04 `freeSpaceLinkBudget` on the tracker's Yagi gain; 30 dBm (ASSUMED from P-008), 2 dBi air (ASSUMED), threshold −96 dBm at 200 kbit/s (DATASHEET SRC-006, P-037) | New inputs, labelled in the config |
| Link-quality estimate | Week10 `transparentLinkQuality`, frozen W10-TRANSPARENT-LQE-V1 | Reused unchanged; inputs mapped from modelled quantities (ASSUMED, config `lqeInputs`); observational only, it does not steer the adapter |
| L0 cross-check | rx power + attenuation = closed-form budget at the same range | New consistency check per sample |
| Scenarios | 5 real (B0/B1 windows of Week13, coordinates outside the repo) + 3 synthetic (orbit, overhead keyhole, 2 km line) | Frozen in `config/week14_twin_design.json` before any output |

## Frozen before any output

- Design `W14-TWIN-V1` (`config/week14_twin_design.json`): telemetry RF
  values, LQE input mappings, nominal Week13 parameters (one seed), the
  three real windows (starts and peak times DERIVED from the Week13 pack),
  three synthetic geometries and eight scenarios with a one-line story each.
- Outputs per scenario: a 0.1 s timeline (22 columns, station-relative
  only), a four-panel PNG, one summary row; `experiment.json` with source
  commit and tree.
- No result is required to favour any predictor or policy.

## Validation

1. MATLAB `test_digital_twin` (synthetic, CI-safe): video chain identical to
   `week13InteractionRun`; L0 consistency < 1e-9 dB; telemetry margin hand
   value (SYN_far, t = 50 s: 36.25 dB minus a small Yagi loss); telemetry
   LQE GOOD before, UNKNOWN during, GOOD after a 10 s outage; timeline
   shape and bit-identical repeat.
2. Python audit of the written pack, independent of the MATLAB code:
   recompute both link budgets, the modulation capacity and the summary
   metrics from the timelines; manifest and commit-tree identity.
3. Full MATLAB suite and Python suite before closure.

## Work items

| | Item |
| --- | --- |
| W14-1 | Design config, plan, `R.chain` exposure |
| W14-2 | `digitalTwinRun`, `twinTrack`, `plotTwinScenario`, tests |
| W14-3 | `scripts/runDigitalTwin.m` (single command), run on real + synthetic scenarios, evidence pack, Python audit |
| W14-4 | Report, Turkish note, completion packet |
