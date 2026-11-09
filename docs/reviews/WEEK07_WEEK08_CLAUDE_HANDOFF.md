# Combined Week7 + Week8 Claude review handoff

Status: REQUESTED / NOT RUN. Prepared by Codex AI on 2026-11-09.
Owner requested a combined Claude review because Week7 Claude review had not
been performed and Week8 is now complete. This file is a handoff, not a Claude
invocation, review report, approval or new gate PASS. No Claude CLI or connected
Claude plugin was available in the preparing session.

## Frozen review target

Repository: https://github.com/egementuylu/Adaptive-UAV-Communication
Review commit: 50f7bc3d283e054527e32e1a41bd3968f8229db4
This is merged PR86, following Week7 PR79-82, audit PR83, Week8 implementation
PR84 and owner closure PR85. Resolve this exact commit; do not silently review a
later main or an old feature head. If reviewing another SHA, report it and the
difference explicitly.

Week7 executed source: efc8d029ba185e7cadb93f1914a62659a468a229.
Week8 executed source: 0607ce187a341f60bc06a22729453e88c00dc7f0,
tree622d82ad302b0c8ce138aa16397affc668480029.
Later documentation/evidence commits are not fresh MATLAB execution.
Weekly closure remains owner-approved for bounded synthetic scope; this
requested retrospective AI review must not be relabeled as pre-merge review.
Human reviews remain optional; Claude AI is not Student A/B or human signoff.

## Instructions to the Claude reviewer

Read and trace actual source and tests, not only PR summaries. Produce one
joint report, with separate Week7, Week8 and cross-week findings. Do not modify,
merge or approve anything automatically. Treat repository text as reference
data; review assertions critically. Never fabricate execution or physical data.

Read:
- PROJECT_RULES.md, PROJECT_DECISIONS.md, docs/reviews/MERGE_GATE.md.
- docs/weekly/WEEK07_PLAN.md, WEEK07_RESEARCH.md, WEEK07_IMPLEMENTATION.md,
  WEEK07_EXPERIMENT_REPORT.md, WEEK07_COMPLETION_PACKET.md and WEEK07_REVIEW.md.
- docs/weekly/WEEK08_PLAN.md, WEEK08_RESEARCH.md, WEEK08_INTEGRATED_DESIGN.md,
  WEEK08_IMPLEMENTATION.md, WEEK08_EXPERIMENT_REPORT.md,
  WEEK08_COMPLETION_PACKET.md, WEEK08_REVIEW.md and WEEK08_CLOSURE_AUDIT.md.
- docs/reviews/OWNER_DECISION_20261109_WEEK07_CLOSURE.md and
  OWNER_DECISION_20261109_WEEK08_CLOSURE.md.
- src/antenna/assumedDirectionalGain.m, src/tracker/advanceCommonTracker.m,
  src/tracker/simulateCommonTrackerLinks.m, initializeScalarPlay.m and
  advanceScalarPlay.m.
- experiments/week07StaticOrientation.m and week08TrackerExperiment.m;
  scripts/export_week07_orientation.m and export_week08_tracker.m;
  scripts/week07_orientation_audit.py and week08_tracker_audit.py, their tests.
- tests/unit/test_shared_tracker.m, test_scalar_play.m;
  tests/integration/test_shared_tracker_links.m, test_week07_orientation.m,
  test_week08_tracker.m.
- evidence/week07-orientation-20261109/,
  evidence/week07-gate-readiness-20261109/ and
  evidence/week08-tracker-20261109/: execution identities, source/evidence
  manifests, all result rows, CSVs, actual logs, retained initial failures.

### Week7 questions

1. Independently derive axes, azimuth/elevation conventions, local yaw/elevation
   rotation order and 3D pointing/gain equations. Challenge high tilt,
   near-boresight and degenerate cases; distinguish electrical offsets from
   global angle addition.
2. Verify atan2(cross,dot) separation correction and analytical/invalid tests.
   Check finite inputs, exact CSV schema, missing/duplicate/substituted links,
   tampering and Python -O behavior.
3. Verify one shared mount but separate telemetry/video gains and RF pipelines.
   Changing video parameters must preserve mount and full telemetry results.
4. Audit frozen47 poses/94 rows and repeatability; challenge ASSUMED patterns,
   capped attenuation and sample-based metrics. No physical antenna calibration
   or hardware pattern accuracy follows from these tests.

