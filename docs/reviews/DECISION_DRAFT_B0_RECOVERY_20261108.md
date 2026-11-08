# Decision draft — B0 recovery questions (owner to decide)

Prepared by Claude (AI), 2026-11-08, at the owner's request. This is a **draft**.
Nothing here is decided until the owner writes the decision in their own words
below. Student A/B exact-head reviews of PR57–59 are still PENDING; the owner may
choose to wait for them. Evidence: `docs/weekly/WEEK05_RECOVERY_CORROBORATION.md`,
`docs/reviews/PR56_CLAUDE_AI_REVIEW_FIXES.md`, `docs/weekly/WEEK05_SECONDARY_S1_CORROBORATION.md`.

None of the options below approves a GPS-age threshold, a measurement mask,
RF calibration, fitting or RFD868x→RFD900x transfer.

## Q1 — A separate "corroborated post-recovery" status?

| Option | Meaning | Consequence |
| --- | --- | --- |
| 1A Keep as is | All B0 records after 9586197 stay `POST_RECOVERY_UNVERIFIED`. | Simplest; B0 recovered chain (311,056 records, ~244 s) stays unusable for any later eligibility step. |
| 1B Add a status, criteria only | Define `CORROBORATED_POST_RECOVERY` for records in long chains outside damaged blocks, **only if** all hold: DSF residual 0 across the envelope, `Dp=0`, no GNSS step > 50 ms, ARM/EV/STAT agree. Taint remains recorded; the new label is additive. | Makes the criteria explicit and testable; still not measurement acceptance. Requires a code change, tests and review. |
| 1C Clear taint | Treat recovered records as untainted. | Not recommended: no CRC; corroboration is not authentication. |

AI view: 1B is the most defensible if a status is wanted at all; 1A is the safe default.

## Q2 — B0 final interval: "open ARM" or "right-censored at end of recording"?

Evidence: no disarm in ARM, EV or STAT after 793.709961 s; final STAT
(1149.209922 s) Armed=1, isFlying=1; last complete record 1149.328219 s; the
three other disarms in B0/B1/S1 are followed by ≈15 s of logging.

| Option | Meaning | Consequence |
| --- | --- | --- |
| 2A Keep "open ARM, BOUNDS_UNVERIFIED" | No interpretation of the end. | Policy A (exclude) remains the only usable choice. |
| 2B Label as right-censored recording end | Interval ends where the data ends; the true disarm is after the file. Endpoint for data purposes = last complete record (or last RAD), still marked unverified post-recovery data. | Gives Policy B a precise meaning (data truncation, not lost disarm). Does not by itself approve Policy B. |

AI view: 2B describes the evidence more accurately; choosing it does not select Policy B.

## Q3 — Move the PR55/PR56 prefix boundary from 9586197 to 9586176?

Evidence: VIBE [9586169, 9586197) has a corrupt TimeUS high word starting at
offset 9586176 (512-byte block start); PR59 now flags it (`prefixTailClockFlags`).

| Option | Meaning | Consequence |
| --- | --- | --- |
| 3A Keep 9586197, keep flag | Structural boundary unchanged; the corrupt record is flagged. | No code change; one flagged record (not a SELECT type). |
| 3B Move to 9586176 | Records overlapping the damaged block are treated as post-recovery. | Requires walker change, tests, regenerated evidence; changes no RAD/ARM/ATT/BAT count in B0. |

AI view: 3A is sufficient for current use; 3B only if block-level semantics become policy.

## Owner decision (to be written by the owner)

```text
Q1:
Q2:
Q3:
Reason (own words):
Name / date:
Waits for Student A/B reviews? yes / no
```

Status 2026-11-08: the owner's option selections (Q1 = 1B, Q2 = 2B, Q3 not
asked so 3A remains) are recorded in
[OWNER_DECISION_20261108_B0_RECOVERY_SCHEMA.md](OWNER_DECISION_20261108_B0_RECOVERY_SCHEMA.md).
The block above is left for the owner's own reason, name and date.
