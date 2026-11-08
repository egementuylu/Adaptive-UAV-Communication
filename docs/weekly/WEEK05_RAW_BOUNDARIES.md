# Week 5 raw boundary diagnostic (8 November 2026)

Week5 ACTIVE/PENDING. CP-L1-002 POLICY OPEN. Measured fitting BLOCKED.
This is an executed structural audit, not measurement acceptance or calibration.
Update after Claude review: see `docs/reviews/PR55_CLAUDE_DISPOSITION.md` and
`evidence/week05-raw-boundaries-review-fixes-20261108/manifest.json` for R1-R7
fixes, the user-supplied Student A/B acknowledgment and new source SHA/results.
The sections below preserve the original execution/review state at 8fc4da6.
Current Python validation is 53/53; official MATLAB regression is 110/110 on
`b0ba95ac32e0665278198bf7cff0dce984dfbb54`. MATLAB does not run the Python tool.
Current raw B0/B1 --summary outputs are directly reproducible with the CLI;
their bytes and logs are hashed in the new manifest. Original evidence remains
historical. Current-head independent review is pending after code changes.
Original repositories and raw files were read only; no raw bytes or executables
are included. Raw file paths are deliberately omitted from versioned evidence.

## Execution and provenance

Base: `bdc591b35de1b5dceffa64576cafc243cc3f1be7`.
Executable/test source tested: `9d15fdcd3c050bc1dc328dca48659751fe713161`.
See `evidence/week05-raw-boundaries-20261108/summary.json` for exact canonical
B0/B1 sizes and SHA256 identities, streaming verification PASS, structural
offsets, clocks, ARM events and SHA256 of genuine test logs.
Python 3.11.1: 40/40 (previous 29 plus 11 new synthetic tests).
Official MATLAB R2026a Update 5 (26.1.0.3346908): 110/110, no incomplete.
The first restricted-environment MATLAB startup failed before tests; the
successful official run is separately preserved, not inferred from old tests.

Run from a clean checkout, with an external new output directory:

```text
python scripts/week05_raw_boundaries.py --identity B0 --raw <private-original-path> > <external-new-output>/B0.json
python scripts/week05_raw_boundaries.py --identity B1 --raw <private-original-path> > <external-new-output>/B1.json
python -m unittest discover -s scripts -p "test_week05*.py" -v
```

Omitting `--raw` emits explicit RAW_MISSING / NOT_RUN. Wrong identity emits
IDENTITY_MISMATCH / FAIL before decoding. Ingested bytes are hashed again after
streaming verification. Memory is bounded by the canonical file size on decode;
hashing uses 1 MiB chunks. The tool never writes to its input.

## Observed raw structure and derived conclusions

B0: 856 RAD structural candidates. Last RAD idx855 occupies [22486165,22486185),
TimeUS 1148769580. Its end is **29527 bytes before physical EOF 22515712**.
Last structural candidate is XKFS [22515686,22515706), followed by six bytes
that cannot form a complete known record. Thus last RAD is not last file record.
All positions are zero-based; record ends and spans are exclusive.

The independent FMT-length walker finds multiple unverified spans in the envelope
[9586197,9600509), consistent with earlier parser bad-header offsets ending at
9600508. These spans are **not** a count or reproduction of the parser's 1680
bad-header diagnostics. It preserves ATT idx4525/4531 and BAT idx1810 extreme
TimeUS values and subsequent regressions. It neither repairs timestamps nor
labels these as proof of reboot. Corruption, clock-domain change and parser
recovery remain unresolved alternatives. No reboot sequence is certified.

The six ARM structural events end with ArmState=1 at TimeUS 793709961; no later
decoded ARM disarm is found. The counterfactual interval ending at last RAD is
[793709961,1148769580), duration 355.059619 s; the last RAD itself is excluded.
The walker permanently marks candidates after the first recovery as tainted.
Consequently last RAD remains **BOUNDS_UNVERIFIED**, even with raw identity PASS.

B1 identity also passes. Last RAD idx1619 ends at 43278773, 20043 bytes before
EOF 43298816. This does not create an open ARM interval or approve measurements.

This walker validates lengths against on-stream FMT definitions and consumes
payloads at those lengths, rather than searching for naive RAD byte markers or
depending on an unstable parser tag. It has no per-record CRC validation.
A recovered header can be a payload coincidence: all recovered candidates and
changed FMT definitions remain untrusted. Even a contiguous chain does not
establish semantic reliability. The last structural record is a candidate,
not an independently verified last reliable record. Fields other than selected
TimeUS/ArmState are intentionally not decoded; geometry and RF semantics are
outside this diagnostic. No raw coordinates are exported.

## Review and owner decision handoff

The final draft PR head SHA is the review target, stated in its description.
Reviewers must independently obtain that exact SHA, record their name, SHA,
commands, result, limitations and signature/date. Any subsequent commit
invalidates current-head sign-off. Historical reviews of other SHAs do not count.

| Reviewer | Required independent work | Status |
| --- | --- | --- |
| Student A | Half-open time/ARM semantics, anomaly explanation, clock domains and geometry implications | PENDING |
| Student B | Independently stream rehash both originals, decode boundaries with a separate method, inspect recovery/EOF/ID/TimeUS and rerun tests | PENDING |
| Claude AI | Code/security review, FMT conflicts, false resync, truncation, input changes, negative edge cases | PENDING |
| Named owner | Record explicit policy decision after independent evidence | PENDING |

Owner alternatives: (A) continue excluding the open final ARM interval; (B)
consider bounding to a separately validated last reliable RAD only after named
independent reviewer and owner approval. Option B is not selected here. Neither
option approves GPS-age thresholds, a measured mask, RF calibration, or transfer
from RFD868x to proposed RFD900x. Approved measurements remain zero.

## Studio and process check

Studio main remains `5ad2b49c5a4192c4b91a78abddd9b5e5a117196e`.
Run [42501033558](https://github.com/egementuylu/Adaptive-UAV-Studio/actions/runs/42501033558)
is completed/success. Unexpired unsigned Windows artifact 13624774493 is
146101805 bytes; API digest SHA256
`93ce7be74a93b2d78e9e5b2061a76e3458c2a94d3cb4bad77a7a8c5346b18810`.
Artifact presence/digest metadata were checked; this audit did not install it.
Both science-link.json and gitlink upstream/communication equal
`c88e9bdf9388c41ae7ea85e6e300aec92225f668`, intentionally behind science main.
No pin update or additional Studio PR is needed for this diagnostic.

Both main branches report protected=false. No admin settings changed.
The existing Studio `docs/reviews/MERGE_ENFORCEMENT.md` supplies owner ruleset
steps; applying them requires explicit owner authorization. Do not require the
main-only private packaging job on docs-only PRs. PR54 and Studio PR17 were
merged without recorded independent GitHub PR review; merge is not acceptance.
This work is a feature branch and DRAFT PR only. No auto-merge or main push.
