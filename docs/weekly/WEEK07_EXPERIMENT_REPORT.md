# Week 7 first static orientation experiment

Status: implementation/experiment PASS; Week7 ACTIVE / PENDING, not closed.
Author: Codex AI, 2026-11-09; separate Python arithmetic by the same AI author,
not independent human review. Design W7-STATIC-ORIENTATION-V1 unchanged.

`experiments/week07StaticOrientation.m` evaluates the declared 47 shared poses
for two distinct patterns (94 rows). `scripts/export_week07_orientation.m`
requires clean tracked source, checks resolved implementation paths, refuses
inside-checkout/existing destinations and uses exclusive output-directory
creation. Source SHA, environment, design and provenance accompany CSV output.
The Python auditor checks all input poses/IDs/links and every derived column
against separate mount-frame arithmetic; metadata source format is validated,
not cryptographically authenticated. Evidence/source hashes provide traceability.

## Actual results

- Clean tested MATLAB source `3e036b5afd6e2bb8e530f0a6120188eccc8e998a`, tree
  `afeb72c536ccbfca83b15b573e1661a3598bd606`: R2026a Update5 PCWIN64,
  144 passed, zero failed/incomplete, exit0. Full existing suite plus two new
  integration tests. Two exports completed from this clean source, exit0.
- Repeated numerical CSV bytes identical, original SHA256
  `3c47dc8bb8ac9e7d4f3ddac90e6ed890704ddfffa7f98c9e88e89f0233331ff3`.
  Archived CSV normalizes LF; manifest records archived bytes separately.
- Python3.11.1: 163 passed, exit0; includes eight audit tests using the actual
  MATLAB archive, challenging missing/duplicate rows, link substitution,
  altered geometry/gain, nonfinite outputs and forged admission flags.
  These Python-only test/evidence additions followed the MATLAB source;
  no MATLAB/config function changed afterward.
- Oracle examples: telemetry boresight 10dBi/0dB, +/-15deg horizontal error
  7dBi/3dB; video LOS on mechanical axis 11.25dBi/0.75dB. Exact vertical
  telemetry zero loss. All 94 rows pass the declared arithmetic tolerances.

## Numerical finding and correction

Initial source `ce216904c11e7c48ccbfbe3659d3b29c2a3a6e1e` passed144 MATLAB
tests and exported identical repeats, but the Python endpoint comparison
found 8.54e-7 degree apparent boresight separation from acos roundoff.
Corrected `assumedDirectionalGain` to atan2(norm(cross(LOS,boresight)),dot(...)).
This stabilizes separation at parallel/antiparallel limits without changing
gain/attenuation. Full MATLAB suite and both exports were rerun after the fix;
the tolerance was not widened to hide the failure. Initial failed arithmetic
comparison is not reported as a PASS. No hardware accuracy claim follows.

## Commands and evidence

From clean source: `addpath('scripts'); run_week06_validation('NEW_EXTERNAL_OUTPUT')`,
then `export_week07_orientation('NEW_EXTERNAL_A')` and a second new directory.
Python: `python -B scripts/week07_orientation_audit.py EXPORT_DIRECTORY` and
`python -B -m unittest discover -s scripts -p 'test_*.py' -v`.
Evidence: `evidence/week07-orientation-20261109/` includes full CSV, metadata,
test rows, sanitized logs, source/execution manifest. Historical runner's
Week6 ACTIVE/PENDING banner is not the Week7 gate authority.

No common-pointing optimizer, polarization/roll model or measured antenna
pattern was added. Shared zero-offset mechanical pointing remains a baseline.
Studio pin unchanged; hardware, raw BIN rerun, measured fit and Studio GUI
NOT RUN. fittingAuthorized=false, admitted measurements0, CP-L1-002 OPEN.
Next: assess remaining synthetic exit coverage and separately record owner
Week7 disposition; any hardware pattern admission or control policy needs its
own evidence. Optional human review is NOT DONE where absent.
