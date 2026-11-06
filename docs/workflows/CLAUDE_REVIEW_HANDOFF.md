# Claude Pro independent re-review — audit corrections to PR #25

Status: PENDING / no human acceptance / MATLAB tests NOT RUN.
Project: egementuylu/Adaptive-UAV-Communication.
Start with this branch's docs/architecture/CHANGE_PROPOSAL_L1_001.md
and docs/architecture/SHARED_TRACKER_L1_CONTRACT.md.

## Merge order and scope
- PR #23: Week 3 user-directed transition.
- PR #24: synthetic WGS84 -> L0 RF budget.
- PR #25: initial common tracker and two-link model — NOT ACCEPTED.
- This correction PR: separate branch against PR #25.
No PR has been merged by the assistant.

## Corrections proposed (NOT yet independently validated)
- F-01: mount-local 3D LOS, boresight and link-specific rigid offsets,
  replaces raw global-azimuth pointing penalty. Approx. 2.978 dB
  at el=60deg, delta az=20deg, HPBW=20deg; 0.090 dB at 85deg.
- F-02: event-time command arrivals within integration intervals,
  with OPTIONAL independent commandTime_s/commandAz_deg/commandEl_deg.
  End-of-step artificial latency removed; +Inf slew is a test-only
  ideal actuator limit.
- F-03: exactly vertical LOS keeps valid link predictions with
  NaN azimuth, pan-hold policy in keyholeElevation_deg.
- F-04/05: demo inputs moved into ASSUMED manifest;
  full-run acquisition and post-warmup metrics separated.
- F-06: offsets rotate rigidly in antenna-local frame. Choice of
  telemetry-vs-video target direction still OPEN.
- F-07: high-elevation, zenith, command timing, dimensions, margin
  and strict FSPL regression cases expanded.
- F-08: Python workflow triggers on source/test changes but does NOT
  execute MATLAB. Actual MATLAB tests are still required.

## Exact MATLAB commands (run from repo root)

    startupProject
    a=runtests('tests/unit/test_rf_baseline.m');
    b=runtests('tests/integration/test_geo_rf_slice.m');
    c=runtests('tests/unit/test_shared_tracker.m');
    d=runtests('tests/integration/test_shared_tracker_links.m');
    disp(version);
    disp(table([a b c d]));
    assertSuccess(a); assertSuccess(b); assertSuccess(c); assertSuccess(d);
    run('experiments/demo_week04_l0.m');
    run('experiments/demo_shared_tracker_l1.m');

Python independent numeric check (not a MATLAB test):

    python scripts/week04_l0_reference_checker.py

## Requested findings from Claude and Student B
1. Run all MATLAB tests and both demos; report exact release/version,
   test names/count, errors and expected-vs-actual, with no invented PASS.
2. Check MATLAB syntax, function argument validation, use of +Inf rates,
   event processing at exact arrival times and handling of stale commands.
3. Derive local frame geometry independently, high-elevation angular
   separation and rigid mount offsets. Verify zenith and near zenith.
4. Run same independent command stream across different output steps,
   verify arrival times are unchanged. Confirm SLEW(+Inf,L=0)=IDEAL.
5. Audit all negative/zero/NaN inputs, Nx1 enforced shape, receiver
   threshold/margin handling and separate telemetry/video links.
6. Review whether the keyhole pan-hold strategy is physically adequate.
   It is a simulation placeholder, NOT certified actuator safety.
7. Audit manifest assumptions vs parameter registry and datasheets.
   No actual RFD868x log can validate RFD900x without justified model.
8. Record OPEN items F-06 target policy, physical hard stops/failsafe,
   far-field validity, real antenna patterns, governance and MATLAB CI.
9. Submit review as file+line issues and minimal reproductions. Propose
   a patch in a separate branch, but don't merge/rewrite code unilaterally.

## Prompt for Claude
Perform an adversarial MATLAB/antenna/tracker engineering re-review of
fix/pr25-claude-audit-critical in egementuylu/Adaptive-UAV-Communication
against the uploaded 2026-11-06 independent review (F-01 through F-16).
First verify whether F-01/F-02/F-03 are ACTUALLY fixed in geometry,
timing and tests; inspect source, don't trust this handoff's claims.
Run tests if MATLAB exists; if not, explicitly label them NOT RUN.
Report file/line, severity, reproduction and patches, identify all
remaining scientific, dimensional, provenance, real-time and physical
safety blockers, and return a PASS/CHANGES REQUIRED/BLOCKED decision.
Do not merge and do not label synthetic outputs field-validated.
## Follow-up from second Claude review (2026-11-06)

The second independent audit of PR #26 returned **CHANGES REQUIRED**
(R-01..R-10). It affirmed F-01 3D frame, F-02 event-time simulator
core and exact-zenith RF physics, but found a test fixture mismatch and
incomplete demo/regression proof. Review the CHILD branch
fix/pr26-claude-r01-r05 rather than repeating an older PR #26 head.

Checklist for Student B / Claude:
1. Reproduce corrected R-01 test with tiltMax=90, alongside explicit
   tiltMax=60 test expecting 12 dB zenith penalty (synthetic HPBW30).
2. Run finite-rate R-05 event split regression at output 0.5 and 0.01s,
   with source times 0/0.83/1.61s, L=0.37s; verify expected pan and
   tilt at t=1,2,3s.
3. Confirm R-04 independent 0.2s synthetic command period does NOT
   change if visualization/outputStep_s changes.
4. Confirm threshold 90deg is rejected (R-03). Independently evaluate
   remaining R-02 crossing policy; it is still OPEN and deliberately
   excluded from comparative simulation statistics.
5. Review R-07/R-08/R-09, MATLAB CI, far-field applicability, real
   hardware stops and governance as *unresolved* unless actually fixed.
6. Run MATLAB R2024b (or record actual version), attach exact results
   and figures. DO NOT infer MATLAB PASS from the independent Python CI.

Review decision should explicitly say which R-IDs are fixed, which are
still open, and any newly discovered defect. Report only reproduced
results; no auto-merge.

