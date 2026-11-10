# W11-PROBE-FIXED-QUEUE-V1 precommitted design

Frozen before code/scoring. Owner continuation authorizes Week11 only.
No physical capacity/LQE mapping,Shannon/MCS mapping or Week12 adaptation.
All probe/capacity/buffer/timing/noise/expansion/utilization numbers are
ASSUMED synthetic design,not measured airMAX or encoder parameters. Target
3e6bit/s is P-003 USER_RECORDED encoder target,not measured wire throughput.
[Config](../../config/week11_capacity_design.json) is frozen;no tuning from results.
No newly verified external source:these are explicitly defined toy baselines.

## Service probe estimator

estimateVideoService(samples,decisionTime_s,maxMetricAge_s,maxReceiveAge_s).
Columns intervalStart_s,metricTime_s,arrivalTime_s,served_bits,saturated.
Single independent video-service stream,one monotonic local clock seconds;
interval start>=0,end>start,intervals nonoverlap ordered,end strictly increasing,
arrival>=end and strictly increasing. Finite real double columns except served
bits NaN allowed for explicitly unavailable metric;bits>=0 otherwise,saturated
logical column. Duplicate events invalid. Empty0x1 columns supported.
Decisions finite nonnegative strictly increasing double column,empty allowed.
Age limits finite positive double scalars,required no defaults.
At each decision use LATEST ARRIVED event,including invalid/unavailable event;
do not fall back to old good event. available iff that event saturated=true,
bits finite,metric age<=limit and receive age<=limit. Equality usable. Published
capacity=served_bits/(end-start);not a PHY rate or maximum discovered from
ordinary unsaturated traffic. If unusable capacity NaN,state UNKNOWN;zero
qualified capacity remains known0. No smoothing,interpolation,future access or
decision-query state mutation. Overflow rejects. All input events validated,
even future ones (future-mutation invariance applies to valid suffixes only).
Real adapter must establish saturation,clock/bytes/boundary/cross-traffic;
this synthetic estimator does not establish these or admit historical counters.
Independent held-out SYNTHETIC truth evaluates fixed estimator;not model fitting.

## Fixed-rate finite buffer

fixedVideoQueue(edges_s,wireArrival_bps,service_bps,buffer_bits,initial_bits).
N intervals,N+1 finite increasing edges>=0,N nonnegative finite real double
column rates,single finite scalar buffer>=0 and initial in[0,buffer]. No NaN
service:unknown service cannot be replaced with outage or zero. No telemetry
argument/subtraction. Rates already at SAME egress accounting boundary,after
configured utilization. Fluid bits,not integer packets or MPEG-TS framing.
Per interval:arrived=A*dt;admitted=min(arrived,buffer-Qstart);drop=arrived-admitted;
serve=min(Qstart+admitted,S*dt);Qend=Qstart+admitted-serve. ALL arrivals admitted
before service,tail-drop at start;this timestep-dependent convention can drop
even when simultaneous continuous service would avoid loss. Never claim exact
continuous-time queue or invariant under splitting intervals. No rounding/clips
except these explicit min operations. Finite arithmetic overflow rejected.
Qstart+arrived=drop+serve+Qend. clearanceTime=Qend/S for S>0;0 if Qend=0;
Inf if Qend>0,S=0. This is hypothetical drain time assuming unchanged service,
NOT actual packet/frame latency. End queue is right-censored residual,not loss.
No physical packet loss,QoE,server decoder or encoder actions inferred.

## Frozen experiment / export

6cases in config,edges0:1:20. Truth6Mbps normally;cases bottleneck and
outage_recovery have truth2Mbps or0 on intervals[7,12),then recover6Mbps.
Cases missing/stale/unsaturated retain healthy6Mbps truth. Probe intervals
[i-1,i],i=1..20,arrival i+.25,bits=truth(i)*[.9,1,1.1] cycling with i=1
factor.9. Missing bits NaN on i7..10;unsaturated flag false on i7..10;
stale omits i7..11. These errors/masks frozen,not tuned. No training set used.
115 observations total. Decision grid0:.25:21 (85*6=510rows),causal estimator
compared with truth at min(floor(t),19). Budget uses estimator and existing
videoCapacityBudget(estimate,1.2,.8,3e6). Unknown remains NaN/UNKNOWN.
Queue uses independent TRUTH*.8 and fixed3e6*1.2 demand (120rows);it is not
an adaptive policy or estimator-driven service. No integration with LQE_V yet.
Summary6rows:availability fraction,RMSE_bps on available decisions (no silent
imputation),total arrived/served/dropped bits,residual bits,peak post-service
queue,mean end-queue bits,overload duration based on demand>truth*.8.
RMSE only scores declared synthetic error/delay,not hardware accuracy.
Exports observations/decisions/queue/summary CSV and experiment.json with
sourceSHA/tree,design/admission identities,row counts. All fields replayed
using separate Python arithmetic;two fresh exports byte-identical. Exclusive
output creation rejects existing paths. Metadata refuses measured claims.

Schemas frozen in companion schema JSON. Numerical audit abs tolerance1e-6
plus rel1e-10;no tolerance for identity,state,availability or input masks.
Test plan:hand interval/equality/zero/missing/stale/invalid/empty/overflow;
future suffix and common-grid estimator invariance,separate stream isolation;
queue conservation and irregular-dt/zero/buffer overflow cases;input/export
identity changes,field corruption and forged measurement metadata rejected.
Full MATLAB/Python suites,source/evidence hashes and repeat exports required.
Owner final weekly closure remains separate;human reviews optional/NOT DONE
when absent,shared AI oracle limitations explicit. No unconditional Week11 PASS.

Post-review clarification: frozen summary peakQueue_bits means max queueEnd_bits after service,not within-interval peak. Read F-01/F-06 in WEEK11_CAPACITY_QUEUE_REPORT.md before any policy interpretation. No schema/numbers changed.
