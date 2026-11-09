# Week 7 implementation inventory and next increment

Current status: static sweep/export and separate Python arithmetic audit implemented
and executed. See WEEK07_EXPERIMENT_REPORT.md. Startup inventory below is retained;
its next-task description is now implemented by that report's increment.
Author: Codex AI, 2026-11-09. Inspected tree: `36b86502ac15811440512f5a441180d09dd80625`,
the tree of Communication main `350c7ec` and local source `619dea5`.

| Existing component | Reuse and limit |
| --- | --- |
| `src/antenna/assumedDirectionalGain.m` | Scalar 3D ENU gain; local yaw then elevation offset; capped separable quadratic loss; ASSUMED, no polarization or measured pattern |
| `src/tracker/simulateCommonTrackerLinks.m` | One shared pose, separate telemetry/video patterns and RF budgets; retain interface, avoid new dynamics here |
| `tests/unit/test_shared_tracker.m` | Boresight/half-width, cap/invalid width, wrap, high elevation, zenith and local offset regressions already exist |
| `tests/integration/test_shared_tracker_links.m` | Distinct boresights on shared pose, independent frequencies, invalid geometry, latency and exact zenith coverage |
| `docs/architecture/SHARED_TRACKER_L1_CONTRACT.md` | Historical 3D orientation derivation and limits; its dated pending labels are not current Week7 gate results |

## Coordinate and parameter contract

ENU vectors are [East, North, Up]; azimuth clockwise from North, elevation
positive upward; angle inputs/outputs in degrees. Mount forward f and right r
define local up v = r cross f. Apply azOffset about local up, then elOffset
toward local up; this is not addition of global azimuth/elevation. Loss uses
local atan2/asin errors and a dB cap; angular separation is separately
reported. See function documentation for exact expressions.

Required pattern fields: peakGain_dBi, beamwidthAz_deg, beamwidthEl_deg,
maxAtten_dB, azOffset_deg, elOffset_deg. Width is full half-power beamwidth:
with the other local error zero and no cap clipping, half the width gives
3 dB attenuation. NaN LOS azimuth is accepted only at exact +/-90 degree
elevation; it does not mean missing direction elsewhere. This contract does
not introduce roll, polarization, a full sphere measured-pattern table or
physical rear-lobe fidelity. These limitations must accompany every sweep.

## Next implementation task W7-3

Add one MATLAB static sweep/export that calls the existing gain function,
using [the predeclared design](WEEK07_RESEARCH.md). Record source SHA, design
identity, ASSUMED parameters, per-link inputs and DERIVED outputs. Use a new
external output directory; fail on an existing destination. No fitting,
holdout selection, RF response decoding, Studio pin update or tracker control
change is part of that task. Add a source/output identity guard and explicit
test coverage for row loss or link mixing before calling the export accepted.
