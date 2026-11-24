# Owner decision: Week13 bounded simulated closure

2026-11-25. Recorded by Claude (AI) from the owner's explicit instruction in
the project chat. The decision takes effect when the owner merges the PR that
contains this file; tests and CI alone do not close the week.

Owner's instruction (verbatim excerpt):

> Kalan weekleri de bitir. Ardından Weeklerde eksik olan ya da yanlış olan
> yerleri düzelt.

On 2026-11-24 the owner accepted [CP W13 001](../architecture/CHANGE_PROPOSAL_W13_001.md)
("Kabul, uygula") with capacity option A (modulation table) and the real
B0/B1 trajectories.

## Approved bounded scope

Week13 CLOSED / PASS for: the trajectory extractor and window rule, the
modulation-table capacity, the frozen W13-INTERACTION-V1 design and
single-run chain, the 120-cell × 200-run Monte Carlo with its independent
audit, and the result report. See the
[completion packet](../weekly/WEEK13_COMPLETION_PACKET.md).

## Not approved by this decision

- Any hardware, RFD900x or LiteBeam performance claim (approved
  measurements 0).
- Changing the attenuation shape or the 30 dB cap, the unknown → 0 rule, or
  modelling the outage as caused by the link (each needs a change proposal).
- A claim that the adaptive policy helps or does not help: it was not
  exercised in these windows.
- Week14 work (starts with its own plan).