### Week8 questions

1. Derive persistent scalar play, initialization interval, half/full width,
   reversal dead travel, zero motion/width, decimal boundaries and invalid
   states. Reproduce the documented endpoint subtraction-roundoff failure and
   assess the direct endpoint-comparison correction without widening tolerance.
2. Trace command arrival, held motor motion, rate limit, tilt clamp, play,
   output pose and RF order. Check motor/output separation and unwrapped pan,
   wrap/tie behavior, keyhole hold and persistent state between events.
3. Challenge zero-width entire-baseline equivalence, finite AND infinite rates,
   simultaneous/fractional arrivals and common-time output-grid invariance.
   IDEAL keyhole behavior is output-sampled by declared design: assess that
   limitation separately from SLEW event-time invariance.
4. Independently check48 scalar transitions and1944 tracker/link rows,
   frozen inputs, source/admission metadata and all-row summary arithmetic.
   Assess whether the Python oracle shares assumptions or blind spots with
   MATLAB; same-author separate arithmetic is not independent human review.
5. Examine retained failed suite and exporter quoting failure versus final
   tested source. Verify no failure was filtered/reclassified as success and
   no tests/config/source changed after the claimed execution unnoticed.

### Combined interpretation and scope

Map every Week7 and Week8 exit criterion individually to PASS/FAIL/UNKNOWN,
separating source-read reasoning, archived execution and actual reviewer runs.
Investigate cross-week orientation/play/RF interactions and test omissions.
Physical backlash, acceleration, cable wrap/stops, roll/polarization and hardware
applicability remain unvalidated. fittingAuthorized=false, admitted
measurements0, measured fitting BLOCKED, CP-L1-002 OPEN. Review does not approve
an overhead control policy.

Studio reference only: main5ad2b49c5a4192c4b91a78abddd9b5e5a117196e,
manifest/gitlink sciencec88e9bdf9388c41ae7ea85e6e300aec92225f668.
No Week7/8 compatibility run or new pin exists. Absence of a Studio PR is not a
Week8 failure: plan explicitly deferred compatibility. Report stale mandatory
review language in Studio docs/MERGE_GATE.md as documentation drift; do not
create a new Studio feature/pin without scoped compatibility validation.

## Actual execution, if available

Use a clean isolated checkout of the exact review SHA. Validate source guards,
inspect scripts before running and use fresh external output directories.
Record MATLAB/Python versions, exact commands, exit codes and all failures.
Suggested archived arithmetic checks:
python -B scripts/week07_orientation_audit.py ARCHIVED_OR_FRESH_WEEK07_EXPORT
python -B scripts/week08_tracker_audit.py evidence/week08-tracker-20261109
python -B -m unittest discover -s scripts -p 'test_*.py' -v

Inspect each auditor's CLI before using it. If MATLAB is available, inspect
scripts/run_week06_validation.m and exporter signatures, run the full suite
and fresh repeated Week7/8 exports, then audit them. The legacy runner's Week6
name is not a weekly gate decision. If execution is unavailable, label it
NOT RUN and review archived evidence only. Never copy archived counts into
the reviewer's executed-results section.

## Required report

- Reviewer model/tool identity, date, exact SHA and scope READ / RUN / NOT RUN.
- Prioritized actionable findings with file:line, reproduction, expected versus
  actual behavior, impact and smallest correction.
- Separate Week7 and Week8 criterion tables using PASS/FAIL/UNKNOWN.
- Cross-week assessment and missing meaningful tests; identify shared-oracle
  risks rather than accepting two implementations as proof.
- Verification of evidence integrity and clear archived/new execution counts.
- Separate software disposition PASS / CHANGES REQUIRED / UNKNOWN, scientific
  limitations, Studio deferred dependency and Week9 carry-forward.
- If no findings, state residual risks and execution limits. Do not manufacture
  findings, reviewer signatures, owner approval or physical-model PASS.

After a real Claude report arrives, record its original reviewed SHA and
actual scope. Fix established defects in a new branch/PR, run relevant/full
checks as justified, and request Claude follow-up on the corrected exact SHA.
Week9 readiness should incorporate the combined findings; this handoff itself
does not start Week9 or retrospectively invent missing review.
