# Week10 frozen LQE response comparison

Historical preimplementation freeze;later actual execution is recorded in
[report](WEEK10_LQE_REPORT.md). Frozen inputs/metrics below are unchanged.

W10-TRANSPARENT-LQE-V1,2026-11-10,Codex AI. Design only,NOT RUN.
All counts/signal proxies/labels/times ASSUMED; no measured radio calibration.
Consume config/week10_lqe_design.json and WEEK10_LQE_PIPELINE_DESIGN exactly.
No random draws,no tuning,no Week9 predictor/RF ranking or raw RFD decode.

## Five cases and two independent links

Observation metricTime i=1..30s,intervalStart=i-1,interval end=i. Delivered/sent
counts describe each synthetic interval,not cumulative counters. Two links
telemetry/video. Base arrival=i+.1(telemetry),i+.2(video). Decisions j/4,
j=0..124(0..31s),same for all methods. Sample equality available,no warm-up
exclusion. No observations available before first arrival,retain UNKNOWN rows.

| Case | Input recipe using original i |
|---|---|
| healthy | signalProxy20,delivered100,sent100 for all observations |
| degrade_recover | i1..8 healthy;i9..17 signal-10,delivered50/100;i18..30 healthy |
| missing | healthy except i11..16 signalNaN;delivery remains100/100;heartbeats continue |
| gap | healthy but omit observations i11..15 entirely;original i retained |
| jitter | odd i:signal14,delivered90/100;even i:signal18,delivered100/100. Arrival telemetry=i+.1+.1*mod(i,3),video=i+.15+.1*mod(i,3). |

Counts290 observations=5*30*2-5*2;source indices original1-based i (gaps
retained). latestObservationIndex in outputs is1-based FILTERED per-case/link
row ordinal; join export by(caseID,link,metricTime_s),not original sample ID.
No implicit zero-count rows for missing packets. Both links independently
receive these synthetic cases;they are not claims about 900MHz vs5GHz quality.

Methods instant,filtered,hysteresis share identical inputs/validity/normalization/
weights/age gates;instant omits EWMA,filtered omits hysteresis. Thus filtered
and hysteresis scores/bounds MUST match;only their states can differ.
No single-stage tuning to improve method ranking. Counter adapters,actual
RSSI/PER/RTT/throughput/capacity/encoder remain out of this implementation.

## Raw rows and summaries

observations.csv columns caseID,link,originalSampleIndex,intervalStart_s,
metricTime_s,arrivalTime_s,signalProxy_dB,deliveredCount,sentCount (290 rows).
decision.csv uses the literal30-field header in config/week10_lqe_schema.json:
caseID,link,method plus common diagnostics and compositeLowerBound,score,state,
candidateState,candidateSince_s,filterUpdateCount for the selected method. instant exports
raw filtered-value diagnostic fields as NaN (not computed for that baseline),
filtered/hysteresis export same filter diagnostics. Candidate fields meaningful
only for hysteresis;others NONE/NaN. filterUpdateCount0 for instant;shared actual
assimilation count for filtered/hysteresis. Exactly3750 rows=5*2*3*125.
Literal observation9/decision30/summary19-field headers are frozen in that
schema record before implementation;do not introduce new metrics silently.

summary.csv30 groups case/link/method:totalRows,usableRows,unknownRows,
goodRows,marginalRows,badRows,coverageMean,usableScoreMean,usableScoreMin,
qualityTransitionCount,availabilityTransitionCount,filterUpdateCount,
degradeLatency_s,recoveryLatency_s,degradeCensored,recoveryCensored.
Quality transitions count adjacent fixed-grid decisions BOTH nonUNKNOWN and
different;availability transitions count UNKNOWN/nonUNKNOWN toggles,including
first availability via adjacent rows. No artificial pre-row initial transition.
Mean/min score only usable rows,NaN if none;counts preserved. Updates final
observed event count,not number of output rows or wall-clock performance.

Latency only for degrade_recover case:degradation origin is first changed
observation ARRIVAL at i9;time to first decision>=origin with BAD. Recovery
origin first restored observation ARRIVAL at i18;time to first decision>=origin
with GOOD. Censor flag true/latencyNaN if no such state by31s. Other cases have
latenciesNaN,censor flagsfalse (not applicable). No choosing best windows or
excluding acquisition/gaps. Summary timings are decision-grid sampled,not
continuous-time guarantees. Report state-rules conformance/reactivity/stability/
update counts;empirical prediction accuracy is UNKNOWN without real labels.
Input healthy/degraded phase describes the constructed stimulus only. Oracle
agreement validates implemented rules,not calibrated radio-quality accuracy.

## Validation before report

Separate Python reconstructs all290 inputs and3750 decision rows including
missingness,filter values,coverage,scores,candidates/state and30 summaries.
Strict schema/identity/count/state/NaN handling. Independent analytical filter
and state-machine tests;tamper input/clock/count/normalization/coverage/summary,
future leakage,duplicate/missing/extra rows,NaN-as-good and metadata/admission.
Exclusive tracked summary creation only after raw-row validation;never overwrite.
Full clean MATLAB/relevant Python suites;two exclusive exports byte-identical
CSV;source/tree identities,all test rows/logs/blob hashes/manifests/repeat digests.
Add decision times at j/8 with unchanged inputs and compare all common times;
change VIDEO signal/count/parameters and prove TELEMETRY unchanged. Missing
metric must not improve bound or create GOOD via renormalization. A stale gap
between decisions must cancel dwell at next arrival even if never sampled.

No required winner,minimum physical accuracy,capacity/QoS or hardware safety
claim. Measurements0,measured fitting BLOCKED,CP-L1-002 OPEN,Studio pin unchanged/
new compatibility NOT RUN. Human/Claude review NOT DONE where absent. Week10
gate ACTIVE/PENDING;design freeze is not implementation or owner closure.
