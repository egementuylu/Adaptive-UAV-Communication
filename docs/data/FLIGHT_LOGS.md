# Canonical Flight Logs

This document defines the canonical measured telemetry datasets used by the project.

The raw `.BIN` files are intentionally excluded from Git. Their identity is verified using filename, byte size and SHA-256 hash.

---

## B0 - 00000030.BIN

### Identification

- File: `00000030.BIN`
- Local path: `data/raw/flight_logs/clean_rf/00000030.BIN`
- System: **RFD868x**
- Dataset role: controlled / relatively clean RF baseline
- Provenance: **MEASURED**
- Git status: local only / ignored
- File size: **22,515,712 bytes**
- SHA-256:

`8B51525E6BFA1658176F1A3FAA3B1D89476D9F2494BA6604AC32A8167DB38DAB`

### Recorded configuration

- Team-recorded TX power setting: **10**
- Provenance of TX power setting: **USER_RECORDED**

Important:

Student B confirmed from firsthand RFD Tools configuration that the team-recorded RFD868x TXPOWER setting for this flight was `10 dBm`. The RFDesign Point-to-Point/SiK Firmware User Manual v1.4 defines S4 TXPOWER in dBm (SRC-024, Section 4.2, Table 4-3, printed p. 11). This is a user-recorded setting, not a value independently extracted from the raw `.BIN` log or a measurement of actual RF output power; see P-007. The exact historical modem variant and firmware remain `TO_BE_VERIFIED`.

Owner-supplied 2026-11-08 (USER_RECORDED, Student B cross-check PENDING): RFD Tools screenshot SRC-026 shows ground SiK 3.56 / air SiK 3.57 on RFD868x2, 867.5–868.0 MHz, 1 channel, air speed 200, "RSSI in dBm" off; see [RFD868X_FIELD_CONFIGURATION.md](RFD868X_FIELD_CONFIGURATION.md) and P-035…P-045.

### Intended use

This dataset is the canonical relatively clean RF reference used for:

- telemetry baseline characterization,
- RFD868x link-metric analysis,
- comparison with the competition RF environment,
- later channel-model calibration where technically justified.

---

## B1 - 00000143.BIN

### Identification

- File: `00000143.BIN`
- Local path: `data/raw/flight_logs/competition/00000143.BIN`
- System: **RFD868x**
- Dataset role: competition RF baseline
- Environment: dense competition RF environment
- Provenance: **MEASURED**
- Git status: local only / ignored
- File size: **43,298,816 bytes**
- SHA-256:

`367B968691DE9653E12844C85FCE536F0FBE3002DD6F1697EE3458D97F3E76EE`

### Recorded configuration

- Team-recorded TX power setting: **30**
- Provenance of TX power setting: **USER_RECORDED**

Important:

Student B confirmed from firsthand RFD Tools configuration that the team-recorded RFD868x TXPOWER setting for this flight was `30 dBm`. The RFDesign Point-to-Point/SiK Firmware User Manual v1.4 defines S4 TXPOWER in dBm (SRC-024, Section 4.2, Table 4-3, printed p. 11). This is a user-recorded setting, not a value independently extracted from the raw `.BIN` log or a measurement of actual RF output power; see P-008. The exact historical modem variant and firmware remain `TO_BE_VERIFIED`.

Owner statement 2026-11-08 (USER_RECORDED, no screenshot, Student B cross-check PENDING): both radios on SiK 3.57, band 868.5–869.0 MHz, TX power 30; other modem settings not stated; see [RFD868X_FIELD_CONFIGURATION.md](RFD868X_FIELD_CONFIGURATION.md) and P-046…P-048.

### Intended use

This dataset is the canonical competition reference used for:

- RF/link-metric characterization under competition conditions,
- comparison with B0,
- interference/noise/error-event investigation,
- telemetry continuity investigation,
- later model calibration and validation.

---

## S1 - 00000141.BIN (secondary, not canonical)

### Identification

- File: `00000141.BIN`
- Local path: `data/raw/flight_logs/secondary/00000141.BIN`
- Source registry: `SRC-019`
- System: **TO_BE_VERIFIED** (assumed RFD868x-era competition log; not yet confirmed)
- Dataset role: secondary competition sample (Week 1 handoff priority P2)
- Provenance: **MEASURED**
- Git status: local only / ignored
- File size: **27,664,384 bytes**
- SHA-256:

`BD9D43A1EBC6EDA96D38F71D7D21C36DE01FE5E2269C3666B7070359D4594B5A`

### Recorded configuration

- TX power setting: **UNKNOWN** — not yet recorded by the team.

### Intended use

Additional validation / context only, after the canonical B0/B1 pair analysis is working. It must not replace B0 or B1 in any baseline comparison.

---

## Data-integrity rule

Before any major analysis, verify the local files using:

```powershell
Get-FileHash .\data\raw\flight_logs\clean_rf\00000030.BIN -Algorithm SHA256
Get-FileHash .\data\raw\flight_logs\competition\00000143.BIN -Algorithm SHA256
Get-FileHash .\data\raw\flight_logs\secondary\00000141.BIN -Algorithm SHA256
```

If either SHA-256 value differs from the values stored in this document, stop the analysis and investigate the dataset before continuing.

---

## Interpretation rules

1. These files contain **RFD868x** measurements.
2. They are **not** RFD900x measurements.
3. RFD900x results remain simulated / datasheet-based until real RFD900x tests exist.
4. A higher raw RSSI value alone does not prove that one flight had a better communication link.
5. TX power setting, geometry, distance, interference, traffic load and environment must be considered together.
6. `RAD.Noise` must not be labelled as a calibrated dBm noise floor until the encoding for the exact modem/firmware is verified.
7. `RAD` logging frequency must not be used as proof of the competition-server telemetry update frequency.
8. Raw `.BIN` files are immutable. Analysis outputs belong under `data/processed/`, `results/` or `figures/`.
