# Week05 — propagation selection and data QA

Status: CLOSED / OWNER-DIRECTED (2026-11-09), synthetic software and data-QA
milestone only, with mandatory carry-forward. See
[owner decision](../reviews/OWNER_DECISION_20261109_WEEK05_CLOSURE.md).
Week4 remains CLOSED / PASS for synthetic analytical software only.
CP-L1-002 physical controller policy remains OPEN; model freeze and measured
fitting remain blocked by their outstanding prerequisites.
No previous Week05 records were present at base 6d199291f992d90dfc95d1d10b6de7a485855da4.

Scope: source/applicability matrix, separate telemetry900 and video5735 scenarios,
a small isolated synthetic comparison interface, reference/regression tests and
measurement-readiness review. This increment is not a selected/frozen propagation
model, field calibration, RSSI decoder, hardware budget or controller.

Student A/owner: explain equations/units, assess geometry and proposed selection.
Student B: independent source/version/applicability audit, Week3 QA carry-forward,
independent reference and holdout-test proposal; report exact reviewed SHA.
Code/research was AI-prepared by Codex at the owner's request. Student B approval
has NOT been supplied. See WEEK05_REVIEW.md for the pending checklist.

Original exit gates (retained). The owner-directed operational closure carries
the outstanding items forward; they remain required before model freeze or
measured fitting. No blanket PASS of these gates is asserted:
1. Named human review of model scope, environment, geometry, LOS/Fresnel clearance,
   heights and versioned primary sources; explain mathematical limits.
2. Review synthetic implementation and actual clean-SHA MATLAB tests.
3. Resolve B0 parser/ATT/BAT timestamp damage, B1 suspect final RAD sample,
   reviewed segment/flag policies, normalization and modem/firmware decoding before
   ANY measured fit. Preserve raw records/order and diagnostics; never sort away damage.
4. Define independently held-out flight/segment data before estimating parameters;
   no row-random split leaking adjacent samples. Historical RFD868x is not RFD900x.
5. Separate link identities/antenna patterns/frequency/configuration and hardware
   sensitivities; unknown thresholds remain unknown, 2.4GHz RC excluded.
6. Student A/owner and Student B explanations/cross-review and named gate decision.

Studio stays pinned to reviewed Week4. Science merge does not move the Studio
pin automatically: a later independent Studio PR must update both gitlink and
science-link.json and execute schema v1 compatibility checks.
