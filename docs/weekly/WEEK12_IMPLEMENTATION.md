# Week12 implementation record

Codex AI startup: pure [bitrateFirstStep](../../src/video/bitrateFirstStep.m)
and four MATLAB tests under [frozen contract](WEEK12_BITRATE_DESIGN.md).
Tested source e983fdbffba563e4ee87d3b89e5f56558090bca8: MATLAB R2026a Update5
207 PASS/0failed/0incomplete, Python209 PASS, exit0. Full logs and per-test
CSV in [startup evidence](../../evidence/week12-startup-20261110/).
Initial MATLAB startup/path and Python interpreter/dependency failures are
retained separately; verified reruns used experiments path and existing
recovery-python-env. No source patch was needed for those environment errors.

Kernel handles unknown versus known zero separately, immediate decrease,
three-new-event fixture recovery, one-level increase and invalid state rejection.
No actual encoder action, persistent state/time adapter, causal deduplication,
adaptive queue experiment or perceptual QoE implemented. Those remain #108/109.
Source unchanged after tests must be verified before PR. No Student execution,
review, fitting or physical applicability claimed.
