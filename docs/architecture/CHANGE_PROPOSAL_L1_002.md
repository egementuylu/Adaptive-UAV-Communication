
# CP-L1-002 — Overhead passage/keyhole policy (open design decision)

**Status: CLOSED BY OWNER DECISION, 2026-11-26**: fixed pan-hold from 80° (= the tilt limit), implemented from design W14-TWIN-V4 ([decision](../reviews/OWNER_DECISION_20261126_TWIN_004.md)). Designs up to V3 keep the interim 85°. (Earlier status: PROPOSED / NOT IMPLEMENTED / NOT ACCEPTED — 2026-11-06.)
Review driver: independent Claude re-review of PR #26, findings R-02/R-03.
Scope: mechanical pointing under overhead crossing only.

> **Interim use (noted 2026-11-25).** The Week13 and Week14 designs use a
> fixed pan-hold at |elevation| ≥ 85° (`keyholeElevation_deg`, ASSUMED) with a
> tilt limit of ±80° (`config/week13_interaction_design.json`). That interim
> choice is an experiment parameter, **not** an acceptance of this proposal.
> (Superseded on 2026-11-26: the owner closed the proposal with the 80° hold,
> see the status line; V4 uses it.)

## Failure mechanism
A fixed keyhole pan-hold threshold (e.g. 85deg) avoids chasing noisy
azimuth at zenith but can delay a required 180-degree pan reversal as
the UAV moves to the opposite side. Even a mathematically correct
3D antenna gain model cannot compensate for a mistaken pointing policy.

The present model **is not fit to predict antenna tracking quality across
overhead passage**. Its outputs there are exploratory values only.

## Candidate policies for controlled evaluation
A. Define a physical/geometric keyhole by horizontal range and a
   documented position uncertainty radius; do not rely solely on a
   user-selected elevation threshold. Requires horizontalRange_m and
   uncertainty model; the current L1 simulator only takes range+angles.
B. If mechanical tilt can exceed 90deg, examine a verified flip-over
   trajectory with cable/hard-stop constraints, and no yaw discontinuity.
C. Otherwise, schedule an early, rate-limited pan reversal with
   explicit predicted path and actuator limits. Avoid an instantaneous
   180deg command at the zenith and include cable wrap behavior.

These are **competing proposals**, not approved flight-controller
commands or guarantees of correct field behavior. Hardware feasibility,
safety limits and comparison experiments are prerequisites.

## Evaluation design (future)
- Scenarios: direct overhead, lateral miss distance 5m/20m, multiple
  heights/speeds, GNSS/noise, cable-wrap limits and initial mount states.
- Metrics: pointing attenuation P50/P95, fraction above 3dB,
  maximum angular velocity, saturation time, acquisition latency,
  pan sign changes and invalid/unsafe commands. Source parameters
  have MEASURED / DATASHEET / ASSUMED provenance tags.
- Compare static, pan-hold, horizontal-range keyhole, early-turn and
  mechanically permitted flip-over under identical trajectories.
- Acceptance requires independent physical/mount limit review, real
  MATLAB execution, deterministic reproducibility and human signoff.

## Temporary guardrail (implemented in synthetic demo)
A trajectory entering keyhole is **excluded as a whole** from comparative
performance summaries. Plots may still display unvalidated behavior
for inspection with this warning. The model's keyhole status flag does
not certify safe actuator state. For normal non-keyhole trajectories,
IDEAL vs SLEW synthetic comparisons are allowed with prominent
assumptions and uncalibrated status.

## Configuration change for immediate numerical robustness
The pathological threshold 90deg is rejected; require
0 < keyholeElevation_deg < 90, but this alone does NOT fix the
cross-over problem. No hardware values are inferred.

## Decision required from Student A / Student B
Select a defensible mechanical mount envelope and aim-policy hypothesis
only after actuator/gear/cable constraints and TEKNOFEST system architecture
are checked. Until then R-02 is OPEN and the Week 4 model remains a
synthetic prototype not suited to real actuation or publication claims.
