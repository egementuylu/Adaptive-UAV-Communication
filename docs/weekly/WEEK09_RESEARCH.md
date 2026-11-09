# Week9 research and causal timing contract

Status: design contract. Codex AI, 2026-11-09. Baseline execution/replay is
recorded separately; Kalman component now executed per
[component report](WEEK09_KALMAN_REPORT.md); full frozen comparison now executed
per [comparison report](WEEK09_COMPARISON_REPORT.md). Inputs ASSUMED and outputs
DERIVED; no measured GNSS parameters. The original candidate discussion below
is superseded for numerical/API choices by [Kalman design](WEEK09_KALMAN_DESIGN.md)
and [comparison design](WEEK09_COMPARISON_DESIGN.md).

## Clock and information contract

Use one monotonic simulation clock in seconds and local ENU [E,N,U] metres.
Observation z_i is sampled at measurementTime_i and becomes available only at
arrivalTime_i >= measurementTime_i. Select only observations with
arrivalTime_i <= decisionTime. An equality is available on that instant.
positionAge = decisionTime - measurementTime_latestUsed, never the arrival
timestamp. No prediction method may consume future samples, future truth or
a later-arriving sample when reconstructing past decisions.

First slice accepts strictly increasing measurement AND arrival times, finite
nonnegative timestamps and finite3D observations. Reject duplicates/out-of-order
streams explicitly; do not silently sort or introduce an unreviewed delayed-state
filter. Gaps/dropouts are modeled by missing observations; stale age grows.
Before any observation is available, mark prediction unavailable; no zero-pose
or future sample substitution. With one observation, CV falls back to the
no-prediction estimate and records initialization status.

No-prediction holds the last AVAILABLE observation.
CV uses the last two AVAILABLE observations:
v=(z_i-z_j)/(measurementTime_i-measurementTime_j) [m/s],
pHat(t)=z_i+v*(t-measurementTime_i).
Velocity must not divide by arrival-time difference. Observation noise makes
this baseline noisy; report that result rather than hide or retune it.

Separate tracker command generation time from the timestamp of the position
sample used. Existing commandAge_s is outputTime-commandTime, not positionAge.
Do not relabel it. First benchmark predicts to command DECISION time, not
future actuation; existing commandLatency_s is then applied once by the tracker.
Any later look-ahead compensation needs an explicit separate design.

## Kalman candidate after baseline

State x=[E,N,U,vE,vN,vU]' with position units m and velocity m/s.
For elapsed measurement time dt:
F=[I,dt*I;0,I], H=[I,0].
Use a continuous-white-acceleration spectral-density convention:
Q=q*[dt^3/3*I,dt^2/2*I;dt^2/2*I,dt*I],
q units m^2/s^3. Do not substitute the discrete piecewise-constant acceleration
dt^4/4 convention without a new design entry.
Measurement R units m^2; initial position/velocity covariance blocks carry
m^2 and m^2/s^2, cross blocks m^2/s. All ASSUMED.

Filter updates occur on measurement epochs, processed only after availability.
Decision-time prediction is read-only projection from latest corrected epoch;
do not repeatedly update the filter at output timestamps or double-count elapsed
time/covariance. Positive-definite R, nonnegative q, finite symmetric PSD P0
required; define rejection tolerance and covariance update before implementation.
Use linear solves, not explicit matrix inversion; justify any regularization.
Exact R=0 is outside the first API domain; noiseless observations can still
test behavior using an explicitly positive assumed R.

Historical startup TODO, now resolved by WEEK09_KALMAN_DESIGN: predeclare position/velocity prior and P0,
cold-start scoring and any warm-up before implementation. Never use true
initial velocity to privilege one method unless a separate oracle experiment.

## Preimplementation design checklist

Commit an experiment-design record with exact trajectory equations/time arrays,
observation errors or RNG algorithm/seed, delays/dropouts, Q/R/P0/prior,
geometry/tracker/link parameters, output and decision grids, row schema,
metrics/tolerances and hand oracle. No scoring before this record exists.
First deterministic cases: stationary, constant velocity, acceleration/maneuver,
irregular arrivals and dropout. Add near-keyhole only as diagnostic geometry;
CP-L1-002 policy remains OPEN. Zero range invalid; vertical azimuth unavailable.

Score all common decision timestamps, with unavailable/cold-start state retained.
Report 3D position RMSE/MAE/max, vector LOS separation, position age and
per-link gain/attenuation/Rx diagnostics. No threshold/outage/QoS claim without
admitted thresholds. Use identical truth/observations/delays for methods.
Do not mix actuator mode changes into predictor comparisons.

For Week9 metrics keyholeActive means LOS region. It is not actual delayed
actuator hold duration. IDEAL and SLEW keyhole semantics differ.
Shared-oracle assumptions must be explicit; independent arithmetic is not
physical accuracy or human review. Numerical constants and tolerances are now
frozen in the linked design; implementation and execution remain pending.

## Frozen hand case for the first causal baseline slice

ASSUMED truth p(t)=[1000+10*t,200,100] m ENU, static GCS at origin.
No observation error; measurement times [0,1,2]s, arrivals [0.25,1.25,2.25]s.
This is a hand oracle, not a scored experiment or new execution.

| Decision time s | Latest available measurement time s | Position age s | Held E m | CV E m |
| --- | --- | --- | --- | --- |
| 0.20 | none | unavailable | unavailable | unavailable |
| 0.25 | 0 | 0.25 | 1000 | 1000, cold-start fallback |
| 1.24 | 0 | 1.24 | 1000 | 1000, cold-start fallback |
| 1.25 | 1 | 0.25 | 1010 | 1012.5 |
| 1.40 | 1 | 0.40 | 1010 | 1014 |

N=200/U=100m for every valid estimate. Finite differences give10m/s East.
The sample at measurementTime2 must not influence any decision before2.25.
This concrete fixture freezes timing/equality/fallback expectations only;
it does not freeze the later noisy Kalman/tracker comparison or claim CV
performance with noisy GNSS.
