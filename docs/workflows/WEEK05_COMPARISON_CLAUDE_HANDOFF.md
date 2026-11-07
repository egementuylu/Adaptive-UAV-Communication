# Week05 comparison increment and Claude handoff

Adds runWeek05Comparison(manifestPath), an executable comparison table for all
explicitly ASSUMED link/candidate/range fixtures in the existing manifest. Candidate
indices preserve n=2 versus n=3 identity; there is no model ranking or fitting.
18 rows: two links x three candidates x three ranges. New integration reference
checks verify identity, n=2 reduction and n=3 deltas [0,10,20] dB over FSPL.

Usage: startupProject; addpath('experiments');
t=runWeek05Comparison('config/week05_propagation_candidates.json'); disp(t)
No raw-data mutation, hardware operations, fitted parameters or receiver margin.
Week5 ACTIVE/PENDING; CP-L1-002 OPEN. Prior PR42 merge is not a Student B or
Claude approval; no review was found in its GitHub reviews collection.

Independent Claude request: compare this branch to current main. Audit equations,
units, model-domain restrictions, candidate identity, output table and negative
input handling; verify previous Week5 numerical/source assumptions and Week3 QA
carry-forward. Run full MATLAB tests and this experiment in an isolated checkout;
record exact SHA/tree/release/exit, executed-vs-read scope and file/line findings.
Return PASS / CHANGES REQUIRED / BLOCKED. Keep Student B understanding/signoff
separate from AI code review. Claude CLI unavailable here: review NOT RUN.

Studio two-mode architecture is a separate repo change. Its open-world designer
must eventually send validated declarative scenarios to MATLAB through an
allowlisted adapter. No new Studio compatibility/pin claim in this increment.
