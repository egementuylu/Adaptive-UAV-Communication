# Shared tracker L1 synthetic model — technical contract

Created 2026-11-06. Status: DRAFT / REVIEW NEEDED / MATLAB NOT RUN.

## Data flow and boundaries

Synthetic WGS84 GCS/UAV coordinates (ellipsoidal height) are converted
by the existing Week 2 geometry library to GCS-to-UAV azimuth, elevation
and slant range. A **single** pan/tilt mount supplies orientation to two
independent receive antenna pattern approximations. Each receives a
separate ideal free-space link budget.

    GCS + UAV WGS84 -> ECEF -> ENU -> Az/El/Range
                                         |
                                 COMMON PAN/TILT
                                /               \
                       ~900 MHz gain         ~5 GHz gain
                            |                     |
                    telemetry RF budget     video RF budget

The safety RC link at 2.4 GHz is independent and NOT simulated.
No RF capacity pooling. No direct actuator commands.

## Model interfaces and units

- advanceCommonTracker(state,target,spec,dt_s): degrees and seconds.
- assumedDirectionalGain(pan,tilt,LOSaz,LOSel,pattern): gain in dBi;
  attenuation in dB, angular errors in degrees.
- simulateCommonTrackerLinks(t,LOSaz,LOSel,range,tracker,tele,video):
  REQUIRED Nx1 column-vector time series; seconds/metres/degrees.
  Returns tracker pan/tilt, geometry-valid flag, command age and TWO
  independent predicted receive powers, path losses and margins.

Unknown receiver threshold means marginAvailable=false and NaN margin.
Missing feed losses and gains must not silently be treated as zero;
all example zeros are explicitly ASSUMED ideal reference inputs.

## Tracker dynamics

- IDEAL: instantaneous LOS reference, bounded by mechanical tilt limits.
- SLEW: independently rate-limited pan/tilt, explicit limits and start
  angles; no acceleration, inertia, backlash or controller overshoot.
- Pan is cyclic, shortest path in [-180,180) degrees. Exactly 180deg
  takes the negative path. No hardware cable wrap/pan hard stop model.
- On interval [t(k-1),t(k)], SLEW follows the most recent valid command
  at or before t(k-1)-commandLatency_s. If unavailable it holds its pose.
  Thus even latency zero has one sample of update lag. This is a discrete
  sample-and-hold abstraction, NOT exact asynchronous transport latency.
- Invalid LOS/range samples produce NaN RF outputs, with explicit
  geometryValid=false; no forced azimuth 0 at undefined zenith.
- Mechanical safety limits are not complete. Physical use requires
  servo calibration, cable handling, hard stops and fail-safe review.

## Synthetic antenna model

For each frequency-specific pattern provided explicitly:

    azErr_deg = wrap180(LOSaz - (pan + azOffset_deg))
    elErr_deg = LOSel - (tilt + elOffset_deg)
    A_dB = min(maxAtten_dB, 12*(azErr/BWaz)^2 + 12*(elErr/BWel)^2)
    G_rx_dBi = peakGain_dBi - A_dB

The separable quadratic pattern is an ASSUMED approximation; it gives
about 3dB at +/- half the assumed half-power beamwidth on one axis.
It does not represent measured 3D Yagi or LiteBeam patterns. It is
especially unreliable near zenith and ignores polarization and UAV
transmitter antenna orientation.

## Scientific status and reproducibility

The RF budget is ideal ITU-R P.525-5 free space only. No obstruction,
fading, interference, physical sensitivity, measured antenna pattern,
hardware acceptance, prediction, Kalman, LQE or video QoE yet.

Historical B0/B1 RFD868x DataFlash logs are distinct from a proposed
RFD900x system. Raw RSSI is not dBm. RxErrors is not PLR. Unresolved
log parser/time anomalies are not corrected by this simulator.

Synthetic baseline: compare IDEAL and SLEW with identical trajectories
while recording pointing attenuation and independent link received power.
No measured performance claims, no causal B0/B1 TX-power conclusion.

Run from repo root in MATLAB:

    startupProject
    r1=runtests('tests/unit/test_rf_baseline.m');
    r2=runtests('tests/integration/test_geo_rf_slice.m');
    r3=runtests('tests/unit/test_shared_tracker.m');
    r4=runtests('tests/integration/test_shared_tracker_links.m');
    assertSuccess(r1);assertSuccess(r2);assertSuccess(r3);assertSuccess(r4);
    run('experiments/demo_shared_tracker_l1.m')

This assistant has NOT executed MATLAB. Version, commands, actual test
results, peer review and model-freeze/flight acceptance must be recorded
before PASS. Source authoring is not evidence of execution.
