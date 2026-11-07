# Week05 declared data readiness audit

Status: ACTIVE/PENDING. This increment audits declarations and produces blockers;
it does not decode measurements, approve masks, normalize a dataset or fit a model.
Student B's QA report is available, but its proposed policies remain unaccepted.

## Local raw identity check

Codex read both original BIN files under E:\Adaptive-UAV-Communication\data\raw\flight_logs
on2026-11-07 and compared complete SHA256 and byte lengths to the canonical records.
Both matched; [actual hash record](../../evidence/week05-readiness-20261107/raw-identity.json).
No raw byte was changed/copied/committed. This verifies file identity only.
The parser was NOT rerun in this increment; Student B's parser results remain
attributed to Student B and their recorded environment.

## Interface and interpretation

`assessPropagationDataReadiness(manifest)` checks eight explicit VERIFIED/PENDING
prerequisite declarations: raw identity, record-level QA, time alignment, radio
field decoding, antenna geometry, exact link configuration, calibration/holdout
partition and independent review. VERIFIED requires a nonblank evidence reference;
this validates declaration structure, not evidence authenticity or human signatures.
Unknown/missing checks reject. No arbitrary callback or fitting operation exists.

`config/week05_data_readiness.json` records historical MEASURED_RAW RFD868x input
and proposed RFD900x target. Its current result is BLOCKED: seven prerequisite
checks pending plus RADIO_FAMILY_MISMATCH. A correctly identified historical868
log cannot by itself calibrate untested900 hardware. It may support a separately
reviewed historical868 analysis after those requirements are met.

Even a complete same-family set of declarations returns REVIEW_REQUIRED and
fittingAuthorized=false. This function cannot grant approval. Synthetic fixtures
never count as measured data; positive tests use clearly marked TEST_FIXTURE
references and are not real human reviews.

Run from repository root:
```matlab
startupProject
run('experiments/demo_week05_data_readiness.m')
```
No 2.4GHz RC or5GHz video measurements are admitted here. Hardware sensitivity,
receiver thresholds and historical radio decoding remain unknown; no RF margin,
capacity or field accuracy is produced. Studio pin/adapter contracts are unchanged.

## Student B / Claude independent review handoff

Review this PR against current main. Check preservation of Student B's reports,
full raw identities versus fitting eligibility, same-family restrictions, evidence
reference validation, missing/unknown checks, synthetic rejection and the fact
that all outputs retain fittingAuthorized=false. Independently check the corrected
QA speed sentence against the attached Student B output: B0=43.08m/s,B1=36.62m/s;
0.22s*43.08m/s=9.4776m is a conservative envelope, not a paired-sample maximum.
Record exact reviewed SHA, read-vs-run scope, findings/file/line and
PASS/CHANGES REQUIRED/BLOCKED. No prior report is relabeled as reviewing this code.
Corrected-head Claude review and Student A/B human acceptance remain PENDING.
Week5 ACTIVE/PENDING;CP-L1-002 and existing F2/F7/F10/N2 remain OPEN.
