# Week 03 — Engineering Log

Status: CLOSED / PASS — user-directed transition on 2026-11-03; technical carry-forward items remain.

## 2026-11-03 — User-directed closure and transition
Current status: **CLOSED / PASS — user-directed transition with explicit carry-forward items.**
Decision source: Egemen's messages in this chat, "week 3 passed la" and "tamam işte geçelim diyorum ona göre devam ettir sen". This supersedes the assistant's prior recommendation to keep the week open. It is the user's closure/advance decision, not an assertion that every proposed criterion or independent check passed.
No separate Student B review, completed normalized export, model approval or missing test result is inferred. The recovery criteria drafted by the assistant were proposals, not a previously adopted contract.
Carry forward: record-level B0 parser/ATT/BAT time QA; reviewed segment/flag policy; reproducible normalized export and historical summary reruns; exact modem/firmware decoding and counter semantics. These remain prerequisites for using the affected measurements in calibration or physical-unit validation, but do not block independent Week 4 analytical research under the user's decision.
Week 4 is ACTIVE / RESEARCH. Human review of its researched model is still required before formula implementation/model freeze under PROJECT_RULES #14.

## Historical engineering record
The following entries describe earlier states and are retained for traceability.

## Scope and baseline

Documentation prepared 2026-10-20. GitHub main inspected at `2b5faa38b0504858f2814ff210cb4ea0788a19bb`.
[Week 2 review](WEEK02_REVIEW.md) explicitly records PASS and closure on 2026-10-20. That decision is preserved.
The local checkout and remote feature/week03-baseline were at `0041ad84284ada842cf35855f727349064cdc5d1`; neither inspected tree contained WEEK03_* records. This note does not reopen Week 2 or authorize implementation.

## Evidence and provenance

- [Data inventory and quality investigation](WEEK03_RESEARCH.md) is the detailed record.
- Canonical identity and historical configuration remain in [FLIGHT_LOGS.md](../data/FLIGHT_LOGS.md).
- RAD mapping is recorded in [COMMON_TIMESERIES_SCHEMA.md](../data/COMMON_TIMESERIES_SCHEMA.md).
- Investigation source: user-supplied verified console results and referenced conversation `6ac53204-ac78-83eb-8e4b-b28d672fae95` (“Proje Bağlamını Yenileme”).
- Evidence channel: `observed-from-user-console`; this is separate from parameter provenance classes.
- Local B0/B1 files were accessible under E:/Adaptive-UAV-Communication. Only byte sizes and SHA-256 were independently checked in this documentation session; both matched the canonical identities. No DataFlash parsing, metric recomputation or MATLAB execution was performed here.
- Firmware, ARM events, distributions and QA results below are transcribed observations, not independently reproduced analyses. Raw measurements remain MEASURED; historical TXPOWER settings remain USER_RECORDED.

## Result and limitations

Main active candidates are B0-S3 and B1-S1. Logging gaps associated with arming are not RF-outage evidence. B0 has a parser anomaly inside its active candidate; B1 has a suspect final active radio-status sample. Preserve all raw records and attach separate QA flags.

No causal B0/B1 power comparison, RSSI-to-dBm conversion, RxErrors-to-PLR conversion, resampling, model fitting or MATLAB implementation is approved by this record.

## Review and next checkpoint

Human reviewer, review date and decision: pending; no approval inferred.
Resolve parser-window scope, radio encoding and counter semantics; review segment selection and the flagged B1 sample before deciding analysis eligibility.
No Week 3 gate PASS or phase advancement is recorded. This investigation does not define or satisfy a complete Week 3 exit gate.

## 2026-11-03 — Gate audit and actual inventory
Main verified at 9d7013db01722659c7f3bca436339f83245bfe86; PR #22 is merged. [Gate audit](WEEK03_REVIEW.md) records NOT PASSED. Missing PLAN/IMPLEMENTATION are now proposed recovery records, not retrospectively approved documents.
Both canonical files were accessible read-only at E:/Adaptive-UAV-Communication and their sizes/hashes matched. The new selected-message inventory was actually executed with Python 3.11.1 / pymavlink 2.4.50. See [task sheet](WEEK03_IMPLEMENTATION.md) and [JSON evidence](evidence/week03/2026-11-03_inventory.json).
B0 ATT/BAT time defects require additional QA; no alignment, resampling, normalized export, historical-summary rerun or MATLAB test is claimed. Existing prior-console evidence remains separately attributed.
Week 4 preparation exists; implementation remains blocked.
