# Week8 scalar play and shared tracker experiment

Authoritative disposition, 2026-11-09: **CLOSED / PASS for bounded synthetic scope**.
Owner explicitly approved merging PR83/84 and closing synthetic Week8.
See [owner decision](../reviews/OWNER_DECISION_20261109_WEEK08_CLOSURE.md).
PR83 merge cf8e4cc; PR84 merge4863b20. Criteria1-5 are evidenced in the
completion packet; criterion6 is now APPROVED. Human review NOT DONE where
absent, optional. Measured fitting BLOCKED, admitted observations0,
CP-L1-002 OPEN; Studio pin unchanged and new compatibility NOT RUN.

## Historical pre-closure checkpoint (superseded by decision above)

2026-11-09. Codex AI authored MATLAB, Python arithmetic and this report.
Disposition: synthetic implementation and validation complete; READY FOR
OWNER DISPOSITION. Week8 remains ACTIVE / PENDING until separate owner closure.
Student A/B review NOT DONE, optional; separate arithmetic is not independent
human review. No new policy, hardware applicability or Studio pin approval.

## Frozen design and implementation

[Scalar contract](WEEK08_RESEARCH.md) W8-SCALAR-PLAY-V1 and
[integrated design](WEEK08_INTEGRATED_DESIGN.md) W8-TRACKER-PLAY-V1 precede
implementation/scoring. Local predeclaration commit013c59d was made before
implementation81be36e. Published source snapshot below contains the frozen
design and code together; those local development SHAs are not misrepresented
as GitHub ancestry. No design/parameter/tolerance changes after scoring.

initializeScalarPlay and advanceScalarPlay implement persistent projection
onto the motor-centered half-width interval. Existing simulator gains optional
backlash state; omitted field preserves baseline output schema and behavior.
Required fields/units and restrictions are in the design. initialPan_deg is
unwrapped motor position; output initial state is explicit and must be inside
the computed motor interval and tilt bounds. Play is applied after transport,
held-command motor rate limits and tilt clamp; RF uses OUTPUT pose. Pan wraps
only for output/RF, not hysteresis state. Existing -180 tie and motor-keyhole
hold policy are retained. Initial time is the first output timestamp, matching
the existing API; pre-start motor history is not inferred. IDEAL remains the
output-sampled LOS/keyhole baseline and rejects backlash specification.

49 scientific/source/design blob hashes and full numerical results are in
[execution metadata](../../evidence/week08-tracker-20261109/execution.json).
All inputs ASSUMED, outputs DERIVED; no estimated hardware half-width.

## Actual execution and repeatability

