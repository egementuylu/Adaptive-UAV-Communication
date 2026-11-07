# Main revalidation and immutable evidence checkout fix

Executed main source: 534f886bad70f11e35c411b07542312073a9e3e3.
MATLAB 26.1.0.3346908 (R2026a) Update 5, PCWIN64: 108 PASS, 0 failed/incomplete, process exit 0. Clean before/after. This is a NEW run, separate from historical R2024b Update 9 evidence.

Fresh Windows checkout marks docs/weekly/evidence/week03/2026-11-03_parser-stderr.txt modified even when its 50402 bytes equal the committed blob. Global *.txt text eol=lf conflicts with historical committed CRLF. This PR adds only a file-specific -text rule, preserving evidence bytes. Main validation used the same local info/attributes rule; no tracked source/evidence was edited. The fixed branch itself reports a clean tree without a local override.

No parser rerun or measured-data acceptance is claimed. Week5 PENDING, CP-L1-002 POLICY OPEN. Claude and Student A/B independent acceptance remains pending. Please review exact PR head, attribute precedence, raw blob identity and this new execution record.
