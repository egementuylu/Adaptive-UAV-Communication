# W8-TRACKER-PLAY-V1 - predeclared synthetic comparison

Codex AI, 2026-11-09. Frozen before implementation/scoring. ASSUMED inputs;
no hardware identification, controller tuning or CP-L1-002 policy approval.
Scalar contract remains W8-SCALAR-PLAY-V1 in WEEK08_RESEARCH.md.

Order: timestamped command transport -> held command -> existing finite-rate
motor motion and motor tilt clamp -> independent scalar play per axis ->
output mount pose -> separate telemetry/video gain and RF accounting.
Motor pan is continuous/unwrapped; shortest cyclic target delta in [-180,180)
uses the existing -180 tie. Keyhole holds MOTOR pan, preserving prior policy.
Play state persists across every arrival/output segment. Projection at an
endpoint is exact for the monotone motor segment between held-command events;
subdividing that segment must not alter common-time output. No output hard
stop, spring, acceleration, cable wrap or physical backlash accuracy is implied.
Tilt motor stays within existing limits; output starts within limits and stays
in the convex hull of its previous value and bounded motor motion.

Optional trackerSpec.backlash has panHalfWidth_deg, tiltHalfWidth_deg,
initialOutputPanUnwrapped_deg and initialOutputTilt_deg, all explicit finite
double scalars. Widths nonnegative; initial motor/output separation must be
within each half-width. initialPan_deg supplies unwrapped motor pan; the old
wrapped motor pan API remains. Nonzero/zero play is allowed only with SLEW;
IDEAL remains the existing instantaneous LOS baseline and rejects backlash.
Omitting backlash preserves the existing output schema and behavior. Supplying
it adds motor/output unwrapped diagnostics; pan_deg/tilt_deg become output pose.

Frozen experiment: output times 0:0.1:8 s and independent commands at
[0,1,2,3,4,6] s; range1000m; initial motor/output [350,10]deg;
rates [20,15]deg/s; tilt limits [-80,80]deg; keyhole85deg; latency0.25s.
LOS at output timestamps is linear interpolation of UNWRAPPED command azimuth
and elevation (hold last outside support). Four trajectories:

| ID | Unwrapped azimuth [deg] | Elevation [deg] |
| --- | --- | --- |
| wrap_reversal | 350,370,390,360,340,380 | 10,20,30,10,-10,20 |
| tilt_stops | 350,355,360,365,350,340 | 10,90,-90,90,-90,0 |
| keyhole | 350,370,550,530,370,350 | 10,86,90,86,30,10 |
| fractional_arrival | 350,355,330,375,345,365 | 10,12,8,25,-5,15 |

Compare IDEAL, delayed finite-rate SLEW, and identical SLEW with play half-width
[2,1]deg. Separate width0 equivalence and output grids0.1/0.05s at common times.
Export every timestamp/link (4x3x81x2=1944 rows), motor/output state, command age,
LOS/range, pose vector angular error, link gain/attenuation/pathloss/rxPower.
Telemetry/video patterns: peak10/12dBi, HPBW30/20deg both axes, cap30dB,
local yaw0/5deg, local elevation0deg. RF900MHz/5.735GHz, tx20dBm,
other gains/feed/other losses0. All ASSUMED, no receiver threshold.

Scalar export: frozen integer hand sequence plus decreasing mirror, repeats,
fractional boundaries, large jump and width0; every transition retained.
Negative inputs (negative width, NaN/Inf/complex/vector, inconsistent initial
state) must reject in tests, never be filtered into successful rows.
Separate standard-library Python arithmetic checks the frozen inputs, scalar
and integrated states, full row identities/schema, link calculations and
admission flags. Tolerance1e-9 state/dB,1e-7deg vector separation; computational
only. Tests challenge tampering, duplicate/missing rows, forged admission,
extra headers/cells and nonfinite outputs. Full clean-source MATLAB and Python
suites, repeat CSV bytes and source hashes precede a completion disposition.
Student review optional/NOT DONE where absent; owner closure separate.
