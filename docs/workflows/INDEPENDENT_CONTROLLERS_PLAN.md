# CP-L1-002 A/C independent-controller plan

DESIGN ONLY. No motor interface or physical/policy PASS. Implement neither
controller into an actuator path until the mechanical evidence template is
completed and accepted. S1 convergence concerns output quadrature only.

Both controllers should consume timestamped ENU position/velocity, measured
unwrapped mount pose, calibrated yaw and a validated mechanical envelope.
Return a proposed trajectory plus explicit feasible/infeasible/invalid status;
a separate safety layer must own stops, cable twist, acceleration and watchdog.
Unknown limits must produce BLOCKED rather than silently selecting assumptions.

## A: horizontal-radius keyhole

Use rho=hypot(E,N), with independently chosen entry/exit radii and hysteresis.
Preserve signed geometry rather than dividing by rho or interpolating undefined
zenith azimuth. Entry latches an explicit unwrapped pan reference; exit selects
only envelope-feasible candidates. Define tie handling and reset semantics.
Radius alone cannot establish that a pan turn fits the available time or cable.

## C: predictive early turn

Use closest-approach time from timestamped relative position/velocity and a
bounded model, not a renamed elevation threshold. Compare both signed pan
paths against stops, cable budget and rate/acceleration-limited arrival time.
Trigger only with sufficient margin; infeasible predictions require explicit
hold/inhibit or fallback according to a human-approved hazard analysis.
Prediction uncertainty, stale GNSS and changing velocity must inhibit trust.

## Required fixture matrix before implementation acceptance

| Fixture | Required assertion |
|---|---|
| Exact zenith on/off output and command grids | No division by zero; undefined azimuth never converted to valid target |
| +/-1cm, 5m, 20m misses in both travel directions | Signed branch preserved; symmetric geometry checked without assuming equal twist |
| Radius boundary noise and repeated crossings | Hysteresis avoids chatter; deterministic latches/resets |
| +/-180 degree ties and 0/360 wrapping | Both candidates enumerated; documented tie choice only among feasible paths |
| Tight hard stop / cable budget | Infeasible status; never cyclic-wrap through stop |
| Zero/unknown/contradictory limits | BLOCKED; no candidate motor command |
| Rate/acceleration saturation and payload inertia | Bounded trajectory and braking guard; no instantaneous velocity reversal |
| Stale/out-of-order GNSS, dropped encoder, yaw mismatch | Explicit invalid/inhibit; watchdog transition tested |
| Matched A/C scenario and phases | Freeze trajectory, command stream, latency, initial pose and RF; retain all phase/link metrics |
| Output refinement | Run S1 per-case finest-pair gate for each new controller, separately from model-factor sensitivity |

These are planned fixtures, not executed tests. Do not call A/C independent
implementations until their distinct state machines and unit fixtures exist.
