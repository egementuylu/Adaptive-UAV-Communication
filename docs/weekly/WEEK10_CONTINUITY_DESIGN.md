# W10 RECEIVE CONTINUITY V1

Preimplementation freeze2026-11-10, Codex AI. All fixtures ASSUMED.
API telemetryContinuity(receiveTime_s,decisionTime_s,maxAge_s), pure batch,
one link/one local monotonic clock, explicit required threshold, no defaults.
Both times finite real double Nx1/Mx1 nonnegative strictly increasing; exact
empty shapes zeros(0,1) allowed. Reject duplicate/out-of-order/nonfinite/wrong
shape/type inputs; no sorting/coalescing. Whole-stream validation also rejects
malformed future records. Valid future receipt mutation cannot alter past output.
Simultaneous receipt records are outside this initial API domain; actual raw
adapters need a separately declared aggregation/identity policy, not silent dedup.
maxAge_s finite positive real double scalar, ASSUMED application requirement.

Output Mx1 fields decisionTime_s,hasReception,latestReceptionIndex (1-based row
ordinal,0 if none),latestReceiveTime_s,receiveAge_s,isFresh,state (string).
No receipt available:hasReception=false,index0,time/age NaN,isFresh=false,
state UNAVAILABLE. Otherwise select latest receive<=decision; age=d-receive,
state FRESH iff age<=maxAge; otherwise STALE. No timeout clipping or replacement.
FRESH/STALE is reception freshness, never GOOD/BAD LQE or packet-delivery ratio.

Frozen export22 decisions,8 receptions across3 cases:
- boundary:receipts[.25,1.25,3],threshold1;decisions[0,.25,1.24,1.25,2.25,2.2501,3,4,4.01].
  At2.25 age1 FRESH;2.2501 STALE; at3 receive equality age0 FRESH.
- irregular:receipts[0,.7,2.4,6,9],threshold.5;decisions[0,.5,.5001,.7,1.2,1.2001,2.4,6,9,10].
  Equality uses actual binary-double subtraction followed by <= (no hidden
  widened tolerance). Hand tests use exactly representable equality values.
- empty:receipts[],threshold1;decisions[0,1,10].
No generated cadence/sent count/loss truth. CSV caseID,decisionTime_s,maxAge_s,
hasReception,latestReceptionIndex,latestReceiveTime_s,receiveAge_s,isFresh,state.
Python filters all available receipts independently, compares all fields and
schema/count/identity/unavailable states; clock/age1e-12 abs; flags/index exact.
Negative tests corrupt fields/identities/unavailable/schema. Export twice from
clean tracked MATLAB sources to exclusive external dirs; CSV bytes identical.
Actual full suites and source/hash evidence before delivery; this component
does not close Week10 or implement the remaining LQE chain.
