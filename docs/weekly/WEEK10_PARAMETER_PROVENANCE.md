# Week7 through Week10 synthetic parameter provenance

2026-11-10 post-review index,not a parameter change or hardware validation.
PARAMETER_REGISTRY P-055..P-102 adds48 selected runtime/model assumption rows
for per-link antenna patterns,tracker rates/limits/backlash/initial pose,
Kalman q/R/P0/prior/tolerances and LQE range/weights/tau/age/threshold/dwell.
Every row is ASSUMED with status TO_BE_VERIFIED;exact config JSON pointer or
experiment source is retained in notes. SOURCE_REGISTRY adds internal frozen
source records with committed-blob size/SHA256;not invented external citations.
Existing P-001..P-054 and existing source records are byte-preserved.

Week7/8 use the same30/30deg telemetry and20/20deg video synthetic patterns
later expressed in Week9 JSON. Their10/12dBi peak gains,30dB cap and0/5deg
azimuth offsets are independent assumed fixtures,NOT substitutes for the Yagi
datasheet values P-016/P-017 (60/50deg). Neither those real product values nor
hardware calibration status is changed by indexing the experimental values.
Week8 initial motor/output pose350/10 differs from Week9's80/5;separate rows
record that difference. Shared20/15deg/s rates,2/1deg play and0.25s latency are
synthetic assumptions,not measured actuator specifications.

Registry indexing does not authorize replacing observed values,raw-RSSI
decoding,counter aggregation,fitting or LQE-to-capacity conversion. Additional
fixture clocks/trajectory arrays remain explicitly documented in frozen designs;
this index is not a claim that every literal in every fixture is a physical
registry parameter. Existing evidence/historical hashes are never rewritten.
