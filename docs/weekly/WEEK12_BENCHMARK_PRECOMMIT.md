# W12-3: precommitted fixed-vs-adaptive benchmark (W12-BENCHMARK-PRECOMMIT-V1)

Status: PRECOMMITTED BEFORE SCORING. Draft by Student B, AI-assisted; human
review NOT RECORDED. Inputs ASSUMED, outputs DERIVED, approved measurements 0,
hardware applicability NOT ESTABLISHED. This document freezes cases, metrics
and tolerances for WEEK12_PLAN.md exit criteria 3-5. It does not run the
comparison (W12-4), does not define the causal adapter (W12-2) and makes no
QoE claim (criterion 7).

Frozen machine-readable design: `config/week12_benchmark_design.json`.
Validation: `tests/unit/test_week12_benchmark_design.m`.
Independent expectations: `scripts/week12_benchmark_expectations.py`
(Python, reuses no MATLAB code).

## Shared inputs

All values below are inherited unchanged from
`config/week11_capacity_design.json` (W11-PROBE-FIXED-QUEUE-V1) and the test
`testInheritedValuesMatchWeek11` fails if they drift.

| Quantity | Value | Unit |
| --- | --- | --- |
| target payload (fixed policy) | 3 000 000 | bit/s |
| wire expansion | 1.2 | - |
| utilization | 0.8 | - |
| buffer | 7 200 000 | bit |
| initial queue | 0 | bit |
| probe interval | 1 | s |
| run duration | 20 | s |
| probe delivery delay | 0.25 | s |
| max metric age / max receive age | 2 / 1.5 | s |
| healthy / bottleneck capacity | 6 / 2 | Mbit/s |
| probe factors (cyclic) | 0.9, 1.0, 1.1 | - |

Ladder `[0, 0.5, 1, 2, 3]` Mbit/s and N = 3 recovery events are the ASSUMED
fixture of WEEK12_BITRATE_DESIGN.md, reused, not tuned. Adaptive starts at
3 Mbit/s with recovery count 0, the same as the fixed policy.

Payload budget follows `videoCapacityBudget`:
budget = capacity x utilization / wireExpansion = capacity x 2/3.
So 6 Mbit/s gives 4 Mbit/s budget (top step 3), 2 Mbit/s gives 1.33 (step 1)
and the 2 Mbit/s ladder step is reached at 3 Mbit/s capacity.

## Cases (truth is piecewise constant; boundaries deliberately off the 1 s grid)

| caseID | Truth capacity | Probe fault | Purpose |
| --- | --- | --- | --- |
| healthy | 6 Mbit/s for 0-20 s | none | no action expected |
| bottleneck | 6, then 2 for 7.3-12.6 s, then 6 | none | immediate down, confirmed up |
| outage | 6, then 0 from 7.3 s to end | none | suspension, censored recovery |
| recovery | 2 for 0-8.4 s, then 6 | none | up-step timing from a low start |
| missing | 6 throughout | served bits NaN for probes with metric time in (7.3, 11.6] s | unknown policy |
| stale | 6 throughout | probes with metric time in (7.3, 12.6] s never arrive | freshness (adapter) |
| unsaturated | 6 throughout | saturated = false for metric time in (7.3, 11.6] s | invalid probe |
| oscillatory_threshold | 6, then alternating 2.7 / 3.3 every 1.3 s for 4.1-16.1 s, then 6 | none | budget straddles the 2 Mbit/s step (1.8 / 2.2) |

Probe model (identical for both policies): probe i covers
[i-1, i) s, served bits = probeFactor(i) x integral of truth over the
interval (exact, so off-grid truth changes are handled), metric time i s,
arrival time i + 0.25 s. Truth is used for queue service and scoring only;
it is never a controller input.

## Queue reference (criterion 4)

The Week11 1 s batching artifact (6.4 vs 2.8 Mbit dropped in the bottleneck
case) must be resolved before any ranking. Reference: exact piecewise-linear
fluid solution between every event boundary (truth changes, interval edges
and every adaptive actuation time). Discrete runs at 1, 0.1, 0.01 and
0.001 s with event boundaries always inserted. Pass: finest pair differs by
<= 0.1 % of offered bits in dropped/served/residual per case and integrated
backlog within 1 % of the reference. Otherwise report NOT CONVERGED; no
reranking or tolerance tuning. These are ASSUMED numerical tolerances, not
physical acceptance limits.

Conservation per interval and per run: arrived = dropped + served + queue
change, absolute 1e-6 bit plus relative 1e-10. No tolerance on state or
identity fields.

## Metrics (criterion 5), per case and policy

| Metric | Unit | Definition |
| --- | --- | --- |
| offeredPayload_bits | bit | integral of policy payload rate |
| deliveredPayload_bits | bit | served wire bits / wireExpansion |
| dropped_bits | bit | wire bits rejected by the full buffer |
| residualQueue_bits | bit | queue at 20 s |
| integratedBacklog_bit_s | bit s | integral of queue over time |
| peakQueue_bits | bit | maximum queue |
| overloadDuration_s | s | time with wire arrival > service |
| bitrateSwitchCount, decreaseCount, increaseCount | - | recommendation changes |
| timeAtLadderLevel_s | s | time at each ladder value |
| suspendedDuration_s | s | time with known budget and rate 0 |
| unknownDuration_s | s | time with budget unavailable |
| recoveryDelay_s | s | from truth restoration to regaining the pre-event rate |
| censored | flag | event not resolved before 20 s |

