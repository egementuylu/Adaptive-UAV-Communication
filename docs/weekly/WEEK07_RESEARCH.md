# Week 7 predeclared synthetic orientation experiment

Design ID: W7-STATIC-ORIENTATION-V1. Current status: EXECUTED, design unchanged.
Results and numerical correction: WEEK07_EXPERIMENT_REPORT.md.
Authored by Codex AI, 2026-11-09. No external source or hardware parameter is
newly verified here; the starting equations are the existing implementation
and architecture contract listed in [implementation](WEEK07_IMPLEMENTATION.md).

## Frozen first sweep

All numerical inputs below are ASSUMED synthetic design values. They are
neither manufacturer specifications nor estimated UAV parameters. Generate
the full Cartesian product, without post-result case selection:

- Mount pan: 0, 90, 359 degrees; tilt: 0, 60, 85 degrees.
- LOS azimuth relative to pan: -30, -15, 0, 15, 30 degrees;
  LOS elevation equals mount tilt for this sweep (45 poses per link).
- Two additional exact vertical cases per link: mount/LOS elevation +90
  and -90 degrees, pan 0 degrees, LOS azimuth NaN.
- Telemetry label: peak 10 dBi, az/el full widths 30/30 degrees,
  attenuation cap 30 dB, local az/el offsets 0/0 degrees.
- Video label: peak 12 dBi, az/el full widths 20/20 degrees,
  attenuation cap 30 dB, local az/el offsets 5/0 degrees.

These labels do not specify a carrier, actual antenna or applicability to
RFD868x, RFD900x or a physical video radio. Total 47 poses and 94 link rows.
One pose is shared between both patterns; each link keeps its own outputs.
The two extra vertical cases are diagnostics, not a new keyhole strategy.

## Predeclared oracles and acceptance

For the zero-offset telemetry fixture at zero tilt: 0 degree error ->
10 dBi gain / 0 dB loss; +/-15 degree error -> 7 dBi / 3 dB.
For video at zero pan/tilt and LOS azimuth 0 degrees: local error -5 degrees,
loss 12*(5/20)^2 = 0.75 dB, gain 11.25 dBi. At tilt 60 degrees and global
azimuth difference 30 degrees, separation is
acosd(0.75 + 0.25*cosd(30)); do not substitute global azimuth error for local
error. Exact vertical zero-offset telemetry has zero loss at either pole.
Use absolute numerical tolerances 1e-9 dB/degrees for these analytical
oracles, allowing 1e-7 degrees for inverse-trig endpoint separation. These
are computational tolerances, not physical accuracy budgets.

Repeat export twice from clean source; normalized numerical CSV bytes must
match. Audit all 94 rows, explicit link/pose IDs, finiteness except declared
vertical azimuth NaN, units, cap bounds, source/design identity and schema.
Challenge duplicate/missing rows, link substitution and altered parameters.
No measured data, optimization, model winner or empirical pass threshold.

## Scientific carry-forward tasks

Student A may collect exact antenna model/band, full pattern/reference-plane
information and mounting evidence; Student B may assess source applicability,
angular support and uncertainty. Participation/review is optional and NOT DONE
where absent. No source is promoted to DATASHEET/LITERATURE without reading
and registering it. Missing geometry, roll, polarization, hardware patterns,
calibrated response and measured split adequacy remain explicit. Any future
extension beyond this frozen experiment gets a new design version first.
