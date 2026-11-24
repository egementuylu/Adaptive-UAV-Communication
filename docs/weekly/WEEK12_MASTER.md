# Week12 engineering log

2026-11-10 Codex AI: reviewed referenced project chat (five available turns,
planning handoffs only), both live repositories, all issue pages and recent
PR/branch/CI metadata. Preserved verified existing Week11 bounded closure;
no duplicate closure/owner decision created. Created feature/week12-bitrate-start
from science main4e3945a. Froze pure kernel contract, committed e983fdb,
ran real MATLAB207/Python209 tests and entry integrity/replay audit. Created
#108 Week12 completion and #109 physical evidence carry-forward; #33 remains
P2 deferred with current triage comment, no falsely completed physical policy.
See [audit](WEEK11_TO_WEEK12_AUDIT.md), [plan](WEEK12_PLAN.md) and [implementation](WEEK12_IMPLEMENTATION.md).
Week12 ACTIVE/PENDING; full comparison/causal integration/QoE not completed.

2026-11-19 Student B (AI-assisted draft), branch student-b/week12-benchmark:
W12-3 precommitted benchmark. Commits cc0e468 (design, tests, Python
expectations, kernel-level preview experiment/export/audit) and 0dd7d03
(preview evidence pack, audit PASS 23/160/155 rows). Student B ran MATLAB
test_week12_benchmark_design (14) and test_week12_kernel_preview (6): 20 PASS,
0 failed; test_bitrate_first 4 PASS; Python test_week12_kernel_preview_audit
9 PASS. Registry P-121..P-138 / SRC-036 with scripts/test_week12_registry.py.
See [precommit](WEEK12_BENCHMARK_PRECOMMIT.md). Human review NOT RECORDED;
W12-4 not started (depends on W12-2).

2026-11-24 Claude (AI), branch feature/week12-causal-adapter, on the owner's
instruction to finish the remaining weeks (including Student B's W12 tasks):

- W12-2 causal adapter frozen ([design](WEEK12_ADAPTER_DESIGN.md)) and
  implemented; only `stale` differs from the kernel-level table (8.75 s
  expiry of probe 7). MATLAB 10/10, independent Python replay 5/5.
- Exact fluid queue reference `fluidVideoQueue` (6 tests). Refinement study:
  16/16 converge; the Week11 1 s step overstated drops up to 8.8x.
- W12-4 run and export on the owner's PC (MATLAB R2024b Update 9), two
  byte-identical exports, Python all-row audit PASS, archived with manifest
  in `evidence/week12-fixed-vs-adaptive-20261124`. [Results](WEEK12_W4_RESULT.md).
- W12-6 [QoE limitations](WEEK12_QOE_LIMITATIONS.md): QoE NOT RUN.
- Full suites at `312eb36`: MATLAB 250 PASS, Python 239 OK
  (`evidence/week12-closure-20261124`).
- W12-7 [completion packet](WEEK12_COMPLETION_PACKET.md) and
  [owner decision](../reviews/OWNER_DECISION_20261124_WEEK12_CLOSURE.md).
  Human review NOT RECORDED.

