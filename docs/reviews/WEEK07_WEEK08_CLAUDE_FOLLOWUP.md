# Claude follow-up on combined Week7 Week8 corrections

Status: prepared / NOT RUN. The owner supplied a real retrospective Claude
report of50f7bc3; its original requested/NOT RUN handoff state is historical.
Review corrections at merged4611e24a4c545b34dbb7affcd3c1f883bc0ecc6a
(PR88 headc5a38cad86a3eae5a7b6037061dc720de3f29983).
Do not silently switch to later Week9 code. Preparation is not invocation.

Read docs/reviews/WEEK07_WEEK08_CLAUDE_DISPOSITION.md and
evidence/week78-claude-remediation-20261109/claude-report.txt plus execution,
manifest, logs and160 MATLAB result rows. Original DOCX digest is recorded.
Prior review verdict was bounded synthetic PASS; MATLAB NOT RUN by reviewer.
Do not relabel it corrected-head acceptance or human signoff.

Independently check F01 unequal-width MATLAB/Python regressions catch using or
swapping the wrong axis. Check F04 off-boresight matrix oracle and local-offset
order, and F03 docstring consistency. For F02 recompute all24 summary groups,
mutate each statistic/count/identity/schema, confirm missing/duplicate/nonfinite
and forged summaries fail; --write-summary must create only exclusively after
tracker validation and never overwrite historical evidence.
Check no frozen numerical evidence/parameters were rewritten.

Actual author validation: local a9bd6d6 and publisheda27fe9e have identical
tree86b3c0f;160 MATLAB/178 Python PASS. Review this mapping rather than
inventing remote ancestry or a new export. Initial failed attempts retained.
F05/F08/F10 deferred; F06 clarified, F07 historical unresolved SHAs noted.
Assess whether that bounded disposition is appropriate without inventing
hardware/policy or Studio integration requirements.

Report exact SHA, reviewer identity/date, READ/RUN/NOT RUN, reproducible findings,
PASS/CHANGES REQUIRED/UNKNOWN and limitations. MATLAB only counts RUN if
actually executed; archived160 tests are READ otherwise. No automatic merge,
gate closure, assumed measurements or physical applicability approval.
