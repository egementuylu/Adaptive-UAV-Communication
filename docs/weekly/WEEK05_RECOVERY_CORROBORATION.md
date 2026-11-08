# Week 5 recovery corroboration (8 November 2026)

Week 5 ACTIVE/PENDING. CP-L1-002 POLICY OPEN. Measured fitting BLOCKED.
`fittingAuthorized=false`; approved measurement rows **0**. B0 open ARM endpoint
**BOUNDS_UNVERIFIED**. No RFD868x-to-RFD900x transfer. Recovery taint is **not**
cleared by anything in this document. Author: Claude (AI); this is AI-authored
diagnostic work, not Student A/B review and not an owner decision.

## Question

PR56 showed that B0 has an unverified recovery region and an open final ARM
interval. It could not say how much data is missing, whether `TimeUS` is
continuous across the region, or why the ARM interval is open. This increment
uses fields that are already inside the canonical file to test those questions.

## Method

`scripts/week05_recovery_corroboration.py` (source `4e0a65e`) reuses the PR56
frozen-prefix boundary rule (its chains are checked equal to
`week05_recovery_confidence.inspect`; this is an implementation check, not
independence). It then reports, without gating anything:

| Check | Fields | What it can show | What it cannot show |
| --- | --- | --- | --- |
| Block profile | byte offsets, 512-byte blocks (ASSUMED reporting unit) | where long contiguous chains stop and short islands begin | storage-layer cause |
| Logger byte accounting | `DSF.Bytes`, `DSF.Dp`, DSF offsets | whether bytes were inserted/removed between two DSF records | that the bytes are authentic |
| Independent clock | `GPS.GWk`, `GPS.GMS`, `GPS.Status`, `TimeUS` | `TimeUS` steps or reboots against GNSS time | sub-receiver-latency timing |
| ARM corroboration | `ARM.ArmState`, `EV.Id` (10/11), `STAT.Armed` | whether transitions are recorded by three message families | physical disarm after the file ends |
| Rate deficit | per-second counts of IMU/ATT/XKF1/BAT/GPS/RAD/STAT | approximate number of missing records | exact lost records |

`residual = (offset2 - offset1) - DSF2.Bytes - len(DSF2)` is an empirical
relation observed in both canonical files; it is not taken from firmware
documentation. (ArduPilot's log documentation describes `DSF.Bytes` as "Current write
offset", which does not match this per-interval behaviour; see
WEEK05_RADIO_DECODING_EVIDENCE.md S-g. The relation therefore stays empirical.)

## Results (DERIVED from canonical bytes; evidence in `evidence/week05-recovery-corroboration-20261108/`)

Both canonical identities passed (size and SHA256). Firmware string in VER:
ArduPlane V4.6.3. Prefix parameters: `LOG_DISARMED=0`, `LOG_BITMASK=65535`.

### 1. Corruption is confined to four 512-byte blocks (B0)

| Block | Bytes | Long-chain bytes | Island bytes | Sync markers |
| --- | --- | --- | --- | --- |
| 18723 | [9586176, 9586688) | 21 | 90 | 2 |
| 18724 | [9586688, 9587200) | 0 | 114 | 3 |
| 18725–18748 | [9587200, 9599488) | 497–512 each | 0 | 10–14 |
| 18749 | [9599488, 9600000) | 4 | 95 | 3 |
| 18750 | [9600000, 9600512) | 3 | 56 | 2 |

Normal blocks contain 10–16 markers. The 24 middle blocks are one contiguous
295-record chain whose `TimeUS` values (905.168–905.409 s) fall between the
neighbouring prefix and recovered records. All 9 island records lie inside the
four low-coverage blocks, including **ATT idx4525 (block 18723), BAT idx1810 and
ATT idx4531 (block 18749)**. The three extreme clocks are therefore confined to
the corrupted blocks.

The last record PR55/PR56 classify as `PRE_RECOVERY`, VIBE
`[9586169, 9586197)`, has `TimeUS = 1152930318784867975`. Its low 32 bits equal
905129607, the `TimeUS` of the preceding VIBE; only the high bytes, which lie
at and after offset 9586176, are wrong. **Corruption starts 21 bytes before the
first structural gap, inside a record labelled PRE_RECOVERY.**

### 2. No bytes inserted or removed across the envelope

B0: 415 of 417 consecutive DSF intervals have residual 0. The interval that
spans the whole envelope (DSF at 904.493377 s to 905.509602 s) has residual
**0**. The two non-zero residuals coincide with the disarmed logging pauses
(283.6→438.6 s and 463.1→775.1 s). `DSF.Dp` (dropped) is 0 in all 418 records.
B1: 794 of 795 intervals residual 0; the one exception is its disarmed pause.

Interpretation (DERIVED): the logger's own byte count matches the file layout
across the corrupted region, so the region is consistent with in-place damage of
2048 bytes, not with lost or inserted data. Per-second counts in second 905 show
deficits of IMU 6, ATT 2, XKF1 3, BAT 1 and none for GPS, RAD and STAT
(~40 ms of logging).