Reported separately; no composite score. Adaptive is not required to win.

## Precommitted kernel-level expectations (independent challenge)

Computed by `scripts/week12_benchmark_expectations.py` before any W12-4 run,
replaying the W12-1 rule with ONE call per ARRIVED probe and NO adapter
freshness logic. `testKernelLevelGoldenEvents` re-runs the same replay with
the real `bitrateFirstStep` and must agree. The W12-2 adapter may differ where
it enforces freshness; any difference must be explained, not tuned away.

| caseID | Changes (probe arrival time: rate in Mbit/s) | Rate in force at 20 s |
| --- | --- | --- |
| healthy | none | 3 |
| bottleneck | 8.25: 3 to 2 (down); 9.25: 2 to 1 (down); 15.25: 1 to 2; 18.25: 2 to 3 | 3 |
| outage | 8.25: 3 to 1; 9.25: 1 to 0 (SUSPEND, censored) | 0 |
| recovery | 1.25: 3 to 1; 11.25: 1 to 2; 14.25: 2 to 3 | 3 |
| missing | 8.25: 3 to 0 (UNKNOWN until 11.25); 14.25: 0 to 0.5; 17.25: 0.5 to 1; [20.25: 1 to 2, after horizon] | 1 |
| stale | none at kernel level (no probe arrives, no call) | 3 |
| unsaturated | same as missing | 1 |
| oscillatory_threshold | 5.25: 3 to 2; 7.25: 2 to 1; 19.25: 1 to 2 | 2 |

Scoring horizon: all metrics are evaluated on [0, 20] s. Probe 20 (metric
time 20 s) arrives at 20.25 s, after the horizon. It stays in the kernel
record (bracketed above) but cannot change any scored metric.

### Findings to resolve in W12-2 before scoring

1. Unknown suspends video for a long time. By design (WEEK12_BITRATE_DESIGN.md)
   an unknown budget resets the recommendation to 0. Four invalid probes
   (missing or unsaturated) suspend from 8.25 s, and climbing back one step per
   three qualifying probes leaves 1 Mbit/s at the 20 s horizon while the true capacity
   was healthy throughout. Fixed 3 Mbit/s loses nothing in these cases. This is
   the frozen kernel contract, not a defect, but the adapter contract must
   state it explicitly and W12-4 must report it, not hide it.
2. Stale is invisible to the kernel alone. Probes that never arrive produce no
   call, so the kernel holds 3 Mbit/s. The adapter must turn expired freshness
   (metric age > 2 s or receive age > 1.5 s) into an UNKNOWN event without
   re-counting a repeated observation. W12-4 must not score `stale` until this
   is defined.
3. Actuation time. This benchmark assumes a new recommendation takes effect at
   the probe arrival time. If W12-2 chooses another actuation time, the queue
   event boundaries above follow it.

## Kernel-level preview pack (display only)

`experiments/week12KernelPreview.m` replays the eight cases above with the
real `videoCapacityBudget` and `bitrateFirstStep` and returns three tables
(columns in `config/week12_kernel_preview_schema.json`):

| File | One row per | Content |
| --- | --- | --- |
| truth.csv | truth segment | true capacity, bit/s, over [start_s, end_s) |
| probes.csv | probe (arrived or not) | served bits, saturated and arrived flags, fault |
| decisions.csv | kernel call (arrived probe) | capacity, payload budget, budget status, rate before and after, recovery count, status, afterHorizon |

`scripts/exportWeek12KernelPreview.m` writes the pack from a clean committed
tree. `scripts/week12_kernel_preview_audit.py` recomputes every row in Python
and, only on PASS, writes `manifest.json` (SHA-256 per file, LF line endings).
Run without `--manifest` on an archived pack, it also requires the stored
manifest to match every file and `sourceSHA` to be a commit in this repository
whose tree is `sourceTree`; a shallow clone without that commit fails closed.

Scope: `KERNEL_LEVEL_PREVIEW_NO_ADAPTER_NOT_W12_4`. It shows the precommitted
kernel events for the Adaptive UAV Studio. It has no adapter freshness logic,
no queue, and no fixed versus adaptive score; W12-4 replaces it after W12-2.

## Registry

`SRC-036` pins the committed config blob (`cc0e468`, 4163 bytes, SHA-256
`6ee071fd…0f4ec8`, LF bytes). `P-121`…`P-138` record every value this freeze
adds: ladder and recovery count (W12-1 fixture reused), both policies, the
scoring horizon, the truth segments of the bottleneck, outage, recovery and
oscillatory cases, the fault windows of the missing, stale and unsaturated
cases, the queue refinement steps and convergence limits, and the
conservation tolerances. All are `ASSUMED / TO_BE_VERIFIED`. Inherited Week 11
values keep their rows `P-103`…`P-116`; the target keeps `P-003`.
`scripts/test_week12_registry.py` checks that each row equals the config value
it points to, that `SRC-036` matches the config bytes, that every precommitted
setting has a row, and that inherited values still equal the Week 11 rows.

## Status

W12-3 deliverables are in place: frozen design, independent Python
expectations, kernel-level golden events, preview pack (audit PASS) and
registry rows. Still open, outside W12-3:

- Human review of this freeze (independent review rule, PROJECT_RULES 14).
- The three findings above, for W12-2.
- W12-4 scoring, which depends on W12-2.
