# Week11 implementation record

Startup scope: W11-EXPLICIT-VIDEO-BUDGET-V1 only; see
[contract](WEEK11_BUDGET_DESIGN.md) and [plan](WEEK11_PLAN.md).
Implement videoCapacityBudget and hand/equality/missing/invalid/overflow/scale
tests. Full suites run on clean source,not inferred from prior Week10 outcomes.
No capacity estimator,network queue experiment,exports,real media decoder,
adaptive bitrate or Studio adapter implemented at startup.
Future test plan: freeze capacity clocks and queue conservation before code;
negative timestamp/future mutation/common-grid and dual-link independence;
separate replay over every exported row plus summary,two repeated runs.

## Capacity/queue execution stage

The initial budget-only description above is historical. W11-PROBE-FIXED-QUEUE-V1 frozen at c3efa33;causal saturated-service estimator and fixed fluid queue implemented with analytical tests and separate Python all-field replay. Actual execution report/evidence is recorded after clean-source validation. Not a physical estimator or Week12 policy.