### 3. TimeUS is continuous against GNSS time

| Log | GPS fixes (Status ≥ 3) | Max offset step | Drift | Max residual |
| --- | --- | --- | --- | --- |
| B0 | 2125 (904 pre, 2 inside, 1219 post) | none above 50 ms; 38 µs across envelope | −14.1 ppm | 34.1 ms |
| B1 | 4057 | none above 50 ms | −35.9 ppm | 32.0 ms |

A reboot restarts `TimeUS` and would appear as a large offset step. None
exists, including across the disarmed pauses. Mission messages are also
continuous: "Mission: 7 WP" at 904.009 s (prefix) is followed by "Reached
waypoint #7" at 913.109 s (recovered chain).

### 4. ARM transitions and the open end

Each of the six B0 ARM events has a matching `EV` (10/11) within 10 ms and a
matching `STAT.Armed` transition within 0.5 s. After the last ARM-on at
793.709961 s, **no disarm appears in ARM, EV or STAT**. The final STAT at
1149.209922 s reports `Armed=1`, `isFlying=1`, `Stage=3`, `Crash=0`; the last
mode is 10 and the last MSG at 1149.309 s is a mission waypoint message. The
last complete record ends at offset 22515706 (TimeUS 1149.328219 s); last RAD
is at 1148.769580 s.

B1 by contrast records its final disarm in all three families (1892.974558 s)
and then continues logging for about 15 s, like B0's earlier disarms with
`LOG_DISARMED=0`.

Interpretation (DERIVED): B0's open interval is an **open recording end**. The
file stops while the aircraft is reported armed and flying. It is not a disarm
that was lost inside the file. The cause of the stop is not identifiable from
the file.

### 5. Separate field decoder (pymavlink 2.4.50)

`scripts/week05_corroboration_pymavlink.py` (source `a0a38d4`) recomputes DSF
residuals, `Dp`, GNSS fix count/steps/offset range, ARM, EV, STAT transitions
and the final STAT with pymavlink's `DFReader` field decoder. B0 and B1:
**all compared fields equal** (`pymavlink-crosscheck/`). pymavlink still uses
the same first-valid-header resynchronisation idea, so record boundaries are not
independent; field decoding and type dispatch are.

## Evidence classes

1. **Verified structural evidence** (re-executable from canonical bytes):
   block coverage, island locations, DSF residuals, `Dp=0`, GNSS offsets, ARM/EV/STAT
   records, final STAT values, PR56 outputs reproduced byte-identically.
2. **Derived inference:** in-place damage of four blocks; ~40 ms of missing
   records; `TimeUS` continuity; extreme clocks are false syncs in damaged blocks;
   open recording end rather than lost disarm.
3. **Unverified physical/time assumptions:** DSF relation is empirical; the
   512-byte unit is a reporting choice; GNSS offset includes receiver/logging
   latency (±35 ms); post-recovery records have no CRC and are not proven
   authentic; the cause and time of the physical disarm are unknown; RAD values
   are not RF-calibrated.
4. **Human scientific acceptance:** none. Nothing here selects Policy A or B.

## Questions for the owner and Student A (not decided here)

* Should a separately defined, reviewed status (for example
  "CORROBORATED_POST_RECOVERY") exist for records outside the damaged blocks,
  with these checks as its criteria? Until decided, taint stays as PR56 defines it.
* Should the B0 final interval be treated as right-censored at end of recording
  instead of "open ARM"? This changes the meaning of Policy B but does not approve it.
* Should the PR55/PR56 prefix boundary move to the block start (9586176) given
  the corrupted VIBE high word?

## Reproduction

```text
python -m unittest discover -s scripts -p "test_week05*.py" -v
python scripts/week05_recovery_corroboration.py --identity B0 --raw <read-only canonical B0>
python scripts/week05_recovery_corroboration.py --identity B1 --raw <read-only canonical B1>
```

Executed by Claude (AI) at source `4e0a65e`: Python 3.13.18, 73/73 tests OK;
at `a0a38d4` (adds the pymavlink cross-check): 75/75 OK.
MATLAB: **NOT RUN** (not available; the MATLAB suite does not execute these
Python diagnostics). See `execution.json` and `manifest.json`.

## Exact-head independent handoff — all PENDING

Review the final head of this draft PR; any later commit invalidates sign-off.

* **Student A:** read sections 1–4 and decide whether the DSF and GNSS arguments
  are physically sound for this firmware; write the open-end/right-censoring
  recommendation in your own words; check that no geometry or RF claim is made.
* **Student B:** rehash both originals independently; rerun the 75 tests and the
  commands; recompute DSF residuals and GNSS offsets with a separate method
  (for example pymavlink field decode) and record every difference.
* **Claude AI:** review any changes made after this commit at the exact head.
* **Owner:** decide the three questions above after independent evidence.
  Do not merge before the reviews and a written decision exist.