Clean tested GitHub source
[`0607ce187a341f60bc06a22729453e88c00dc7f0`](https://github.com/egementuylu/Adaptive-UAV-Communication/commit/0607ce187a341f60bc06a22729453e88c00dc7f0),
tree622d82ad302b0c8ce138aa16397affc668480029. The exact unsigned remote
commit object was locally materialized and hash-verified; test/export metadata
therefore identifies the published commit itself, not only a matching tree.

- MATLAB R2026a Update5 PCWIN64:158 PASS,0 failed,0 incomplete; process exit0.
- Python3.11.1 full suite:174 PASS, exit0; eight new audit regressions.
- Scalar export48 transitions across six frozen sequences, including width0.
- Tracker export1944 rows:4 trajectories x3 modes x81 times x2 separate links.
- Separate Python replay checks every frozen input, state, pose error and RF
  number, exact schema/identities and admission flags; both exports PASS.
- Two repeated scalar.csv files and two tracker.csv files byte-identical.
  SHA256 scalar c6e2e825e80d59b157b120c5834a3b8000a50cb93c728efe0908d7337e43d5df;
  tracker64f9cf58bb518ccaa8893ed915439fe64cdef55106400a954856fe2904b89805.

Commands from clean source, each output destination new and external:

```matlab
addpath('scripts'); run_week06_validation('NEW_EXTERNAL_VALIDATION');
export_week08_tracker('NEW_EXTERNAL_A');
export_week08_tracker('NEW_EXTERNAL_B');
```

```text
python -B -m unittest discover -s scripts -p 'test_*.py' -v
python -B scripts/week08_tracker_audit.py NEW_EXTERNAL_A
python -B scripts/week08_tracker_audit.py NEW_EXTERNAL_B
```

The historical runner's Week6 banner is not a Week8 gate decision. Source
snapshot was clean before/after execution; final subsequent changes are only
documentation/evidence. CI is separate Python coverage, not MATLAB execution.
Logs have UTF8/LF/path redactions; original digests and transformations recorded.
Numerical exports and metadata are copied byte-for-byte, with -text attributes.

## Findings during validation

The first restricted MATLAB startup failed before testing; normal-access retry
succeeded. Initial scalar four-test exploratory run passed. First full suite at
81be36e retained one errored/incomplete integrated test: abs(motor-output)>b
can become true by subtraction roundoff even when output is the just-computed
projection endpoint. Fixed initialization to compare output directly against
the same computed lower/upper endpoints. A decimal upper-endpoint regression
retains the exact reproduction; no tolerance widening. Failed log and result
rows are preserved beside the final successful results.

Next full suite at a4cf2a6 passed158 tests but exporter failed before creating
output: Windows cmd consumed an unquoted caret in the Git tree ref. Quoted the
ref; clean full suite and both exports succeeded afterward, including the
published exact-source execution above. Early failed outputs were not reused
as successful evidence.

MATLAB tests cover hand/mirror sequences, repeated/fractional/large/zero-width
inputs, monotone subdivision, full-width reversal dead travel, invalid inputs
and corrupted state; integrated tests cover full baseline equivalence at b0,
unwrapped crossing/reversal, finite/infinite-rate arrival/grid invariance,
bounded tilt, keyhole motor hold, initial-state rejection and link isolation.
Python negative tests challenge altered motor/output/age/RF/LOS/scalar values,
missing/duplicate/substituted links, nonfinite outputs, forged admission,
malformed headers/cells and optimized-Python tampering. Python checks use
explicit exceptions and remain active under -O. Its own four-case grid replay
excludes IDEAL, whose keyhole hold remains output-sampled by definition.

## Results (sample-weighted, frozen 0.1s grid)

Full per-mode/per-link mean and maximum diagnostics:
[summary.csv](../../evidence/week08-tracker-20261109/summary.csv).
Means use all81 samples including acquisition and reversals; no failed rows
or inconvenient phases were removed. These are synthetic diagnostic errors,
not field accuracy, temporal outage or empirical QoS statistics.

| Trajectory | Mean pose error: ideal / delayed / play [deg] | Mean video attenuation: delayed / play [dB] |
| --- | --- | --- |
| wrap_reversal | 0.0000 /25.1501 /25.7415 | 15.7849 /16.3079 |
| tilt_stops | 0.5988 /39.1627 /39.5918 | 18.5046 /18.7442 |
| keyhole | 2.7600 /37.6068 /38.3414 | 21.6540 /21.9183 |
| fractional_arrival | 0.0000 /14.4753 /14.1124 | 8.3745 /7.6601 |

Play is not uniformly worse or better: retained output can incidentally align
better with the moving LOS in the last frozen trajectory. No controller or
half-width was tuned from this result; no superiority claim follows. IDEAL
can retain pose error at stops/keyhole and video has nonzero assumed yaw offset.
Attenuation is capped at30dB and cannot resolve differences beyond that cap.
Telemetry/video have one common output mount but distinct gain/RF calculations.

## Limits and next decision

No acceleration, stiffness/compliance, motor fault, encoder/noise, physical
hard stop/cable wrap or calibrated backlash model. Tilt clamp is a motor limit;
it is not a validated output stop model. No roll/polarization or measured
antenna pattern. Keyhole policy is still diagnostic/unapproved, CP-L1-002 OPEN.
Measured fitting BLOCKED, fittingAuthorized=false, accepted measurements0.
Hardware, raw BIN reproduction, measured fitting, Studio GUI and compatibility
with a new science pin NOT RUN. Existing Studio pin unchanged.

The declared synthetic Week8 deliverables are ready for owner disposition;
the [completion packet](WEEK08_COMPLETION_PACKET.md) maps every criterion.
No automatic merge, gate closure or future-week implementation is authorized
by a successful test. Physical prerequisites carry forward independently.
