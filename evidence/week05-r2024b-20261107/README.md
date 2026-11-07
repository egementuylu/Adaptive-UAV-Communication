# Week05 actual MATLAB evidence

Tested clean GitHub source: 82d2383d4b1d7e63e2359c19ad77455265aa8cc6.
Tree b85d336aed946c3551aa70f2cfdb2be74b19c6ba. MATLAB R2024b Update 9,
24.2.0.3212159, PCWIN64; process exit 0. All 94 tests PASS, 0 failed,
0 incomplete: existing 85 plus eight new unit and one manifest integration test.
Runner: scripts/run_week05_validation.m. Full console in launch log;
runner diary in matlab.log, per-test names/results in test-results.csv.

Pre/post checkout were clean including untracked files (enforced by runner).
Only local .git/info/attributes preserves one historically CRLF stderr blob as
-text: its raw hash matches HEAD before the run and remains matching afterward.
No scientific input/output/evidence bytes were repaired or relabeled.
Evidence/docs added after the run do not alter the tested source/config/tests.
No model performance, field calibration, Student B PASS or hardware safety claim.
Week5 ACTIVE/PENDING; CP-L1-002 policy OPEN.

Development attempts: restricted-session MATLAB failed at startup with filesystem
inconsistency (exit 1, no project tests). First normal-session run at a584656 failed
before tests because Git rejected checkout ownership (exit 1). The committed
runner fix scopes safe.directory only to its own isolated checkout; the final
clean 82d2383 run passed. These attempts are not counted as tests or hidden passes.
Normal Windows invocation was used for the completed final run; no hardware.

New text evidence is stored with LF line endings; original raw historical evidence is unchanged.


Exact completed invocation (from the clean source checkout):
```powershell
& E:\matlab\bin\matlab.exe -batch "addpath('scripts');run_week05_validation('C:/Users/Egemen/.codex/.chatgpt-projects/g-p-6ac158406f0c81919c329842bf5b50d3/week05-test-82d2383')" -logfile ../week05-test-82d2383-launch.log
```
The normal Windows process was used after the restricted startup failure;
the checkout was isolated and no hardware operation was performed.
