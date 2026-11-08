# Week 5 secondary log S1 corroboration (8 November 2026)

S1 = `00000141.BIN` (SRC-019), **secondary and non-canonical**. Diagnostics run
under the owner decision in `docs/reviews/OWNER_DECISION_20261108_S1_SECONDARY.md`.
Not added to the readiness population; radio system and TX power remain
TO_BE_VERIFIED/UNKNOWN; no RF use, mask or fitting. Week 5 ACTIVE/PENDING,
CP-L1-002 OPEN, fitting BLOCKED, 0 approved measurements. Claude (AI) work.

## Purpose

Check whether the field-level methods used for B0 (DSF byte accounting, GNSS
week/ms clock offset, ARM/EV/STAT agreement) behave the same way on a third,
independent recording. This tests the methods, not the B0 conclusions.

## Results (DERIVED; `evidence/week05-secondary-s1-corroboration-20261108/`)

Identity PASS (27,664,384 bytes; SHA256 matches SRC-019). Firmware string:
ArduPlane V4.7.0-dev (bade6273) — the same build string as B1; B0 is
ArduPlane V4.6.3. `LOG_DISARMED=0`.

| Check | S1 | B0 | B1 |
| --- | --- | --- | --- |
| Unverified envelope / islands | none | 4 damaged 512-byte blocks, 9 islands | none |
| DSF intervals with residual 0 | 505 / 506 | 415 / 417 | 794 / 795 |
| Non-zero residuals located at | disarmed pause 947.4→1043.3 s | disarmed pauses | disarmed pause |
| `DSF.Dp` max | 0 | 0 | 0 |
| GNSS fixes; steps > 50 ms | 2588; none | 2125; none | 4057; none |
| GNSS offset drift | −37.1 ppm | −14.1 ppm | −35.9 ppm |
| ARM events with EV and STAT agreement | 3 / 3 | 6 / 6 | 3 / 3 |
| Last ARM | disarm 1529.107 s, recorded in ARM, EV and STAT | ARM-on, no disarm recorded | disarm, recorded in all three |
| Recording after last disarm | ≈15 s (to 1544.05 s) | — | ≈15 s |
| pymavlink field cross-check | all equal | all equal | all equal |

Observations (DERIVED, not explanations):

* The DSF relation, `Dp=0`, the absence of GNSS steps and the triple ARM
  agreement repeat on a third file. Their only exceptions are disarmed logging
  pauses in all three files. This supports using them as corroboration methods.
* S1 and B1 share a firmware build and a similar drift (−37/−36 ppm); B0 differs
  (−14 ppm). The cause (board, oscillator, temperature) is not identified.
* The final S1 MSG at 1539.007 s is "AFS State: DATA_LINK_LOSS", after the
  disarm. It is reported as text only; no link-quality conclusion is drawn.
* B0 remains the only file whose recording ends without a recorded disarm.

Validation: source `bce4c44`, Python 3.13.18, 85/85 OK (84 + 1 identity test);
MATLAB NOT RUN. Student B re-verification of SRC-019 remains OPEN.
