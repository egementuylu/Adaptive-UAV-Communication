# PR56 Claude AI review (exact head)

AI review by Claude, 2026-11-08. Not Student A/B review, not owner acceptance.
Reviewed head `d921ad39264875612e8cd0fdeff018c7ea42e8dc` (verified via
`refs/pull/56/head` and the GitHub API). Executable source
`20386378787debe8d2710d5c310938eda9aeae16`; later commits change evidence/docs
only. PR56 was already merged (`b4b9477`) with 0 recorded reviews; this review
does not approve that merge retrospectively.

## Executed by the reviewer

* Python 3.13.18: `python -m unittest discover -s scripts -p "test_week05*.py"` from
  repository root: 65/65 OK. From `scripts/` one test fails because it reads
  `config/` relative to the working directory (R-8).
* PR56 tools on read-only canonical copies (identity PASS):
  `week05_recovery_confidence.py` and `week05_recovery_pymavlink.py`
  (pymavlink 2.4.50) produce B0/B1 JSON **identical** to the committed evidence.
  B0 1.1 s / 73 MB peak; B1 1.7 s / 126 MB.
* Manifest hashes: all 10 entries match the committed blobs.
* Adversarial synthetic probes (outside the repository).
* MATLAB: **NOT RUN**.

## Findings (most severe first)

| ID | Severity | File:line | Finding | Fix |
| --- | --- | --- | --- | --- |
| R-1 | MEDIUM (interpretation) | `docs/weekly/WEEK05_MASTER.md` (recovery paragraph); `week05_recovery_confidence.py:1-5` | The frozen walker, PR55 `scan` and pymavlink share the same resynchronisation rule: accept the first `A3 95` + known type that fits. Post-recovery agreement (15742 = 15742 = 15742) therefore follows by construction and is not independent evidence of authenticity. The master doc calls the walker "independent". | Describe it as an implementation cross-check. Use field-level corroboration (DSF accounting, GNSS time; see WEEK05_RECOVERY_CORROBORATION.md) for evidence. |
| R-2 | MEDIUM (classification) | `week05_recovery_confidence.py:44-47, 68` | `PRE_RECOVERY` ends at the first structural gap, but damage can start inside a record whose header is intact. In B0 the VIBE at [9586169,9586197) is labelled PRE_RECOVERY yet its TimeUS high word is corrupt (1152930318784867975). | Document that PRE_RECOVERY is structural only; flag prefix records with impossible clocks; consider moving the prefix boundary to the start of the damaged block (owner decision). |
| R-3 | LOW | `week05_raw_boundaries.py` `audit()` forward rule (`prev is trusted`) | After the first taint, `trusted` never advances, so the forward-jump check is disabled for the rest of the file. Probe: post-recovery spike of 10^12 µs is reported only as the following regression; a spike in the final record is not reported at all. | Keep a separate tainted reference and report tainted forward jumps with their own reason. |
| R-4 | LOW (false positives) | same rule, `FORWARD_JUMP_US = 60_000_000` | On real data the rule flags every disarmed logging pause (B0: 10 entries such as RAD 283.7→438.8 s; B1: 7 entries). With `LOG_DISARMED=0` these are expected gaps, not clock anomalies. | Label them `LOGGING_PAUSE_CANDIDATE` when they coincide with ARM-on/EV 10, or report pauses separately. |
| R-5 | LOW | `week05_recovery_confidence.py:122-123` | `openARMStatus` becomes `LAST_CANDIDATE_DISARM...` even when that disarm is POST_RECOVERY (probe: tainted ArmState 0 after a gap). | Require the last ARM to be PRE_RECOVERY or report its classification in the status. |
| R-6 | LOW | `week05_recovery_confidence.py:103-105` | `lastRADByteWindow` exports raw payload bytes from neighbours with a fixed window. In B0 it covers GPA/ATT/PIDR, but in another log it could cover GPS/POS latitude/longitude, contradicting "no raw coordinates exported". | Export neighbour boundaries only, or redact bytes of position-bearing types. |
| R-7 | LOW (evidence) | commit `d921ad3` | `python-tests.log` was rewritten (CRLF→LF) and its manifest hash replaced (`e30da99…` → `9be9692…`). Content is the same apart from CR, but the originally recorded bytes are no longer the manifest reference. | Keep the original and add a normalised copy with its own hash and a note. |
| R-8 | INFO | `scripts/test_week05_segment_diagnostic.py:133` | Test depends on the working directory. | Resolve `config/` from `__file__`. |
| R-9 | INFO (tests) | `scripts/test_week05_recovery_confidence.py` | No tests for duplicate-name FMT (line 58), reserved FMT redefinition (line 28), the real `QBIBB` ARM layout, neighbour boundaries, `audit()` cross-parse, or `crosscheck()`. Probes show current behaviour is correct. | Add synthetic tests with an injectable identity. |
| R-10 | PROCESS | PR56 | Merged about 1.5 min after its final commit while its own doc says "draft must not auto-merge" and all reviews PENDING; `main` unprotected. | Follow MERGE_GATE: keep follow-ups draft until exact-head reviews and a written owner decision exist. |

No critical defect. Fail-closed behaviour holds: identity gate, single ingestion
hash (no TOCTOU between hash and parse), exact uint64 strings, frozen schemas,
permanent taint, no endpoint closure, no masks, `fittingAuthorized=false`.

## Distinguishing evidence classes for PR56

1. Verified structural: boundaries, gaps, chains, counts, exact clocks; reproduced.
2. Derived: "corruption region"; agreement of three implementations of one rule.
3. Unverified: authenticity of post-recovery records; completeness; clock continuity
   (now partly corroborated by GNSS time, see WEEK05_RECOVERY_CORROBORATION.md).
4. Human acceptance: none.
