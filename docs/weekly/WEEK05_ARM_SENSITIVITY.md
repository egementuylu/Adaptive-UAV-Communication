# Week 5 open final ARM sensitivity — executed, not accepted

Status: Week5 ACTIVE/PENDING; CP-L1-002 OPEN; measured fitting BLOCKED. Approved samples remain zero. No approved measurement mask or policy-B selector was introduced. Student A/B current reviews PENDING; Claude current AI review PENDING; owner decision OPEN.

## Computation and endpoint finding

Execution SHA `614b6b6f6f8554fbcd80c0456d948a9f014cbf1c` (later commits carry documentation/evidence only). Inputs are the committed prior parser report and original-order CSVs in evidence/week05-measured-qa-20261107. Their three hashes match the existing segment diagnostic summary. Prior parser source: `2acfa2d6e892d1bc491c8a0a1c86fb7c276633cd`; input identities, exact script-byte hashes, historical parser blob IDs, external log/detail hashes and Python version are recorded in the new evidence. No raw BIN was read, rehashed, repaired or modified; inherited identity is not a fresh decode or independent authentication.

`week05_measured_qa.py` supplies `rad[-1]['TimeUS']` to `segments`; an unmatched ARM-on becomes OPEN_END_LAST_RAD. `week03_dataflash_qa.decode` records `reader.offset` after decoding: this is the record END, not start. The report omits the final RAD offset; the unmodified pair CSV identifies B0 last decoded RAD idx855, END byte22486185, TimeUS1148769580. It is 29527 bytes before file size22515712; that gap alone proves neither truncation nor validity (other message types and padding may follow). The original report records strictly increasing RAD/GPS clocks and no outside-GPS-support pairs; these are consistency observations, not proof of a reliable endpoint or reboot-free shared clock semantics. No independent raw record-length/CRC/recovery/truncation audit establishes reliability. Therefore **BOUNDS_UNVERIFIED**; no accepted endpoint is computed.

Policy A leaves the existing closed-segment-only diagnostic unchanged. Policy B is solely a count of hypothetical eligibility if the existing last-decoded-RAD bound were assumed; it removes only OPEN_ARM_END_UNAPPROVED from the counting thought experiment. It retains all structural/age/hard rejects, and emits no policy-B row mask. Inconsistent/missing final identity, clock or endpoint gives null counterfactual counts. Both retain approvedMask=false and fittingAuthorized=false. Counts do not mean accepted/recovered measurements.

| Illustrative UNAPPROVED age | B0 A candidates | B0 B hypothetical | Delta | B1 A candidates | B1 B hypothetical |
|---|---:|---:|---:|---:|---:|
| 0.10 s | 24 | 500 | 476 | 581 | 581 |
| 0.25 s | 38 | 754 | 716 | 1546 | 1546 |
| 0.50 s | 38 | 754 | 716 | 1546 | 1546 |
| 1.00 s | 38 | 754 | 716 | 1546 | 1546 |

Population B0=856, B1=1620, original order/index/TimeUS/END offsets preserved. B0 A range24–38; B hypothetical500–754. B1 range581–1546 for both. All approved counts=0. At .25s B0 rejects716 open and102 outside; B1 rejects73 outside and1 stale. These thresholds are illustrative sensitivity inputs, not approved configuration or a proposed GPS-age decision.

All intervals are half-open [start,end). B0 closed [438609798,448709583) =10.099785s and [774410485,783209907) =8.799422s; hypothetical open [793709961,1148769580) =355.059619s. Last RAD equals end and is excluded. The historical Week3 report's inclusive open range has717 RAD; half-open here has716. This is an endpoint-convention difference, not newly recovered data. B1 closed [1119375557,1892974558) =773.599001s; no open interval exists, so policy B equals A.

## Parser anomaly intersections and limits

B0 prior report:1680 bad-header diagnostics in byte envelope[9586197,9600508]. No exported RAD END or selected preceding-GPS END lies in that envelope. RAD gap idx362 (END9567100, about904.793s) to idx363 (END9614648, about905.693s) brackets it; inputRow363 is explicitly retained as a gap proxy in every threshold table. This does not establish that no corrupted record intersects a pair: record-start offsets and individual bad-byte positions are absent from these exports. It also does not exonerate rows after parser recovery. The prior Week3 report counts2 GPS,7 ATT,3 BAT records with END offsets inside the envelope; none of those two GPS records is selected by a RAD pair inside the gap. ATT invalid TimeUS idx4525/4531 and BAT idx1810 are inside the envelope, with huge values and subsequent regressions. Their clocks remain ineligible; no ATT alignment, geometry inference or repair is performed. Exact pair contamination/physical reboot disposition remains PENDING.

