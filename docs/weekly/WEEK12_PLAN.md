# Week12: bitrate-first adaptive video and QoE

**Current status (2026-11-24):** all W12-1..W12-7 work done; bounded
synthetic closure recorded in the [completion packet](WEEK12_COMPLETION_PACKET.md),
effective on owner merge. The ACTIVE/PENDING text below is historical.


2026-11-10 ACTIVE / PENDING. Owner's current request authorizes entry audit,
triage, startup branch, necessary first implementation/tests and PR. It does
not close Week12 or admit measurements. Roadmap Week12 and D-017 control scope.
Entry: [audit](WEEK11_TO_WEEK12_AUDIT.md). Tracking: [#108](https://github.com/egementuylu/Adaptive-UAV-Communication/issues/108).

Goal: matched fixed3Mbps versus bitrate-only adaptive SYNTHETIC comparison,
with honest separation of service-level proxies and actual perceptual QoE.
GOP15, target30fps,1280x720,H264,MPEG-TS/UDP baseline retained as configured
requirements; no measured encoder/network efficacy inferred. No optional
flight-state predictors in first comparison, no new RF/LQE calibration,
actuator policy, shared900MHz capacity pool or Week13 Monte Carlo expansion.

| Work | Suggested lead | Deliverable / dependency |
|---|---|---|
| W12-1 | A | Pure immediate-down/confirmed-one-step-up recommendation; frozen contract and unit tests. Implemented startup slice. |
| W12-2 | A | Causal adapter: distinct arrived probe events, stale/missing/unsaturated invalidation, explicit budget boundary, no future truth; depends on W12-1 and Week11 estimator. |
| W12-3 | B | Precommit paired benchmark cases, transport/queue reference, units, metrics and tolerances BEFORE scoring; independently challenge down/up/unknown events. |
| W12-4 | B | Run/export fixed/adaptive identical inputs, independent all-row/summary replay and repeat exports; depends W12-2/3. |
| W12-5 | A | Integrate independent replay/negative/property tests; inspect time-grid sensitivity and model limitations; depends W12-3/4. |
| W12-6 | B | Codec/source availability inventory and QoE limitations report; actual encoder/decoder tests conditional on evidence, separate #109. |
| W12-7 | A+B/owner | Report tradeoffs, actual review status, scientific claims and distinct closure decision. |

Assignments are proposed approximately equal responsibility, not completed
student work or signatures. Human review optional under existing amendment.
Codex AI authored startup; Student A/B human execution/review NOT RECORDED.

## Measurable exit criteria and test plan

1. Freeze causal estimator-to-budget-to-recommendation contract, all units,
   accounting boundary, ladder/hysteresis, unknown policy, observation identity,
   saturation/freshness/clock semantics and provenance before full scoring.
   Startup kernel alone does not meet adapter criterion.
2. All known-budget recommendations are members of ladder and <=payloadBudget;
   decrease on first qualifying degradation, increase <=one step after exactly
   N consecutive new qualifying events. Unknown resets to explicit suspension
   recommendation while remaining UNKNOWN. Repeated query cannot add evidence.
3. Precommit >=8 paired cases: healthy,bottleneck,outage,recovery,missing,stale,
   unsaturated,oscillatory threshold. Same service truth/probe arrivals/initial
   buffer/observation schedule for fixed and adaptive. Truth used only for
   service/scoring, not hidden controller input. Include off-grid events.
4. Resolve Week11 queue batching artifact BEFORE ranking: analytical
   continuous-fluid reference or 0.1/0.01/0.001s refinement with fixed event
   boundaries; finest pair dropped/served/residual discrepancy <=0.1% of
   offered bits per case and integrated backlog <=1% of reference. ASSUMED
   numerical tolerances, not physical acceptance. If failed report NOT CONVERGED,
   no favorable reranking/tolerance tuning. Archive all cases including regressions.
5. Export per-event capacity/availability/ages/budget/rate/recovery plus per-
   interval arrivals/service/drop/residual and matched summaries. Conservation
   absolute1e-6 bit + relative1e-10, no state/identity tolerance. Report bitrate
   switches,recovery delay,unavailable/suspended duration,delivered payload,
   backlog,censoring and overload separately. No requirement that adaptive win.
6. Full MATLAB/Python suites PASS with zero failures/incomplete; independent
   golden traces,causal future-suffix/query-grid invariance,duplicate/stale/
   invalid/overflow/isolation challenges; two fresh exports byte-identical;
   every numeric/state field replayed; source/log/per-test/hash manifests.
7. QoE claims require actual codec/frame/reference/decoder evidence and metric
   definitions. Without #109 evidence report codec/server/perceptual QoE NOT RUN,
   synthetic service proxies only, and explicitly narrow any requested weekly
   closure. Unknown hardware performance never receives PASS. Owner final
   disposition distinct from test results; Week12 not closed by this startup.

Studio integration is conditional on a real consumer/schema need and a
separate tested science-pin update. Current pure kernel changes no adapter
contract; no Studio PR warranted. No private integration skip relabeled PASS.
