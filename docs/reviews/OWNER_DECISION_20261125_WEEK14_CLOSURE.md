# Owner decision: Week14 bounded simulated closure

2026-11-25. Recorded by Claude (AI) from the owner's explicit instructions in
the project chat. The decision takes effect when the owner merges the PR that
contains this file; tests and CI alone do not close the week.

Owner's instructions (verbatim excerpts):

> Kalan weekleri de bitir. Ardından Weeklerde eksik olan ya da yanlış olan
> yerleri düzelt.

> merge ettim devam.

On 2026-11-25 the owner chose the Week14 scope "A" (one-command integrated
twin) out of A–D, with plain Simulink and ASSUMED parameter ranges as
preferences for a later tracker-axis model.

## Approved bounded scope

Week14 CLOSED / PASS for: the frozen W14-TWIN-V1 design, the integrated
`digitalTwinRun` chain, the single command `runDigitalTwin`, the eight-
scenario pack with its independent audit, and the result report. See the
[completion packet](../weekly/WEEK14_COMPLETION_PACKET.md).

## Not approved by this decision

- "Calibrated" digital twin, hardware or field performance claims
  (approved measurements 0, fitting BLOCKED).
- Changing the W10 LQE normalisation or proxies, the 30 dB cap, or
  modelling a closed-loop outage (each needs a change proposal).
- The Simulink tracker-axis model, the paper-figure script (not in scope).
