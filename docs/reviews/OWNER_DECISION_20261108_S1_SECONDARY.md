# Owner decision record — secondary log S1 (`00000141.BIN`, SRC-019)

Date: 2026-11-08, about 21:05 Europe/Istanbul. Recorded by Claude (AI) from the
owner's answer in the Claude session; the owner should confirm this wording.

Question asked by Claude: WEEK01 says not to use `00000141.BIN` in analysis
until Student B re-verifies it. Keep the rule, lift it by owner decision, or
move to other work?

Owner selection (verbatim option): **"Owner kararıyla kaldır"** — "record the
decision and apply the same read-only DSF/GPS/ARM analysis to 00000141 (draft PR)".

## Scope of the decision (as recorded)

* Allows the read-only structural/temporal corroboration diagnostics
  (`week05_recovery_corroboration.py`, `week05_corroboration_pymavlink.py`)
  on S1, identity-gated against SOURCE_REGISTRY SRC-019.
* Does **not** make S1 canonical, does not add it to
  `config/week05_data_readiness.json`, and does not authorize RF modelling,
  fitting, masks or comparison with RFD900x.
* SRC-019 radio system and TX power remain TO_BE_VERIFIED / UNKNOWN.
* The Student B re-verification gap from WEEK01 stays OPEN; an AI hash check
  is not Student B verification.

Claude AI identity check (2026-11-08): size 27,664,384 bytes and SHA256
`BD9D43A1EBC6EDA96D38F71D7D21C36DE01FE5E2269C3666B7070359D4594B5A` match
SRC-019 on a read-only copy of the owner's file.
