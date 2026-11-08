# Common Time-Series Schema

The integrated digital twin uses one common logical time-series schema across telemetry, tracker, RF and video modules.

Not every field must exist in every experiment. Unavailable values remain `NaN` / `unavailable`; values must not be fabricated.

```text
timestamp
scenario_id

lat
lon
alt

VN
VE
VU

distance_2d
distance_3d

azimuth
elevation
LOS_angular_rate

position_age

tracker_cmd_az
tracker_cmd_el

pointing_error_900
pointing_error_5g

rssi_raw
rssi_decoded
remote_rssi_raw
remote_rssi_decoded

noise_raw
noise_decoded
remote_noise_raw
remote_noise_decoded

rxerrors
delta_rxerrors
fixed
delta_fixed
txbuf

LQE_T
LQE_V

video_target_bitrate
video_actual_bitrate

goodput
packet_loss
latency
jitter

PSNR
SSIM
VMAF

model_version
provenance
```

## Semantics

Raw, decoded and derived quantities must remain distinguishable.

For decoded radio values, the decode method/source, radio model and firmware should be recorded in experiment metadata or companion columns when applicable.

Cumulative counters such as `rxerrors` and `fixed` are not instantaneous error rates. Rate features must use reset-aware interval differences with an explicit time interval.

`position_age` is the age of the most recently usable position sample at the consumer, not merely the configured GNSS or MAVLink update period.

The exact active subset, units and provenance are defined by each week's model and experiment record. This schema is a stable integration target; it does not authorize future-week implementation.
## Week 3 read-only DataFlash/RAD mapping (provisional)

This mapping documents user-console observations, not an implemented importer or a frozen model. See [WEEK03_RESEARCH.md](../weekly/WEEK03_RESEARCH.md) for segment definitions, QA and unresolved units.

| DataFlash RAD | Logical field | Interpretation |
|---|---|---|
| TimeUS | timestamp | DERIVED seconds = TimeUS / 1e6; local log time, not UTC; origin TO_BE_VERIFIED |
| RSSI / RemRSSI | rssi_raw / remote_rssi_raw | raw values; no calibrated conversion |
| Noise / RemNoise | noise_raw / remote_noise_raw | raw values; no calibrated conversion |
| RxErrors / Fixed | rxerrors / fixed | preserve raw counters; semantics and reset/wrap handling need verification |
| TxBuf | txbuf | raw; reported FMTU specifies no unit |

Keep decoded radio fields unavailable until an exact modem/firmware conversion is source-verified. Packet loss, latency, jitter, goodput and LQE remain unavailable from these observations. No Fixed distribution or interval feature was established here.

Record dataset identity/hash, historical RFD868x configuration, autopilot and modem firmware separately, segment identifier, original record index/byte offset, time basis, evidence channel and QA flags in companion metadata. Proposed flags are `PARSE_ANOMALY_WINDOW` and `SUSPECT_RADIO_STATUS`; they are not new measured radio fields. Preserve raw values and any inclusion decision separately.

## v0.1 RAD export (ACTIVE since 2026-11-08, owner decision)

`scripts/week05_normalized_export.py` implements the v0.1 row format
(`schema_version = adaptive-uav-common-timeseries/0.1`) for RAD records: one row
per RAD, preceding GPS attached, raw radio values, decoded values unavailable,
reset-aware counter deltas, QA flags, `eligibility=NOT_EVALUATED`. See
[WEEK05_NORMALIZED_EXPORT.md](../weekly/WEEK05_NORMALIZED_EXPORT.md).

Activated by owner decision
([OWNER_DECISION_20261108_B0_RECOVERY_SCHEMA.md](../reviews/OWNER_DECISION_20261108_B0_RECOVERY_SCHEMA.md))
before Student A/B review; those reviews remain PENDING. ACTIVE fixes the column
contract, the empty-cell convention and the flag vocabulary. It does not make any
row eligible, does not decode radio fields and does not approve a GPS-age
threshold, mask or fitting. Changes to columns or flag meanings need a new
schema version.
