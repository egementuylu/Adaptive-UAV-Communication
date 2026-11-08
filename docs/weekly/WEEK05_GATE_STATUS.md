# Week 5 gate status — 9 November 2026

Current operational status: **CLOSED / OWNER-DIRECTED**, synthetic software
and data-QA milestone only. See
[owner decision](../reviews/OWNER_DECISION_20261109_WEEK05_CLOSURE.md) for explicit
carry-forward of gates 1–6. The earlier table below records outstanding
scientific prerequisites; it is not converted to PASS. A/B review is pending,
model freeze is pending, fitting is BLOCKED and CP-L1-002 is OPEN.

## Pre-closure status map (historical; prerequisites remain open)

Prepared by Claude (AI) for the owner and Student A/B. This is a status map, not
a gate decision. Week 5 stays **ACTIVE / PENDING**. CP-L1-002 POLICY stays OPEN.
Approved measurements: 0. `fittingAuthorized`: false. The Studio pin is unchanged.

## Exit gates (WEEK05_PLAN)

| # | Gate | Prepared (AI work and owner decisions) | Still required (human) | Status |
| --- | --- | --- | --- | --- |
| 1 | Named human review of scope, environment, geometry, LOS/Fresnel, heights, sources | Ground-antenna reference (decision A, ASSUMED offsets); elevation reference (AI choice, owner-delegated); source audit SRC-027/028; field configuration SRC-026 | Named review incl. Fresnel/ground-reflection question at 1 m antenna height; explanation of model limits | OPEN |
| 2 | Review synthetic implementation and clean-SHA MATLAB tests | Earlier actual MATLAB evidence: 94/94 (82d2383) and 103/103 (bf564d3) | Human review; MATLAB run on the current head (**MATLAB NOT RUN by Claude**) | OPEN |
| 3 | Resolve B0 damage, B1 suspect RAD, segment/flag policy, normalization, modem decoding | B0 damage bounded and corroborated (PR57–59), decisions 1B/2B (PR63); B1 final RAD = counter reset, flagged and excluded; schema v0.1 ACTIVE; measurement policy v1 (this PR); firmware/settings recorded; RSSI relative-only by owner decision | Student A/B exact-head reviews of PR57–PR66; Student B cross-check of SRC-026; RSSI→dBm stays NOT_ESTABLISHED | DECISIONS MADE, REVIEW PENDING |
| 4 | Held-out data defined before estimation; no row-random split | Within-flight time blocks (owner); values ASSUMED (AI); B0 has no holdout without its recovered part | Student B review/proposal of values; owner confirmation | PROPOSED |
| 5 | Separate link identities, antenna patterns, frequency, configuration, sensitivities | B0 and B1 recorded as distinct configurations (P-035…P-054); 2.4 GHz RC excluded | Antenna model/gain/pattern (UNKNOWN); receiver threshold for this firmware (UNKNOWN; x-series datasheet −96 dBm at 200 kbit/s, applicability TO_BE_VERIFIED); aircraft antennas | PARTIAL |
| 6 | Student A/owner and Student B explanations, cross-review, named gate decision | — | Everything | OPEN |

## Readiness checks (`config/week05_data_readiness.json`, unchanged)

| Check | Status | Latest evidence |
| --- | --- | --- |
| rawIdentity | VERIFIED | WEEK05_DATA_READINESS |
| recordLevelQa | PENDING | recovery corroboration, labels 1B/2B, measurement policy v1 |
| timeAlignment | PENDING | GNSS clock continuity (PR57); preceding-GPS pairing (schema v0.1); RAD TimeUS = receive time (source audit) |
| radioDecoding | PENDING | relative-only RSSI decision; dBm mapping not established |
| antennaGeometry | PENDING | ground-antenna and elevation references (owner estimates ASSUMED) |
| linkConfiguration | PENDING | SRC-026, P-035…P-048, P-049 |
| calibrationHoldout | PENDING | measurement policy v1 |
| independentReview | PENDING | none |

The statuses are not flipped by Claude: VERIFIED needs a reviewed evidence
reference, and no human review has happened.

## Update 2026-11-09 (audit remediation)

PR #66 was merged into `qa/week5-radio-status-source-audit-20261108` after #65
had already been merged into main. Its content (policy v1, selection tool, this
map) therefore reached main only through the remediation draft PR from
`fix/week5-audit-remediation-20261109`. That PR also adds a Week05 Python CI
workflow; CI results are not MATLAB, not raw-data reproduction and not a review.
Gate statuses above are unchanged.

## What can close Week 5

Current-source execution update (2026-11-09, Codex AI): main
`754ba6e5a67a7b1ba32b64656739ad942626ab94` now has actual clean-checkout
MATLAB R2026a U5 110/110 PASS, Python 140/140 PASS, and read-only B0/B1/S1
reproduction with identical export/selection hashes. See
[completion packet](WEEK05_COMPLETION_PACKET_20261109.md). This supersedes the
missing current-source MATLAB execution item above, not its missing human review.
No readiness flag is promoted by this AI execution. The owner selected
preparation of a B0-diagnostic/B1-candidate scope proposal, not final acceptance.

1. Student B exact-head review of PR57–PR66 (or a merged head), including
   regenerating the export/selection CSVs and comparing hashes.
2. Student A/owner explanation of geometry, policy and limits in their own
   words; MATLAB tests on the reviewed head.
3. A named gate decision recorded in WEEK05_REVIEW.md.

Fitting remains blocked even after closure until `fittingAuthorized` is changed
by a separate, explicit decision. That is outside this week.
