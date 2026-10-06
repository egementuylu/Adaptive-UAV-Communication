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