B1 has no reported bad headers; RxErrors decreases at RAD idx1591/1592 are retained as annotations, not converted to PLR or interpreted as a reboot proof. No antenna position/orientation/polarization, height datum, modem firmware/field semantics, RSSI-to-dBm mapping, receiver threshold, calibration/holdout validity or RFD868x-to-RFD900x transfer can be inferred from these counts. No RSSI/noise field values are in the pair CSV. Missing scientific evidence cannot be replaced by a structural candidate count.

## Reproduce and actual tests

From repository root with Python3.11 and the existing QA dependencies (numpy/pymavlink2.4.50/matplotlib for the old tests):

```
python -m unittest discover -s scripts -p "test_week05*.py" -v
python scripts/week05_arm_sensitivity.py --evidence evidence/week05-measured-qa-20261107 --out NEW_EXTERNAL_DIRECTORY
```

Expected diagnostic exit2/BLOCKED; execution succeeded. Detailed original-order JSON remains in the external run directory, SHA256 in summary; summary contains tables and precise source/input provenance. The execution SHA and script-byte hashes will reflect the local checkout; compare payloads as well as source identities when reproducing on another OS (line endings may differ). SHA256SUMS.csv covers all published payloads except itself; evidence .gitattributes preserves bytes. Verify with hashlib or Get-FileHash. No archived evidence overwritten.

Python29/29 PASS:7 new synthetic tests plus22 existing. New cases cover open/closed half-open boundaries, age equality/stale, missing clocks, malformed/missing final RAD identity, duplicate preceding GPS identity, clock regression/reboot ambiguity and ARM hard rejection. Synthetic tests are not flight acceptance. Initial standalone Python installation lacked matplotlib; existing qa-env Python3.11.1 resolved this without dependency/source edits. MATLAB first failed before tests at startup with filesystem inconsistency; normal runtime access retry succeeded. Official full clean-checkout suite rerun at final executable SHA: MATLAB26.1.0.3346908 R2026a Update5 PCWIN64,110/110 PASS,0 failed/incomplete,exit0, clean before/after. New MATLAB tests0: implementation is Python, no MATLAB behavior changed. No science GitHub workflow matches a scripts/docs/evidence-only change; no CI PASS is claimed for this draft. Local validation is actual execution, not independent review.

## Independent exact-head handoff and owner decision

Final review SHA is pinned in the draft PR body after evidence commit; always reread GitHub live head. Any subsequent commit invalidates the review. Existing third Claude report reviewed older heads and is AI review; merged PR52/53 and Studio15/16 each had zero review records on recheck. MERGED does not mean APPROVED. No retrospective approval or invented reviewer account/request.

1. Student A independently checks ARM declarations, half-open final endpoint, source offset meaning, bounds reliability and anomaly/clock semantics first. Reproduce the A/B tables and explain why BOUNDS_UNVERIFIED cannot authorize policy B. Then evaluate GPS-age sensitivity and scientific limits; do not choose an age before endpoint disposition.
2. Student B independently runs Python29 and official MATLAB110 from an isolated clean exact-head checkout if available; mark READ/RUN/NOT RUN honestly. Rehash original report/CSV and published manifest, check row/index/offset retention, gap proxy and the missing raw reliability evidence. Do not modify raw data or the owner's E: repositories. Bind package/input/source/output hashes to actual commands/environment.
3. Claude independently inspects the exact final diff, negative cases, historical parser source and all approval/fitting boundaries. Record explicitly AI review; it cannot provide owner/human acceptance. No fresh Claude review is claimed here.
4. Each reviewer supplies real identity/kind/date, exact SHA, READ/RUN/NOT RUN scope, environment, reproducible commands, evidence URLs+hashes, file/line findings and disposition (PENDING/CHANGES REQUIRED/BLOCKED/acceptable within stated scope). Return records outside the reviewed commit, e.g. linked PR attachments, avoiding self-reference.
5. Owner separately writes a human decision on that exact SHA: ARM endpoint decision and rationale (retain exclusion, demand new evidence, or separately authorize a narrowly defined counterfactual policy proposal), unresolved anomaly/clock issues, then GPS-age decision, then modem/field semantics, hardware, geometry and holdout. Record acceptance/rejection/defer independently of code approval. This document is a checklist, not the owner's decision. Implementation/review acceptance does not authorize fitting or close Week5/CP-L1-002. Policy approval would require a separate reviewed change. Studio pin remains c88e9bdf9388c41ae7ea85e6e300aec92225f668; a future move needs independent review and its own PR.
