# Week05 implementation

Isolated comparePropagationCandidates(s,candidate) in src/rf consumes explicit
ASSUMED scenario structs and returns schemaVersion 1 comparison records with
scenario/candidate, DERIVED loss/delta, SYNTHETIC_UNCALIBRATED and modelApproval
PENDING. This internal record is not the Studio flight-series schema despite
sharing the integer version. No Studio connector or flight-series change.

The config manifest separates telemetry900 and video5735. No 2.4GHz RC, fitting,
receiver threshold, stochastic fade or unsupported ITU model implementation.
Invalid link/frequency/LOS/environment, impossible slant range, missing fields,
nonfinite values and below-reference extrapolation reject. Reference unit tests
cover decade scaling, exact anchor, n=2 reduction, and domain/provenance gates;
integration tests consume the real manifest and independently compare frequency
ratios. Existing scientific interfaces are unchanged.

Reproduce in a CLEAN checkout, output outside repo:
`matlab -batch "addpath('scripts');run_week05_validation('ABSOLUTE_NEW_OUTPUT')"`
The runner discovers all current tests recursively, records MATLAB release and
source SHA, requires no dirty/untracked files before/after, writes test-results.csv
and rejects failed/incomplete tests. It runs MATLAB only; no hardware operations.
See WEEK05_REVIEW.md and the evidence directory for actual run status.
