# Week8 first increment - scalar synthetic play contract

Current status: implemented and validated in the bounded synthetic scope;
see WEEK08_EXPERIMENT_REPORT.md. Codex AI, 2026-11-09.
Original predeclared contract below is retained; no post-scoring tuning.
Design ID: W8-SCALAR-PLAY-V1. This is an ASSUMED mathematical hysteresis
operator, not a cited hardware model or an empirical gear identification.
No new external source, manufacturer parameter or literature claim is made.

Let x_k be the unwrapped motor-side angle [degrees], y_(k-1) the previous
output-side angle [degrees], and b>=0 the half-width [degrees]:

    y_k = max(x_k - b, min(x_k + b, y_(k-1))).

Full backlash width is 2b. The update projects the previous output into the
interval [x_k-b,x_k+b]. No time derivative, rate/delay model or stiffness is
implied; x is already the motor response. Initialization supplies finite x0,
y0 explicitly and requires |x0-y0|<=b. Never reset y to x on each sample.
Finite real scalars only; negative/nonfinite width and inconsistent initial
states fail explicitly. Saturation/wrap semantics belong to later integration.

## Frozen scalar experiment and hand oracles

ASSUMED half-width b=2 degrees, initial x0=y0=0 degrees. Input sequence:

    x = [0,1,2,3,5,4,3,1,-1,-4,-4]
    y = [0,0,0,1,3,3,3,3,1,-2,-2]

Record each x, previous y, new y, b and sequence ID. Exact b=0 yields y=x
for every finite input. At boundaries y_previous=x+/-b, retain that endpoint.
For monotonic positive motion after engagement, output is x-b; reverse motion
must first traverse full width2b before output reverses. This is not a physical
settling-time claim. No random data or fitted parameters in this increment.

Check numerical oracle within 1e-12 degrees on this integer-valued fixture;
this is a computational tolerance, not hardware accuracy. Additional cases:
pure decreasing mirror; repeated samples; fractional boundary values; a large
step; b=0; negative width; NaN/Inf/complex/nonscalar inputs. Record rejects,
not silent filtering. Later integrated experiment gets a separate design ID.

This initial contract alone cannot complete Week8: rate/latency/play ordering,
pan unwrapping and stops, multi-axis trajectories and shared-link effects
remain explicit plan deliverables before synthetic closure.
