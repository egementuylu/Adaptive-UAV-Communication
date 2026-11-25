# Owner decision: CP TWIN 004 and the status of earlier proposals

2026-11-26. Recorded by Claude (AI) from the owner's answers in the project
chat. The decision takes effect when the owner merges the PR that contains
this file.

Context (owner, verbatim): the repository is the owner's personal
development copy ("bu repoyu benim kişisel geliştirme dosyam gibi düşün");
a separate version for a jury may be prepared later. Roadmap work continues.

## Decisions

| Question | Owner answer | Effect |
|---|---|---|
| CP TWIN 004 Stage 1 (1 spatial stream, datasheet Yagi floor with sweep, keyhole vs tilt limit) | **Accepted, keyhole option a: pan-hold from 80°** (= tilt limit) | implemented as design `W14-TWIN-V4` |
| CP TWIN 004 Stage 2 (two-ray, Rician fading, stress sweep, closed telemetry loop, LQE-driven adapter) | **Accepted, all items**, in order: two-ray → fading → loop → LQE/adapter | later frozen designs after V4; CP LQE 001 is realised by item 2e |
| CP TWIN 004 Stage 3 (relative RSSI slope/scatter fit per RFD868x flight) | **Allowed with the narrow scope** | relative-only fit, RFD868x only, results FITTED (RFD868x), never transferred to RFD900x; RSSI→dBm stays NOT_ESTABLISHED; every other fitting stays blocked |
| CP-L1-001 (antenna frame, latency, zenith) | **Accepted** (implemented on main) | status recorded |
| CP W14 003 (twin V3, modelled hand operator) | **Accepted** (merged in PR #120) | status recorded |
| CP-L1-002 (overhead/keyhole policy) | **Closed by Stage 1 option a**: fixed pan-hold from 80°, the tilt limit | the 85° interim value is replaced in V4; V1–V3 stay frozen with 85° |

## Not decided here

- K2 (868 vs 900 MHz legality and rationale) stays open.
- No hardware, field-performance or calibration claim for RFD900x.
- The values each stage introduces keep their own provenance classes and
  sweeps; accepting a stage does not turn an ASSUMED value into a fact.
