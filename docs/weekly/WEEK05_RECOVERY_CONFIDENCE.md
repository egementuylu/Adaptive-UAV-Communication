# Week 5 recovery confidence: structural evidence only

Week 5 ACTIVE/PENDING; CP-L1-002 POLICY OPEN; fitting BLOCKED;
0 accepted measurements. No RFD868x-to-RFD900x transfer. Owner decision OPEN.
AI-assisted author implementation and reruns are not independent student review.

## Executed increment

Base main was `965b763816cfab6f13136e4e7c32d5cc857e3e7b`.
PR55 was merged at corrected head `c0b9844ccf2b673acee5e2443b2d93312c8cc936`
with 0 submitted reviews at this live check. No retrospective signoff is inferred.

`week05_recovery_confidence.py` independently enumerates sync-marker offsets and
walks length edges using only FMT definitions established on the uninterrupted
prefix. PR55 instead discovers schemas dynamically while resynchronizing.
Recovered FMT cannot introduce or replace a schema in the new implementation.
Schema conflicts, malformed FMT and gaps permanently mark subsequent candidates
`POST_RECOVERY_UNVERIFIED`; no count of matching headers clears that state.
`PRE_RECOVERY` means prefix structural provenance, not clock/physical validity or
an approved measurement. `EOF_UNVERIFIED` applies even when a candidate ends at EOF.
Record counts describe candidates, never eligibility masks.

Canonical size and SHA256 are mandatory before parsing. Exact uint64 clocks leave
the tool as decimal strings. Reports preserve schema definitions and source
offsets, contiguous chain intervals/counts, ARM chronology, anomalies, and the
last RAD's byte window and neighboring record boundaries. Sequence completeness,
reboots and missing events remain unresolved; no per-record CRC proof exists.
No arbitrary maximum flight-time threshold is used to reject a clock.

## New executed observations (DERIVED; structural only)

Both canonical original BINs were opened read-only, rehashed and reparsed locally.
Their sizes and SHA256 match the canonical configuration. No raw BIN is committed.
Small hex windows are diagnostic excerpts, not complete raw logs.

| Check | B0 | B1 |
| --- | --- | --- |
| Frozen vs PR55 selected tuple matches | 15742 | 30012 |
| Frozen-only / PR55-only tuples | 0 / 0 | 0 / 0 |
| Frozen vs pymavlink selected tuple matches | 15742 | 30012 |
| Frozen-only / pymavlink-only tuples | 0 / 0 | 0 / 0 |
| pymavlink bad-header diagnostics | 1680 | 0 |
| Unverified EOF bytes | 6 | 15 |

PR55 comparison includes start/end/typeId/exact-TimeUS. The separate pymavlink
2.4.50 rerun compares name/end-offset/exact-TimeUS; it does not independently prove
record starts. Matching implementations can share a false-positive boundary.
These are author-executed cross-parses, not independent human reviews.

B0 uninterrupted prefix ends at offset **9586197**, after 229709 structural
candidates. Inside the corruption region, syntactically fitting ATT/BAT candidates
carry implausible exact clocks. The recovered contiguous chain from **9600509**
through **22515706** contains **311056** candidates and no observed FMT shifts.
That is narrower, explicit evidence of length/header consistency under the frozen
prefix schema. It does **not** establish authenticity, clock continuity, absence
of lost/reboot events, physical validity, or permission to clear recovery taint.
No post-gap segment is promoted to structurally trusted or measurement eligible.

B0 last RAD remains typeId **79**, length **20**, idx **855**, bytes
`[22486165,22486185)`, exact TimeUS **1148769580**,
`POST_RECOVERY_UNVERIFIED`. Neighboring candidates are GPS, GPA, RAD, ATT, PIDR;
their boundaries are contiguous and included in the report. Physical EOF is
**22515712**, 29527 bytes after the RAD end. The last six bytes at 22515706 are
`a395345b5b81`; they cannot establish a complete final record.

| B0 anomaly | Offset | Exact TimeUS string |
| --- | --- | --- |
| ATT idx4525 | 9586582 | 74309463476259667 |
| BAT idx1810 | 9599670 | 18155411512718463 |
| ATT idx4531 | 9599768 | 1730508707469948121 |

Subsequent same-type regressions are preserved, not repaired or interpreted as
confirmed reboots. Six ARM candidates have exact TimeUS chronology
`269109605:0, 438609798:1, 448709583:0, 774410485:1, 783209907:0, 793709961:1`.
The final ARM is open; the tool does not close it at last RAD or EOF. The historical
hypothetical 355.059619 s last-RAD span remains unapproved. B1 has a last candidate
disarm and an untainted last RAD, but remains uncalibrated and unapproved.

## Reproduction and validation

From a clean isolated checkout, with Python 3.11 and the existing scientific
dependencies installed (`numpy`, `matplotlib`, `pymavlink==2.4.50`):

```text
python -m unittest discover -s scripts -p "test_week05*.py" -v
python scripts/week05_recovery_confidence.py --identity B0 --raw <canonical-B0-read-only-path>
python scripts/week05_recovery_pymavlink.py --identity B0 --raw <canonical-B0-read-only-path>
# Repeat both commands for B1 with its canonical read-only path.
matlab -batch "addpath('scripts'); run_week05_validation('<new-external-output-directory>')"
```

Source commit `20386378787debe8d2710d5c310938eda9aeae16`: Python **65/65 PASS**,
including 12 new negative/boundary tests. Official MATLAB R2026a Update 5:
**110/110 PASS**, 0 failed/incomplete, clean checkout before/after. MATLAB suite
does not execute Python. Evidence packaging and this document follow that source
commit; manifests hash the diagnostic source and normalized, path-redacted logs.
An earlier restricted MATLAB launch failed before tests with filesystem startup
error; the actual installed MATLAB reruns succeeded. Initial Python attempts
without dependencies failed import; the isolated complete environment passed.

Evidence: `evidence/week05-recovery-confidence-20261108/manifest.json` and adjacent
summaries, separate library cross-checks, test log and MATLAB result CSV.

## Exact-head independent handoff — all PENDING

Review the full final draft PR head shown in its description, not an ancestor.
Any new commit invalidates a previous exact-head approval until rerun/review.

* Student A: independently inspect exact ATT/BAT clocks and six ARM events;
  explain corruption vs reboot uncertainty; make a precise written ARM-policy
  recommendation without treating last RAD as a verified endpoint.
* Student B: independently rehash both original files, run both utilities and the
  65 Python tests, verify chain/gap boundaries and last RAD/EOF byte excerpts;
  record environment, command, source SHA, result hashes and all differences.
* Claude AI: independently review final source for false-sync/payload markers,
  malformed/redefined/recovered FMT, truncation, identity failures, exact clocks,
  no implicit eligibility, and no last-RAD/EOF ARM closure; record exact SHA.
* Human owner: decide CP-L1-002 and open ARM policy after independent evidence.
  Generic Week 5 acknowledgment supplies neither independent reruns nor endpoint
  acceptance. All approvals remain OPEN; draft must not auto-merge.

Studio live main remained `5ad2b49c5a4192c4b91a78abddd9b5e5a117196e`, science
gitlink `c88e9bdf9388c41ae7ea85e6e300aec92225f668`, Windows run 42501033558 SUCCESS.
Main protection was false. No Studio pin, source, or administrative rules changed.
