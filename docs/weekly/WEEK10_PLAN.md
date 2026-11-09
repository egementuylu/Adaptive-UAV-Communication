# Week10 telemetry continuity and transparent multi metric LQE

Status: CLOSED / PASS for bounded synthetic scope,2026-11-10,per
[owner decision](../reviews/OWNER_DECISION_20261110_WEEK10_CLOSURE.md).
Reception component implemented in merged
PR97/main5a721e4. Pipeline/benchmark design now frozen in
[pipeline](WEEK10_LQE_PIPELINE_DESIGN.md) and
[experiment](WEEK10_LQE_EXPERIMENT_DESIGN.md);implementation and frozen
comparison now executed;PR99 mergedf21b445,explicit bounded closure approved;see
[completion packet](WEEK10_COMPLETION_PACKET.md). No physical quality calibration.
Entry Week9 bounded synthetic CLOSED/PASS;
Claude retrospective report received and corrections mergedPR96/main1e9d6a5.
Actual prior MATLAB177/Python194 and unchanged CSV replay are entry evidence,
not Week10 execution. Corrected-head Claude follow-up NOT RUN. Human review
optional; absent student/reviewer work NOT DONE, suggested roles not signatures.

Scope follows D-016: raw/decoded validation -> time filtering -> normalization
-> transparent per-link composite -> hysteresis/state; telemetry continuity
is a separate observable foundation. LQE_T and LQE_V remain distinct; no shared
capacity pool, receiver/QoS claims, video control, ML,flight actuation or
CP-L1-002 policy closure. Week11/12 capacity/video modules not implemented here.

| ID | Suggested responsibility | Deliverable/order |
|---|---|---|
| W10-1 | A/Codex | Metric availability/units/provenance and one-clock contract; no invented inputs |
| W10-2 | A | Pure reception-age/freshness baseline; analytical/negative tests |
| W10-3 | B | Separate replay and timing/schema/admission challenges |
| W10-4 | A/B | Predeclare causal filtering, normalization direction/bounds, missingness policy, per-link weights and hysteresis before scoring |
| W10-5 | A/B | Frozen synthetic healthy/degrade/recover/gap/jitter cases, common inputs; reactivity/stability/cost and labels supported only by declared synthetic truth |
| W10-6 | Owner | Full suites/replay/repeats/source evidence, report with physical limits, distinct owner closure |

Exit criteria:
1. Define metric units/source/time/availability/validity/provenance; separate
   raw values, decoded values, counter deltas/rates and receive-age.
2. Causal continuity and irregular-dt filtering pass hand cases, future mutation,
   duplicate/nonfinite/reset/gap handling as applicable; no unavailable-to-good
   substitution or timestamp aliasing.
3. Normalization/composite/missing-data/weights/hysteresis predeclared; per-link
   isolation, threshold equalities, dwell/recovery and invalid cases tested.
4. Freeze cases/errors/times/labels/parameters/metrics before scoring. Score
   only declared synthetic behavior; do not call assumed labels radio truth.
5. Clean-source full MATLAB/relevant Python PASS, independent all-row/summary
   replay, negative tests, repeats, source identities and complete hashes.
6. Report accuracy limits/reactivity/stability/efficiency and carried blockers;
   actual review scope plus distinct owner weekly closure. No automatic PASS.

Dependencies: measured fitting BLOCKED,admitted measurements0; historical
RFD868x RSSI RELATIVE_RAW_ONLY per week05_measurement_policy, no raw-to-dBm or
cross-flight/hardware-generalization. rxerrors/fixed cumulative, no PER without
denominator/interval/reset contract. No Week9 predictor selection from its
correlated-noise ranking; tiny RF differences not LQE labels/features by default.
Studio pin remainsc88e9bd; integration/real compatibility separately scoped.
