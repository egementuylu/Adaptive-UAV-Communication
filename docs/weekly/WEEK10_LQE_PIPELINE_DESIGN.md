# Week10 transparent LQE pipeline design

Frozen preimplementation record. Later implementation/actual execution is in
[report](WEEK10_LQE_REPORT.md);numerical assumptions below unchanged.

W10-TRANSPARENT-LQE-V1,2026-11-10,Codex AI. Preimplementation freeze;
no new pipeline code,scoring or hardware-quality calibration. D-016/D-017.
Numerical defaults are config/week10_lqe_design.json,all ASSUMED.
Existing reception continuity remains a separate local-clock observable.

## API and input meaning

Planned pure batch transparentLinkQuality(samples,decisionTime_s,spec),one
link per call; telemetry/video have independent states,never pooled capacity.
samples is a scalar struct with exact Nx1 real double fields:
intervalStart_s,metricTime_s,arrivalTime_s,signalProxy_dB,deliveredCount,sentCount.
Times finite/nonnegative; metric and arrival strictly increasing,arrival>=metric.
Each intervalStart<metricTime (interval end),and next start>=previous end.
Decision times finite nonnegative strictly increasing Mx1 double. Exact empty
Nx1/Mx1 shapes allowed; reject unknown/missing fields,duplicates,wrong shapes,
Inf/complex values,sorting/coalescing or out-of-sequence assimilation.

signalProxy_dB is an abstract synthetic relative signal indicator,NOT decoded
RFD RSSI,received dBm,SNR,receiver margin or calibrated hardware power.
Finite values allowed;NaN means missing. Delivered/sent are explicit counts
for that disjoint synthetic interval,not cumulative RAD counters. Both finite
exact nonnegative integers<=2^53-1 with delivered<=sent,or both NaN (missing).
sent0/delivered0 yields missing deliveryFraction (no opportunities),not zero
or perfect quality. A single NaN,noninteger,negative or delivered>sent rejects.
No packet-delivery fraction without its numerator/denominator/interval. Raw
device counter reset/wrap conversion is outside this API; no invented PER.

Whole-stream validation includes future malformed records; causal mutation
invariance applies to VALID streams. No truth/phase/predictor or Week9 RF input.
spec exact fields match numerical subset of frozen JSON listed below; wrapper
strips design/provenance/benchmark metadata explicitly,not silently ignored.
Numerical subset:signalProxyRange_dB,deliveryFractionRange,weights,filterTau_s,
filterResetGap_s,maxMetricAge_s,maxReceiveAge_s,requireBothMetrics,badEnter,
badExit,goodExit,goodEnter,recoveryDwell_s,degradationDwell_s,hysteresisClock.
Ranges finite increasing pairs with finite positive difference;delivery bounds
within[0,1]. Weights finite positive pair summing1 within1e-12 (no automatic
renormalization). Taus/age/reset strictly positive,thresholds satisfy
0<=badEnter<badExit<goodExit<goodEnter<=1,dwell positive for recovery and
exact0 degradation. requireBothMetrics=true and hysteresisClock exact frozen
string. Analytical tests may declare alternative valid numerical specs; never
tune benchmark parameters on evaluated outcomes. Method passed separately to
experiment adapter; component returns all three methods from one causal pass.

## Filter and normalization

For each metric independently,update only when a NEW valid sample ARRIVES.
Filter dt uses successive VALID metric measurement epochs,not arrival gaps or
decision steps. First valid sample initializes filtered value to that sample.
If dt>3s reset to current value;dt=3 continues the filter. Missing metric rows
do not update its value or last-valid epoch. No repeated update at output times.
alpha=-expm1(-dt/tau),beta=exp(-dt/tau),y=beta*yPrevious+alpha*x. If dt/tau
overflows positive,its mathematical limit is beta0/alpha1. Reject nonfinite
derived outputs. Normalization AFTER filtering:clip((x-low)/(high-low),0,1).
Implement saturation by x<=low returning0 and x>=high returning1 BEFORE
subtraction,so extreme finite out-of-range inputs do not overflow needlessly.
All normalization bounds are assumed engineering fixtures,not receiver limits.
Unfiltered method uses last valid raw metric under identical age/missing rules.

At decision d use only observations arrival<=d (equality usable).
receiveAge=d-latestObservationArrival;per-metric age=d-lastValidMetricEpoch.
Metric validity requires finite last valid value and age<=2s; equality valid.
Arrival freshness requires receiveAge<=1.5s; heartbeat alone cannot refresh a
metric's measurement epoch. Coverage=sum original weights of valid metrics.
rawCompositeLowerBound=sum(w*normalizedValid),missing contribution0; no weight
redistribution. With zero coverage lower bound is NaN. Dropping an otherwise
equal metric cannot increase lower bound. Published score is NaN unless BOTH
metrics valid AND arrival fresh. Partial bound/coverage remain diagnostics,
not a GOOD score. availability values UNAVAILABLE(no observation),STALE(last
receipt too old),PARTIAL(fresh receipt but metric coverage incomplete),VALID.
Public quality state UNKNOWN whenever availability!=VALID. Availability
precedence is exactly UNAVAILABLE,then STALE,then PARTIAL,otherwise VALID.

## Hysteresis clock and exact transitions

Instant and filtered baselines map their usable score directly at each decision:
BAD if score<=.35,GOOD if score>=.75,otherwise MARGINAL. These are synthetic
rule labels,not radio ground truth. Hysteresis score uses the SAME filtered
metric values/weights as filtered baseline; only classification memory differs.

