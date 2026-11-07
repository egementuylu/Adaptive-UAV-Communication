# Week 04 — RF link-budget research

Current status (2026-11-07): superseded by [WEEK04_REVIEW.md](WEEK04_REVIEW.md). Statements below are historical checkpoints; actual MATLAB evidence and the latest gate status are in that review.

Status: ACTIVE / RESEARCH. Opened 2026-11-03 by the user's Week 3 transition decision.
Human model review: pending. No model freeze or MATLAB formula implementation is claimed.

## Primary reference checked
SRC-025: [ITU-R P.525-5 (11/2024)](https://www.itu.int/rec/R-REC-P.525-5-202411-I/en), official PDF, Annex 2.3, printed p.3, equations (5)-(6). Checked 2026-11-03.
The standard defines an ideal free-space point-to-point reference between isotropic antennas:
`Lbf_dB = 20 log10(4 pi d / lambda)`, with distance d and wavelength lambda in the same length unit.
Its rounded practical form is `32.4 + 20 log10(f_MHz) + 20 log10(d_km)`.
This does not include obstruction, multipath, antenna orientation or measured hardware behaviour. Source provenance: LITERATURE. Do not silently mix its rounded constant with a higher-precision implementation oracle.

## Proposed engineering bookkeeping (not frozen)
`EIRP_dBm = Ptx_dBm - Ltx_dB + Gtx_dBi`
`Prx_dBm = EIRP_dBm - Lpath_dB + Grx_dBi - Lrx_dB - Lother_dB`
`margin_dB = Prx_dBm - threshold_dBm`
Here Ptx is conducted output at the chosen transmitter reference plane; Ltx/Lrx are nonnegative feed losses, Gtx/Grx are directional gains relative to isotropic at the operating frequency, Lpath is the propagation term, and Lother lists separately justified remaining losses. Do not count a loss twice or substitute a configured setting for measured conducted output without labelling it. Threshold depends on receiver/mode/bandwidth/rate; unknown threshold means unavailable margin. This bookkeeping is a project proposal pending human review, not newly measured evidence.

## Existing registry audit
| Input | Existing evidence | Research decision / gap |
|---|---|---|
| Historical telemetry TX setting | P-007/P-008: 10/30 dBm, USER_RECORDED | Preserve setting provenance; no measured-output or causal comparison claim |
| Historical/proposed telemetry channel | No exact operating channel frozen in parameter registry | 868/900 MHz are scenario families; exact scenario frequency must be explicit |
| Proposed Yagi | P-015: 6 dBi DATASHEET; P-018: rated 902-928 MHz | Do not apply gain unchanged at 868 MHz; selection needs review |
| Historical video channel | P-011: 5735 MHz USER_RECORDED | Supported historical channel reference; not automatically every future scenario |
| Video width | P-012: 10 MHz USER_RECORDED | Receiver threshold must match mode and bandwidth |
| LiteBeam setting | P-013: 15 dBm USER_RECORDED | Ground transmitter setting; do not use as UAV Bullet uplink power |
| LiteBeam gain setting | P-014: 23 dBi USER_RECORDED; SRC-013 variant caveat | Confirm selected hardware/direction before gain freeze |
| Feed/connector losses | SRC-017 exists; loss not verified | Remain unavailable, not zero |
| UAV gains / Bullet output / receiver threshold | No complete verified per-scenario budget | Resolve hardware/rate-specific data before numerical full budgets |

No parameter values changed or duplicated. This is a review of existing records, not a fresh manufacturer-datasheet re-verification.

## Uncertainty contract proposal
Each input should carry nominal value or unavailable, unit, source ID, provenance, verification status, reference plane, operating conditions and an optional justified lower/upper bound. Unknown is distinct from assumed zero.
Bounds must state whether they are engineering ranges; they are not probability distributions or confidence intervals. Shared losses/gains and correlated inputs must not be treated as independent random variables by default. Start with deterministic component accounting; defer Monte Carlo to its approved week.

## Independent validation design
- Doubling range at fixed frequency should add approximately 6.02 dB free-space loss (DERIVED scaling reference).
- With identical distance/gains/losses, doubling frequency also adds approximately 6.02 dB; this is not a statement of measured superiority of either radio.
- A synthetic +1 dB feed loss must reduce received power and margin by 1 dB; +1 dB gain must increase them by 1 dB. These are ASSUMED test perturbations, not hardware uncertainty values.
- Reject nonpositive distance/frequency, nonfinite/complex inputs and negative loss magnitudes at the proposed scalar API; missing threshold yields unavailable margin.
- Add independent numeric hand/reference cases after students explain equations; no hand-calculation completion or MATLAB test PASS is recorded yet.

## Next checkpoint
Student A explains equations, units/reference planes and scenario split. Student B checks source applicability, independent reference cases and uncertainty/missing-value policy. Record human reviewer/date/evidence/decision before implementing formulas.
Week 3 QA gaps do not block synthetic analytical research, but affected measurements must not be used as calibrated physical validation.
