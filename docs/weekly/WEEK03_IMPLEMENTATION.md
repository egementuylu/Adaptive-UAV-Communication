# Week 03 — Data preparation task sheet

Week status: CLOSED / PASS by user-directed transition; see WEEK03_REVIEW.
Technical completion: PARTIAL. Read-only inventory executed; normalized extraction/model freeze not approved. Remaining tasks below are carried forward before measurement-dependent analysis.

## Executed
[inspect_week03_inventory.py](../../scripts/inspect_week03_inventory.py) verifies canonical SHA-256 before parsing and inventories selected message counts, union of fields, first/last/min/max TimeUS and per-type decreases in decoded encounter order. No data is edited, aligned or resampled.
[Inventory](evidence/week03/2026-11-03_inventory.json) is independently executed evidence, not a reproduction of every prior statistic.
[Parser stderr](evidence/week03/2026-11-03_parser-stderr.txt) is retained without repair. Initialization diagnostics are captured separately by the script; the count in the compact inventory refers only to initialization, not the entire parse.

## Remaining implementation after research review
- Retain decoded index and byte offset; explicitly define zero-based conventions.
- Capture all parser diagnostics per dataset, anomalous timestamps/instances and neighbouring records. Establish record-level effects before assigning approved masks.
- Define reviewed ARM segmentation and quality policy; preserve original order, flags and raw values.
- Implement the approved active schema/export with separate raw, decoded, derived and QA layers.
- Validate hash mismatch rejection, missing message types, nonmonotonic time, instance separation, open segment ends, flagged records and count reconciliation using independent fixtures; retain actual results.
- Independently rerun descriptive summaries under the reviewed inclusion policy.

No RF model, interpolation, fitted propagation, LQE, tracker or video code is authorized here.
