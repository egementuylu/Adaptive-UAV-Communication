# Week 03 — Gate audit

Audit date: 2026-11-03. Prepared by Codex; this is an evidence audit, not human approval.
**Decision: NOT PASSED / remains ACTIVE.** Week 2 CLOSED / PASS is preserved.

## Repository snapshot
- main: 9d7013db01722659c7f3bca436339f83245bfe86.
- feature/week03-baseline: 0041ad84284ada842cf35855f727349064cdc5d1; PR #21 merged 2026-10-20 (literature work).
- docs/week03-data-inventory: 7f22f82c3f3623627ce6562764fb993a4904c4bb; PR #22 merged 2026-10-20.
- No open PRs in the inspected collection; main check-runs total_count=0. This is not CI PASS.
- WEEK03_RESEARCH and MASTER exist; PLAN, IMPLEMENTATION and REVIEW were absent. No Week 3-specific adopted exit contract was found; roadmap and PROJECT_RULES still apply.
- Existing E:/Adaptive-UAV-Communication is on docs/week03-data-inventory with untracked tmp/. It was only read; no checkout, cleanup or mutation was performed there.

## Evidence matrix
| Requirement | Result | Evidence / remaining work |
|---|---|---|
| Canonical identities | VERIFIED | Both sizes and SHA-256 matched on this date |
| Previous RAD documentation | PRESENT / PROVISIONAL | PR #22; 717/1547 active candidates and prior distributions are still prior-console observations |
| Required flight-field inventory | EXECUTED | All seven requested types present in both files; linked JSON includes fields and time bounds |
| Parser/time integrity | OPEN | B0 bad headers and ATT/BAT nonmonotonic TimeUS; record-level effects not reconciled |
| Segmentation and QA decisions | OPEN | B0 open end, parser bracket and B1 final sample policy need review |
| Normalized dataset structure | PARTIAL | Logical schema and provisional mapping exist; active frozen contract/export absent |
| Reproducible baseline package | OPEN | Inventory is reproducible; historical filters/distributions and full extraction not reproduced |
| Research/author explanation/human review | PENDING | No named Week 3 review/date/approval |
| Written complete exit contract | PROPOSED | New PLAN requires human adoption; no retroactive PASS |

## New independent inventory
Python 3.11.1; pymavlink 2.4.50; script exited 0. Selected counts:
| Type | B0 | B1 |
|---|---:|---:|
| RAD | 856 | 1620 |
| GPS / GPA (each) | 2125 | 4057 |
| POS | 10629 | 20278 |
| ATT | 10630 | 20279 |
| MODE | 9 | 16 |
| BAT | 4250 | 8110 |
| POWR | 4249 | 8110 |

B0 ATT has 2 decreases and maximum TimeUS=1730508707469948121; BAT has 1 decrease and maximum TimeUS=18155411512718463. These are decoded observations requiring investigation, not asserted physical flight times or a diagnosed cause. No selected B1 message type has a TimeUS decrease in this scan; this does not prove global integrity, correct units or GNSS quality. First/last bounds alone would miss B0 defects. Counts include potentially invalid records and mixed instances.

## Reproduction
From repository root, with Python 3.11.1 / pymavlink 2.4.50:
```powershell
& $py scripts/inspect_week03_inventory.py data/raw/flight_logs/clean_rf/00000030.BIN data/raw/flight_logs/competition/00000143.BIN 1> inventory.json 2> parser-stderr.txt
```
Set $py to the existing inspection environment's Python. In this audit the script ran from the separate writable project workspace against absolute E:/ input paths. No MATLAB tests were run: no MATLAB implementation changed. No new unit-test PASS is claimed. The JSON under evidence is a compact representation with initialization diagnostics replaced by their count; receive-time stderr is retained separately.

## Risks and next actions
Retain raw RSSI/Noise; do not convert to dBm without exact modem/firmware evidence. RxErrors changes are diagnostics, not PLR. DSF Dp=0 in prior evidence does not establish byte integrity. Different flights/firmware preclude a causal 10 vs 30 dBm comparison.
Next: reconcile anomalous records and parser scope, freeze reviewed schema/QA/segments, build and validate the normalized baseline, obtain human review, then reassess every adopted exit criterion. Week 4 may be planned but its module must not be implemented before this gate passes.
Human reviewer/date/decision: pending.
