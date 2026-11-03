# Week 03 — Measured baseline and common schema

Status: CLOSED / PASS by user-directed transition 2026-11-03; see [decision and carry-forward](WEEK03_REVIEW.md).
The recovery plan below is retained as an unadopted proposal and follow-up checklist; it is not a claim of completed criteria.

## Scope and authority
[Roadmap](ROADMAP_14_WEEKS.md) requires a clean-vs-competition RFD868x baseline and normalized dataset structure. No WEEK03_PLAN or WEEK03_IMPLEMENTATION exists in main at 9d7013db01722659c7f3bca436339f83245bfe86 or in the inspected feature/week03-baseline tree. This plan makes the missing acceptance contract explicit; it is not a retroactive approved gate or permission to weaken prior requirements.
Week 2 remains CLOSED / PASS per [review](WEEK02_REVIEW.md). Week 4 research is active; formula implementation still requires its own human research checkpoint.

## Work allocation (proposed)
Student A (~50%): raw/decoded/derived semantics, time/schema contract, interpretation limits, baseline report; review B's preparation.
Student B (~50%): reproducible read-only extraction, QA/index/offset evidence, independent checks and tests; review A's contract. Both explain their work and record human research review before model freeze.

## Proposed exit criteria
1. Canonical file sizes/hashes and RFD868x versus proposed RFD900x provenance preserved.
2. Reproducible scripts, environment, commands and complete diagnostics retained; inventory covers RAD/ARM/DSF and GPS/GPA/POS/ATT/MODE/BAT/POWR, including missing messages and time defects.
3. Segment boundaries, ARM alignment, B0 open end and index/offset convention documented and reviewed.
4. B0 parser damage (including ATT/BAT time defects), B1 suspect final RAD and any other diagnostics have explicit reviewed inclusion/exclusion decisions; raw records remain immutable.
5. Versioned active normalized schema specifies units/unknowns, time basis, instance identity, missing-value handling, provenance and QA companions; decoded unsupported metrics remain unavailable.
6. Read-only normalized extraction and validation produce traceable outputs with reconciled counts and no silent sorting, interpolation or loss of QA.
7. Reproducible descriptive B0/B1 summaries state populations/filters and sensitivity to QA policy. No causal TXPOWER comparison, calibrated raw RSSI/Noise, PLR from RxErrors, or RF-outage inference from logging gaps.
8. Actual applicable validation output is retained; authors explain implementation and each other's review is recorded.
9. Named human research/gate review records date, evidence, unresolved risks and decision in WEEK03_REVIEW; all written criteria and PROJECT_RULES satisfied.

These proposed criteria were not adopted as a historical gate. User-directed closure supersedes their use as a transition blocker; unresolved technical work remains in WEEK03_REVIEW.
