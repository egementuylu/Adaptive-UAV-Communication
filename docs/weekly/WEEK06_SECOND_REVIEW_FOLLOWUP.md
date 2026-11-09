# Week 6 second AI review followup

The owner supplied the second Claude review of merged main e9f7f3d. It found
the technical scope ready for human review, with four low-priority residual
points. Claude reran Python, not MATLAB. This is not human acceptance.

1. Fixed one-column regression uses an absolute near-zero regressor floor
   sqrt(eps). The previous self-scaled expression was algebraically equivalent
   on the valid finite input domain, not a useful relative-rank criterion.
   Floating regression separately checks centered-column variation relative to
   max(1,max(abs(x_cal))). These are different numerical degeneracies; neither
   is a physical information or applicability threshold.
2. Source guard now includes startupProject and comparePropagationCandidates.
   A MATLAB test introduces each external shadow and checks rejection.
3. Schema-v2 Python audits compare the complete serialized design with config
   read by git show at the export's recorded source SHA, resolving comparison
   seeds/design ID in the same explicit way. Current config drift cannot
   silently validate a historical export. A changed-reference negative test
   catches tampering. Missing source commits cause failure rather than an
   unverified PASS. Legacy schema-v1 archives explicitly retain their immutable
   frozen design snapshot because they did not serialize a full design.
4. Expanded config now has schemaVersion=2 and the current MATLAB resolver
   requires it. Export schema and config schema are distinct. Historical v2
   exports containing config schema 1 remain verifiable against their recorded
   historical source commits; historical artifacts are not rewritten.

The earlier disposition's statement that both models had a useful relative
rank tolerance is superseded by point 1. Past merge decisions remain human
process matters. The current chat's tool record contains branch push and draft
PR creation, not a merge call; live PR76 is nevertheless merged. No attribution
or retrospective approval is inferred from that fact and no repository setting
is changed. Week6 ACTIVE/PENDING; corrected-head review, Student A/B acceptance
and owner disposition remain separate. CP-L1-002 OPEN, measured fitting BLOCKED,
accepted observations zero, Studio pin/raw data unchanged.

Actual clean-source verification at 291f227f8e26f52d2327dc4f4b6a617ccbc30246:
MATLAB R2026a U5 PCWIN64 142/142 PASS, zero failed/incomplete, exit 0; Python
155/155 PASS. Fresh schema-v2 comparison export (config schema 2) passed
source-config and arithmetic checks. Normalized samples.csv and metrics.csv
are byte-identical to the prior preserved remediation CSV blobs; no new copies
of those rows were needed. New source metadata, log/test evidence and reuse
digests are in evidence/week06-second-review-followup-20261109. Updated
auditors also passed historical model/robustness archives. Final additional
commit is records/evidence only. Corrected-head independent review still pending.
