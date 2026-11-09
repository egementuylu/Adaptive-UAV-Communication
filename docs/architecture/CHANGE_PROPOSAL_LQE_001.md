# CP LQE 001 interval delivery aggregation before real adapters

2026-11-10. PROPOSED / NOT ACCEPTED / NOT IMPLEMENTED. Driven by Week10
Claude F03. Existing synthetic closure,parameters,scores unchanged. No real
radio adapter or data admission authorized here.

V1 filters interval fractions by measurement-time EWMA. It is NOT pooled
packet-delivery probability;it does not weight an interval by sentCount.
Example0/1 then1000/1000 one second later,tau1:V1 gives0.632121,
pooled counts0.999001. These answer different questions. Frozen V1 uses
sentCount100 throughout;that benchmark cannot choose aggregation semantics.

Candidate A:EWMA numerator and denominator separately using common epochs/tau,
then divide when denominator>declared minimum. Define initialization,decay,
zero opportunities,resets,missingness,unequal durations and effective sample
minimum before code. Real cumulative-device deltas separately require validated
reset/wrap/denominator semantics. Arrival time cannot replace metric epochs.
Candidate B:retain fraction smoothing but require minimum opportunities per
interval;below it mark delivery unavailable. This trades coverage for reliability;
threshold needs justification,not tuning on evaluated outcomes.
Optional C:fixed-duration disjoint count windows then ratio;declare alignment,
boundaries,latency,censoring,missing/reset behavior and denominator evidence.

No candidate selected/approved. Before any real count adapter:predeclare
chosen semantics,source/device identities,denominator/admission,units/clocks/
reset contract,new schema/design version,and unequal-count/duration/gap/zero
opportunity fixtures with independent all-row/summary replay. Preserve raw
fields/deltas/rates. Owner disposition required before dependent real-data
implementation. Never map LQE score to capacity/bitrate;Week11 needs a separate
design under D-017,with no shared telemetry/video pool. Fitting BLOCKED,
measurements0,CP-L1-002 OPEN,Studio integration separate. No Week11 started.
