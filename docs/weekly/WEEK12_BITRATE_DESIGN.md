# W12-BITRATE-START-V1: isolated synthetic recommendation

Frozen before implementation/test execution, 2026-11-10. This is a defined
toy baseline under D-017, not an empirically selected encoder policy.
No external formula, RF calibration or hardware command is introduced.

`bitrateFirstStep(previous_bps, recoveryCount, payloadBudget_bps, ladder_bps,
requiredRecoveryEvents)` returns a recommendation and next recovery count.
All numeric inputs are real double; previous is a member of the strictly
increasing nonnegative finite column ladder, whose first member is zero.
Count is a nonnegative integer strictly below requiredRecoveryEvents;
requiredRecoveryEvents is an integer >=2 and <= flintmax. Budget is a
nonnegative finite scalar or NaN for unavailable. Infinite budgets rejected.
NaN returns zero with status UNKNOWN; known zero returns zero with status
SUSPEND. Zero is a simulation suspension recommendation, not a valid encoder
bitrate or a network/camera shutdown command. Never invent a minimum feasible
rate. Caller retains budget availability separately from the recommendation.

Target is the largest ladder value <= payload budget. If below previous,
decrease immediately to target, resetting recovery. If equal, hold and reset.
If above, count one new qualifying observation; only after N consecutive
qualifying observations increase ONE ladder level and reset. A worsening
budget that still supports the next level remains qualifying. Decrease,
unknown or equality breaks the run. Each call must represent a DISTINCT
arrived observation, never a repeated decision-grid query. No timestamp,
freshness checking, deduplication, LQE ingestion or queue feedback is provided
by this pure kernel; the later causal adapter MUST enforce these properties.
Inputs are not mutated. No future data accepted. Output never exceeds known
budget; unknown always resets to zero. Numeric validation rejects malformed
state before producing an action.

ASSUMED fixture ladder [0;0.5;1;2;3] Mbps and N=3 are test choices only.
Example from 3Mbps with budgets [1.2,3,3,3,NaN,0,0.4] Mbps yields
[1,1,1,2,0,0,0] Mbps and counts [0,1,2,0,0,0,0]. These expected values are
declared before execution. Fixed GOP/FPS/resolution/codec/transport remain
unchanged conceptually; no encoder integration exists in this slice.

Tests: golden sequence; ladder equality/below-min/zero/unknown; one-level
recovery and interruption; exhaustive admissible state/budget invariant;
invalid type/shape/order/nonmember/count/Inf/overflow bounds. Full existing
MATLAB and Python suites, source SHA, per-test outcomes and logs required.
Kernel PASS does not pass Week12: causal adapter, fixed-vs-adaptive benchmark,
time-grid/continuous-reference sensitivity and actual codec/QoE evidence
remain separate unfinished work in WEEK12_PLAN.md.