Hysteresis commits state/candidates ONLY on observation ARRIVAL events. A later
valid arrival must confirm elapsed recovery dwell; never promote a state just
because more decision samples were requested. This is sampled-event dwell,
not guaranteed continuous-time response. Required tests add/remove decision
timestamps and preserve common-time outputs including candidate/state.

Post-review V1 timing clarification:all dwell,expiry/reset and age predicates
use literal IEEE754 binary-double subtraction/addition and comparisons,no
implicit epsilon or decimal snapping. Example4.1-2.1 is below2 in binary,
so nominal decimal2s dwell can await one more confirming event. Deadlines
formed by adding age limits have the same boundary sensitivity. Frozen V1
results are unaffected,but this is not exact decimal/tick timing. Any integer
tick or ULP-aware equality change needs a separately reviewed/versioned design
and reruns,not a silent tolerance change. Do not interpret such link-to-link
boundary differences as physical propagation or quality effects.

Before processing arrival a,if a exceeds previous usable-until deadline,
reset state UNKNOWN and cancel candidate (no credit over hidden stale gap).
Previous deadline=min(previousArrival+1.5,lastValidSignalEpoch+2,
lastValidDeliveryEpoch+2);if metrics missing deadline unavailable. Exact
deadline equality remains valid. Then assimilate current metrics and evaluate
coverage/freshness at a; if not usable reset UNKNOWN,candidate NONE.
First usable after UNKNOWN seeds BAD when score<=.35,otherwise MARGINAL;
it can start a GOOD recovery candidate but cannot initialize GOOD immediately.

| Committed state | Score condition | Action at valid arrival |
|---|---|---|
| GOOD | score<=.35 | BAD immediately,cancel recovery |
| GOOD | .35<score<.65 | MARGINAL immediately,cancel recovery |
| GOOD | score>=.65 | retain GOOD,cancel candidate |
| MARGINAL | score<=.35 | BAD immediately,cancel candidate |
| MARGINAL | score>=.75 | candidate GOOD,confirm after>=2s at later valid arrival |
| MARGINAL | otherwise | retain MARGINAL,cancel candidate |
| BAD | score>=.45 | candidate MARGINAL,confirm after>=2s at later valid arrival |
| BAD | score<.45 | retain BAD,cancel candidate |

Candidate since time is first qualifying ARRIVAL; any condition break or
unusable interval cancels it. Promotion clears candidate; no same-event second
promotion. Thus BAD->GOOD needs two separately confirmed recovery stages.
At arbitrary decisions apply current availability gate to last committed
state; if unusable report UNKNOWN and hide candidate fields,without changing
filter/state. At next observation stale-gap reset still uses event deadline,
not whether a decision happened to sample the gap. Downgrade latency and
sampled recovery latency are reported,not presented as physical guarantees.

## Outputs and independent analytical checks

Planned per-decision fields decisionTime_s,hasReception,latestObservationIndex
(1-based row ordinal,0 if none),latestArrivalTime_s,receiveAge_s,
signalMetricTime_s,deliveryMetricTime_s,signalAge_s,deliveryAge_s,
signalValid,deliveryValid,rawSignalProxy_dB,rawDeliveryFraction,
filteredSignalProxy_dB,filteredDeliveryFraction,rawSignalNorm,rawDeliveryNorm,
filteredSignalNorm,filteredDeliveryNorm,coverage,availability,
instantCompositeLowerBound,filteredCompositeLowerBound,instantScore,filteredScore,
instantState,filteredState,hysteresisState,candidateState,candidateSince_s,
filterUpdateCount. No observation:flagsfalse,index0,statesUNKNOWN,candidateNONE,
times/values/scores NaN,coverage0,availabilityUNAVAILABLE,updateCount0.
Missing/expired metric value/norm outputs NaN; its stored hidden filter is
not deleted by queries. FilterUpdateCount counts each valid-metric assimilation
(initialization/reset included),not decisions; instant baseline has0 updates.
Candidate NONE has sinceNaN. No LQE->capacity/bitrate/actuation output.

Hand filter checks:signal tau2,dt=2*ln2,20->-10 gives5 and norm.375;
delivery tau1,dt=ln2,1->.7 gives.85 and norm.5. Combined filtered bound.425.
If only signal remains,coverage.6,bound.225,scoreNaN,stateUNKNOWN;never divide
by.6 to claim a usable score. Synthetic candidate test at arrivals
[.5,1.5,2.5,3.5,4.5,5.5,6.5,7.5,8.5,9.5,10.5] with usable scores
[.85,.85,.85,.6,.3,.5,.5,.5,.8,.8,.8] must commit
[MARGINAL,MARGINAL,GOOD,MARGINAL,BAD,BAD,BAD,MARGINAL,MARGINAL,MARGINAL,GOOD].
This is a state-machine unit fixture,not an end-to-end scored signal sequence.
A gap from10.5 to12.5 cancels memory;fresh score.9 starts MARGINAL recovery.

Required tests:hand/irregular dt and arrival-vs-metric dt,missing/zero-denominator,
expired metric with fresh heartbeat,reset boundary,all threshold equalities,
candidate cancellation and stale gaps unsampled by decisions,future mutation,
common-grid invariance,per-link isolation,malformed/fraction/count/spec/derived
overflow rejection. Separate Python reconstructs all fields/state independently.
Frozen numeric audit abs tolerance1e-10 for scores/filter/ages;flags/count/state/
identity exact. No widening to make a test pass. Full suites/export/repeat/hash
evidence required before implementation/scoring PASS. Design alone is not PASS.
