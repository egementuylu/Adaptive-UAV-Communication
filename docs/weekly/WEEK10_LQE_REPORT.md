# Week10 transparent LQE implementation and frozen response comparison

Post-review note2026-11-10:see [Claude disposition](../reviews/WEEK10_CLAUDE_DISPOSITION.md)
for added coverage tests,literal binary timing limitation,interval-fraction vs
pooled-count distinction and parameter provenance. Original five-case scores
and source7347c09 below unchanged;new192/203 verification is separate evidence.
This benchmark does not exercise all hysteresis-band cells;new analytical tests
cover seedBAD and band retention,not a newly scored scenario. V1 fractions are
not denominator-aware delivery probability. Real counter adapter blocked by
[CP-LQE-001](../architecture/CHANGE_PROPOSAL_LQE_001.md). LQE scores must not
feed capacity/bitrate without separate validated modeling.

Current2026-11-10 disposition:CLOSED/PASS for bounded synthetic scope by
[separate owner decision](../reviews/OWNER_DECISION_20261110_WEEK10_CLOSURE.md).
Original pre-approval report below retains its historical ACTIVE/PENDING and
owner-pending execution checkpoint;no physical/empirical validation added.

2026-11-10,Codex AI. PASS for W10-TRANSPARENT-LQE-V1 synthetic rules/experiment,
not calibrated radio quality or empirical prediction accuracy. Week10
ACTIVE/PENDING,ready for owner disposition;no weekly closure inferred.
Design497e1a6 mergedPR98 as8fb863f before implementation7347c09. Configuration
and schema unchanged;no evaluation-based tuning or tolerance changes.

## Implementation and actual validation

transparentLinkQuality validates disjoint interval counts and clocks,updates
two EWMA metrics only at arrivals using valid measurement-time intervals,
normalizes after filtering and preserves original weights under missingness.
Score is unavailable unless both metrics valid and receipt fresh. Heartbeats
cannot refresh missing measurement epochs. No zero-denominator packet ratio,
missing-to-GOOD substitution,raw RSSI decode,capacity or actuation.
advanceLqeHysteresis is the pure event-classification helper;the public pipeline
validates its specification and resets stale-gap memory before invoking it.
Arrival-confirmed recovery and query-only output gates prevent decision-grid
dependent dwell or hidden stale-gap recovery credit. Partial lower bound is
diagnostic,not a usable quality score. API carries all three methods together.

Actual clean source7347c091bf4a69de1a8dd5ba453cd9ef5f716a0a:
MATLAB R2026a Update5 PCWIN64 188 PASS,0failed/incomplete,exit0;
Python3.11.1 203 PASS,exit0. Six new MATLAB unit groups cover filter/clock hand
oracles,all state-threshold equalities/candidate cancellation,missing/zero
denominator/expired heartbeat,unsampled stale gaps/no decision-driven promotion,
reset boundary/future mutation/empty streams,invalid inputs/specs and extreme
finite saturation. Integration group executes0.125-vs0.25s common-grid exact
equality,VIDEO mutation/TELEMETRY isolation,shared filtered/hysteresis score
equality and UNKNOWN/NaN gating. Seven new MATLAB groups total.

Separate Python directly expands exponential history weights after reset segments
(MATLAB uses recurrence),independently reconstructs events/states and audits
all290 observations,3750 decisions and30 summaries. Same AI author/shared
design,not independent human or physical-model validation. All fields/state/
candidate/missingness/filter counts checked with frozen numeric1e-10 absolute
tolerance and exact flags/identity/count/state. Six new Python groups challenge
all numeric/state columns,input counts/clocks/indices,missing/duplicate/extra
rows,every summary numeric field,unavailable-as-GOOD,schema/admission and
exclusive summary creation. Summary only generated AFTER raw-row audit.
Two clean-source exclusive exports' three CSVs byte-identical.

## Fixed-design response results

Telemetry example from the complete unrounded30-group summary below. Latencies
are from the first changed/restored observation ARRIVAL to first qualifying
fixed-grid decision;not physical or continuous-time guarantees. No warm-up
exclusion. Both links and all methods use identical per-link input streams.

| Method | Degrade case BAD latency s | Degrade case recovery GOOD latency s | Jitter known-state transitions |
|---|---:|---:|---:|
| instant | 0.15 | 0.15 | 29 |
| filtered | 0.15 | 3.15 | 27 |
| hysteresis | 0.15 | 6.15 | 0 |

For this deliberately severe degradation,all three detect BAD on the first
eligible decision. Filtering/hysteresis delay recovery;the zero transition
count in jitter is obtained by remaining MARGINAL (hysteresis has0 GOOD rows),
not by proving better radio-quality accuracy. Its two-stage recovery and
candidate cancellations intentionally trade responsiveness for stability.
This is a response-policy demonstration,not a universal best-method claim.

Telemetry has5 initial UNKNOWN decisions in healthy/degrade/jitter. Missing
case25 UNKNOWN rows and gap case23 include that initial period;no missing
quality is silently GOOD. Healthy instant/filtered have120 GOOD rows,
hysteresis112 because it requires confirmed initial recovery. No threshold
was selected from these outcomes. VIDEO has its separately shifted arrival
timeline;do not infer radio-band properties from the constructed streams.

Per-method filterUpdateCount is conceptual assimilation work:0 for instant,
60 for healthy/degrade/jitter,54 for missing,50 for gap. Actual component
shares filtering across its three returned methods;these counts are not
separate runtime benchmarks or a computational-efficiency winner. Empirical
accuracy/receiver meaning remains UNKNOWN without real labeled measurements.
Oracle agreement establishes conformance to these declared synthetic rules.

## Evidence and reproduction

[Execution/source hashes/repeat digests](../../evidence/week10-lqe-20261110/execution.json),
[manifest](../../evidence/week10-lqe-20261110/manifest.json),
[unrounded summaries](../../evidence/week10-lqe-20261110/summary.csv),
[pipeline design](WEEK10_LQE_PIPELINE_DESIGN.md),
[experiment design](WEEK10_LQE_EXPERIMENT_DESIGN.md).
MATLAB: addpath('scripts'); run_week06_validation('../week10-lqe-validation');
export_week10_lqe('../week10-lqe-a'); export_week10_lqe('../week10-lqe-b');
Python: python -B scripts/week10_lqe_audit.py EXPORT_FOLDER --write-summary
once per fresh export (omit flag to verify existing summary). Full Python:
python -B -m unittest discover -s scripts -p 'test_*.py' -v.
Full per-test CSV/logs/source Git-blob hashes retained;log normalization/redaction
recorded;raw repeat digests separate. Existing runner's Week6 footer historical,
not Week10 status. Later changes only docs/evidence,no executable source changes.

## Boundaries and pending closure

Measurements0,fitting BLOCKED,physical applicability NOT_ESTABLISHED,
CP-L1-002 OPEN. No admission/decoding of RFD868x raw metrics or inferred PER,
receiver sensitivity,throughput,RTT,capacity,QoS,video control or flight action.
The signal proxy and interval counts are ASSUMED,not measured hardware labels.
Week9 correlated-noise ranking/tiny RF differences not used as predictors or
LQE labels. Studio pin unchanged/new compatibility NOT RUN. Human/Claude
review NOT DONE where absent;corrected-head Week9 Claude follow-up NOT RUN.
Existing Week9 closure unaffected. Week10 owner closure PENDING;no Week11/12.
