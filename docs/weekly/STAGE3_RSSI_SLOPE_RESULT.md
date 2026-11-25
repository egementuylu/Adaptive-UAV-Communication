# Stage 3: relative RSSI slope per RFD868x flight (CP TWIN 004)

2026-11-26. Design `S3-RSSI-SLOPE-V1` frozen and committed before any
RSSI-versus-distance value was computed
([config/stage3_rssi_slope_design.json](../../config/stage3_rssi_slope_design.json)).
One amendment, also before any result: two corrupt ATT records in B0's
damaged region (TimeUS about 1e17 and 2e18) stopped the fail-closed order
check, so ATT records outside the GPS time span are discarded. Scope by
owner decision 2026-11-26
([record](../reviews/OWNER_DECISION_20261126_TWIN_004.md)): relative fit
only, RFD868x only, output **FITTED (RFD868x)**, never transferred to the
RFD900x; RSSI→dBm stays NOT_ESTABLISHED; every other fitting stays blocked.
AI-authored (Claude); human review NOT RECORDED.

## Question

Inside one measured flight, how fast does the raw RSSI fall with
log-distance, and how much does it scatter around that line? This is the
first link between the twin and real data. It is a check of the
*structure* the twin assumes (a log-distance trend with scatter), not a
calibration of the twin.

## Method

| Step | Rule (class) |
|---|---|
| Data | B0 `00000030.BIN` (clean RF) and B1 `00000143.BIN` (competition), SHA-256 checked against SRC-001/002 (MEASURED) |
| Fields | `RAD.RSSI`: the air radio's RSSI (ground→air); `RAD.RemRSSI`: the ground radio's RSSI reported back (air→ground). Raw uint8, unit "-" |
| Station | first GPS 3D fix of the longest armed interval, the W13 rule (ASSUMED, the real position was not logged) |
| Distance | 3D slant range to the latest GPS fix at or before the RAD record (Week05 pairing) |
| Inclusion | longest armed interval; GPS 3D fix, age ≤ 0.5 s; range ≥ 50 m; RSSI, RemRSSI > 0; \|roll\| ≤ 15° (thresholds ASSUMED) |
| Model | y = a + s·x, x = 10·log10(d / 100 m), ordinary least squares, per flight and field |
| Uncertainty | moving-block bootstrap, blocks of 10 RAD records, 2000 resamples, seed 20261126, 95 % percentile interval |
| Sensitivity | no roll filter, \|roll\| ≤ 30°, range ≥ 150 m, OLS on 1 dB bin medians |

`s` is in raw RSSI units per dB of log-distance. Only if the modem scale
were 1.9 raw/dB (Si1000 SiK, LITERATURE, **not established** for this
modem) would n = −s / 1.9 be the path-loss exponent and σ / 1.9 the scatter
in dB. Those numbers are given below only as a marked conditional; the
offset is never used and no dBm value is produced.

Script: `scripts/stage3_rssi_slope.py` (read-only; writes no coordinates).
Tests: `scripts/test_stage3_rssi_slope.py` (hand-checked least squares,
residual σ, input checks, bootstrap determinism and coverage, bin medians,
every inclusion rule, the frozen narrow scope).

## Results

[evidence/stage3-rssi-slope-20261126](../../evidence/stage3-rssi-slope-20261126)
(source `3c72527`): `fit-results.json`, `binned.csv`, `rssi-slope.png`,
manifest. Registry P-195…P-198 (FITTED).

| Flight | Field | N | Range [m] | Slope s [raw/dB] (95 % CI) | σ [raw] | R² | *if 1.9 raw/dB: n, σ* |
|---|---|---|---|---|---|---|---|
| B0 | RSSI | 322 | 51–328 | −2.15 (−2.89, −0.74) | 7.92 | 0.19 | *1.13, 4.2 dB* |
| B0 | RemRSSI | 322 | 51–328 | −2.21 (−2.89, −0.96) | 8.54 | 0.17 | *1.16, 4.5 dB* |
| B1 | RSSI | 875 | 54–835 | −1.35 (−1.90, +0.66) | 7.20 | 0.08 | *0.71, 3.8 dB* |
| B1 | RemRSSI | 875 | 54–835 | −0.83 (−1.47, +1.52) | 8.23 | 0.03 | *0.44, 4.3 dB* |

Sensitivity of the slope [raw/dB], RSSI / RemRSSI:

| Variant | B0 | B1 |
|---|---|---|
| nominal (\|roll\| ≤ 15°) | −2.15 / −2.21 | −1.35 / −0.83 |
| no roll filter | −1.54 / −1.57 | −2.08 / −1.79 |
| \|roll\| ≤ 30° | −2.00 / −1.89 | −1.39 / −1.00 |
| range ≥ 150 m | −1.56 / −2.43 | −0.27 / +0.45 |
| 1 dB bin medians | −2.65 / −2.46 (R² 0.73 / 0.84) | −1.91 / −1.34 (R² 0.64 / 0.39) |

Noise check: the smallest RSSI − Noise in the selected samples is 27 raw
in B0 but −1 raw in B1, i.e. B1 reaches the noise reading at long range.

## Reading

1. **The sign is right, the trend is weak.** RSSI falls with distance in
   both flights and both directions, but distance explains only 3–19 % of
   the variance. The scatter (σ ≈ 7–8.5 raw) is as large as the whole
   trend over the flown range.
2. **The slope is not a stable property of these flights.** It changes
   with the roll filter and almost vanishes in B1 beyond 150 m (CI
   includes 0). B0 spans only 51–328 m (8 dB of log-distance). B1 is
   noise-limited at long range and its close-in points look saturated
   (about 206 raw). So no path-loss exponent can be claimed, even
   conditionally.
3. **What the conditional numbers would say.** At 1.9 raw/dB the slopes
   would be n ≈ 0.4–1.2, well below free space (2). That is the expected
   sign of confounders the design does not remove: with omni antennas at
   both ends the gain toward the UAV changes with elevation (low gain
   close-in, high overhead angle), and the airframe shadows the antenna
   when it turns. The scatter would be about 4 dB, at the top of the
   2–4 dB L-band range of Matolak & Sun and more than twice the
   Rician fading the twin uses at 915 MHz (K = 12 dB gives a fade standard
   deviation of about 1.6 dB). If the scale were confirmed, the twin's
   telemetry channel would be optimistic in its variability.
4. **Bin medians show the trend more clearly** (R² 0.39–0.84): averaging
   over fading recovers a steeper slope, so the weak per-sample fit is
   mostly short-term variation, not the absence of a distance effect.

## What this does not change

No twin parameter changes: the RFD900x link stays SIMULATED /
DATASHEET-BASED, and the slope, scatter and level of the RFD868x are not
transferred to it. Levels and slopes are not compared between flights
(measurement policy: cross-flight comparison NOT_ALLOWED); each flight is
read on its own.

## Next steps that would make this a calibration (not authorised now)

- Establish the RFD868x RSSI scale for the flown firmware: a bench test
  with a calibrated attenuator, or the vendor's formula for that firmware.
- Correct for the antenna pattern (elevation) before the fit, using the
  old system's antenna model.
- Fly a dedicated radial leg at constant height and heading over a wider
  range of distances.
