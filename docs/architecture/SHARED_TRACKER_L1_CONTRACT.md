# L1 shared tracker — correction contract (Claude review F-01/F-02/F-03)

Status: DRAFT; independent review and MATLAB execution PENDING.
Authoring: GPT-assisted response to Claude independent technical report,
6 November 2026. These are synthetic models, NOT measured RF models.

## Scope / architecture

WGS84 positions -> ECEF -> ENU -> GCS-to-UAV azimuth/elevation/range
-> common pan/tilt mount -> independent telemetry 900 MHz and video 5 GHz
antenna gain approximations -> independent free-space RF budgets.
2.4 GHz safety RC is entirely separate.

## F-01: antenna-local 3D pointing

The former model used the raw difference of global azimuth and elevation,
which over-penalized high-elevation tracking. New antenna model uses
orthonormal ENU axes from mount pan/tilt and rigid mount-local offsets:

    f=[sin(pan)cos(tilt),cos(pan)cos(tilt),sin(tilt)]
    r=[cos(pan),-sin(pan),0]
    v=cross(r,f)
    fYaw=cos(azOffset)*f + sin(azOffset)*r
    boresight=cos(elOffset)*fYaw + sin(elOffset)*v
    rA=cos(azOffset)*r - sin(azOffset)*f
    vA=-sin(elOffset)*fYaw + cos(elOffset)*v
    crossAz=atan2(dot(LOS,rA),dot(LOS,boresight))
    localEl=asin(dot(LOS,vA))
    loss_dB=min(maxAtten, 12*(crossAz/HPBWaz)^2 + 12*(localEl/HPBWel)^2)

All MATLAB angle functions use degrees. At 60deg elevation, 20deg
azimuth difference and HPBW=20deg, the assumed loss is ~2.978 dB,
versus the incorrect 12 dB from global azimuth subtraction. At 85deg
elevation this becomes approximately 0.090 dB. These are analytical
regression references, NOT hardware radiation pattern measurements.

The two independent antenna boresight offsets rotate with the shared
mount. The commanded pointing policy remains the ZERO-OFFSET central
mechanical axis; future optimization between competing antenna objectives
remains unresolved.

## F-02: event-time command latency

The simulator has an output time grid (Nx1 column arrays) and OPTIONAL
independent command-time stream in trackerSpec with ALL fields:

    commandTime_s, commandAz_deg, commandEl_deg

If these are absent, the output LOS samples also supply the command
stream, preserving the previous call form. A command arrives at its
source timestamp plus commandLatency_s. Within any output interval,
the integrator splits movement at arrival times, avoiding an extra
simulation step of unmodelled latency. Last valid arrived command is
held until a newer valid command is available.

The returned commandAge_s is the age of the most recent active source
command at each output timestamp; it is NOT necessarily the configured
latency, since source cadence and time alignment also matter. Infinity
as pan/tilt rate is permitted ONLY for the mathematical instantaneous
actuator limit (SLEW with zero latency matches IDEAL at output samples).
Finite-rate motion remains bounded and continuous.

## F-03: zenith/keyhole behavior

Exactly vertical LOS with NaN azimuth, elevation +/-90 degrees and
valid positive slant range remains geometryValid=true. The 3D gain
calculation uses the vertical unit vector, so no fake northern azimuth
is created. For absolute elevation >= required, explicitly ASSUMED
keyholeElevation_deg, the tracker holds current pan and commands tilt.
The Week 2 geometry functions have not been altered.

This is a numerical/synthetic simplification, NOT a physically
validated strategy for passing directly overhead. Mechanical stops,
wiring, actuator dynamics and actual keyhole planning are open.

## Inputs, provenance and limitations

- Pan cyclic [0,360), shortest route; no cable wrap or pan hard stop.
- Tilt degrees in [-90,90], rate limits in deg/s; independent axes.
- All time inputs in seconds, distance in metres, RF in Hz/dBm/dBi/dB.
- Invalid/zero range -> NaN RF power. At zenith only azimuth may be NaN.
- Unknown receiver sensitivity -> marginAvailable false, margin NaN.
- Demo values are ASSUMED in config/week04_tracker_synthetic_case.json.
- Historical B0/B1 RFD868x RAW fields are NOT RFD900x measurements.
- Beamwidths, gains, polarizations, offsets and power levels are NOT
  empirically verified for a chosen Yagi/LiteBeam variant.
- The RF channel is ideal free space; near-field validity, fading,
  blockage, body orientation, multi-path and site interference remain open.
- No failsafe for real motors; prototype MUST NOT command physical servos.
- No measured packet loss, LQE, Kalman, video bitrate or throughput model.
- Paper-quality performance claims require actual MATLAB reproduction,
  calibration/holdout evidence and independent human acceptance.

## Repro commands (MATLAB from repository root)

    startupProject
    a=runtests('tests/unit/test_rf_baseline.m');
    b=runtests('tests/integration/test_geo_rf_slice.m');
    c=runtests('tests/unit/test_shared_tracker.m');
    d=runtests('tests/integration/test_shared_tracker_links.m');
    assertSuccess(a);assertSuccess(b);assertSuccess(c);assertSuccess(d);
    run('experiments/demo_week04_l0.m');
    run('experiments/demo_shared_tracker_l1.m');

All MATLAB tests are NOT RUN in the assistant's environment.
Independent Python calculations are preliminary numerical cross-checks,
not MATLAB PASS or hardware validation.
## 2026-11-06 follow-up after Claude PR #26 re-review (R-01 to R-10)

This appendix supersedes conflicting earlier statements when discussing the
follow-up correction branch; source equations and core F-01/F-02/F-03
analytical fixes stay in force.

- **R-01:** exact zenith loss ~0 dB is only expected in an analytical
  tracker test where tiltMax_deg=90. If real/synthetic mechanics stop at
  tiltMax_deg=60, the zenith has 30deg elevation error and an assumed
  30deg HPBW produces 12 dB attenuation. Both cases are tested.
- **R-03:** keyholeElevation_deg must satisfy 0 < threshold < 90; using
  90deg risks tracking numerically unstable near-zenith azimuth.
- **R-04:** the demo now builds a distinct synthetic 5Hz command series
  from the same geodetic path, whereas display/output time steps are
  independent. Exact source cadence remains ASSUMED, not real UAV logs.
- **R-05:** the finite-rate event splitter is tested with command arrivals
  between output samples (source times 0,0.83,1.61s; latency 0.37s)
  across distinct output rates; independent expected pan/tilt checkpoints.
- **R-02:** the keyhole pan-hold policy is NOT solved. See
  [CP-L1-002](CHANGE_PROPOSAL_L1_002.md). For any trajectory that enters
  a keyhole, the synthetic demo suppresses comparative pointing metrics
  for the ENTIRE trajectory, while still allowing diagnostic plots.
  No safe real overhead-crossing policy or control command is claimed.
- **R-10:** registry contradictions are recorded in the JSON manifest
  with source IDs P-014 and P-017. Assumed figures remain nonhardware.
- **Actual MATLAB tests:** NOT RUN by assistant; independent rerun required.

