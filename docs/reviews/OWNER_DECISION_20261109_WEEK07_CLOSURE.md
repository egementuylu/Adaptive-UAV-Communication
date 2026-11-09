# Owner decision - Week7 synthetic closure and Week8 entry

Date: 2026-11-09. Status: APPROVED / OWNER-DIRECTED, bounded synthetic scope.

The owner was asked:

> PR #81 açık ve kontrolleri başarılı. Proje kaydı haftalık kapanışı ayrı bir owner kararına bağlıyor: Week 7’yi yalnız sentetik kapsamda CLOSED / PASS olarak kapatıp PR #81’i birleştirerek Week 8’e geçmemi onaylıyor musun? Gerçek ölçüm, donanım doğrulaması ve CP-L1-002 açık kalacak.

Owner's exact answer:

> Evet, birleştir ve sentetik kapsamı kapat

## Approved disposition

Week7 is CLOSED / PASS for the declared synthetic antenna orientation,
common-pose separate-link gains, reproducible export and validation scope.
This is owner-authorized closure based on the completion packet, not a claim
of measured antenna calibration or hardware applicability. Week8 may start
under its own declared synthetic tracker plan.

PR81 was merged by Codex using the explicit instruction above and expected
head `4816f381473b9eb91c51cd74dc14dbe9a2095fa6`; merge commit
`51faab3ba8845b3fbc3670ba0c92b5560473e616`. Both head CI checks were SUCCESS.
No automatic future merges or repository administration changes authorized.

Evidence: clean executed source `efc8d029ba185e7cadb93f1914a62659a468a229`,
MATLAB R2026a U5 PCWIN64 148 PASS, zero failed/incomplete; Python3.11.1
166 PASS; fresh94-row arithmetic/export PASS and numerical CSV unchanged.
See WEEK07_COMPLETION_PACKET and evidence/week07-gate-readiness-20261109.
This decision does not claim fresh runtime execution for documentation changes.

## Explicit carry-forward

Measured fitting remains BLOCKED, fittingAuthorized=false, admitted
observations=0. CP-L1-002 stays OPEN. No measured antenna pattern, physical
model freeze, calibrated uncertainty, roll/polarization, actuation or safe
overhead control policy is certified. B0 remains diagnostic/recovery-sensitive,
B1 split candidates only, S1 secondary. No RSSI-to-dBm/PLR conversion or
RFD868x-to-RFD900x transfer approved.

Studio science pin stays unchanged; a later update requires its own actual
compatibility validation and PR. Student A/B reviews are optional and NOT DONE
where absent; no human acceptance or execution invented. These scientific
limits remain independent of the optional-review preference.
