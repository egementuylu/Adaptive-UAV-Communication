# CP W13 001: datasheet antenna parameters and the end-to-end interaction study

2026-11-24. **PROPOSED / NOT ACCEPTED / NOT IMPLEMENTED.** Written by Claude
(AI) from the owner-adopted recommendations K3 and K4 of the 2026-11-16
project review. Implementation starts only after the owner accepts this
proposal (and the options marked OWNER CHOICE).

## 1. Current approach

- Week07–09 use a synthetic video antenna of **12 dBi peak, 20°/20° HPBW,
  5° boresight offset** and a telemetry antenna of **10 dBi, 30°/30°**
  (`config/week09_prediction_design.json`, P-061 ASSUMED).
- Week09 compares hold / constant-velocity / Kalman position prediction; the
  largest mean difference between methods is 0.0056 dB (telemetry) and
  0.0073 dB (video).
- Week10–12 study link quality, capacity and bitrate with synthetic capacity
  traces that are not connected to the tracker or antenna model.

## 2. Identified problem

1. **K3:** the real ground video antenna is the LiteBeam LBE-5AC-Gen2:
   **23 dBi** (DATASHEET, SRC-013; P-014 USER_RECORDED setting). A 23 dBi
   reflector has a far narrower beam than 20°, so the current assumption
   makes the video link almost insensitive to pointing error. The telemetry
   candidate Yagi is **6 dBi, 60° H / 50° V** (DATASHEET, P-015..P-017), not
   10 dBi / 30°. With these values the hypothesis becomes testable: wide
   telemetry beam tolerates tracker error, the narrow video beam does not.
2. **K4:** the coupling that defines the project (D-012) is never run end to
   end: the tracker gets the UAV position over the telemetry link, so a
   telemetry outage ages the position (D-013), the common mount drifts off
   target, the narrow video beam loses gain, capacity falls and the bitrate
   policy reacts. Each piece exists; the chain does not.

## 3. Proposed change

### 3.1 Antenna parameters (K3)

| Parameter | New value | Class | Source / reasoning |
| --- | --- | --- | --- |
| Video ground peak gain | 23 dBi | DATASHEET | SRC-013 |
| Video ground HPBW (az, el) | nominal 12°, Monte Carlo range 9–15° | DERIVED + ASSUMED | Datasheet gives patterns only, no beamwidth number. Approximate aperture relation G ≈ 41253·η/(θ_az·θ_el) (Kraus, LITERATURE, to be added to SOURCE_REGISTRY) with ASSUMED aperture efficiency η = 0.5–0.8 gives 10.2–12.9°; the plotted main lobe reads roughly ±6°. Range widened to 9–15° for reading uncertainty. |
| Telemetry ground Yagi | 6 dBi, 60° H / 50° V | DATASHEET | P-015..P-017 |
| Pattern shape | unchanged parabolic 12·(θ/HPBW)², max 30 dB | ASSUMED | existing `assumedDirectionalGain`; no measured 3D pattern |
| Air video side | Bullet 21 dBm, 3 dBi, 2 dB cable | USER_RECORDED | P-117..P-119, configured values only |

The old 12 dBi / 20° design stays frozen for the closed weeks; Week13 uses a
new versioned config. No closed result is re-scored.

### 3.2 End-to-end interaction experiment (K4)

Chain, all synthetic: UAV trajectory → telemetry position stream (configured
10 Hz, P-028) with outage windows of duration D → position age → hold / CV /
Kalman prediction (Week09 functions) → common tracker SLEW (Week08) →
pointing error of both antennas → gain loss → received power (free-space
budget) → video capacity → Week12 causal adapter → exact fluid queue.

Factors: outage duration D ∈ {0, 1, 2, 5, 10} s; outage timing relative to
the closest-approach / overhead phase; predictor ∈ {hold, CV, Kalman};
trajectories: close fast pass, overhead pass, distant loiter (synthetic,
competition-like). Monte Carlo over HPBW (9–15°), mount boresight offset,
position noise, command latency and outage start (seeded, ≥ 1000 runs per
cell, convergence of the mean checked). Outputs: video pointing loss, time
below each modulation threshold, delivered payload and drops for fixed and
adaptive policies, telemetry margin.

### 3.3 Capacity from received power (OWNER CHOICE)

The datasheet gives receiver sensitivity per modulation (−96 dBm BPSK ½ …
−65 dBm 256QAM ⅚, ±2 dB) but neither the channel width it applies to nor
data rates. Two options:

- **A (recommended): modulation table.** Capacity = MAC efficiency × PHY
  rate of the highest modulation whose sensitivity is met. PHY rates from the
  IEEE 802.11ac MCS table (LITERATURE) scaled to the 10 MHz channel in use
  (P-012), 2 spatial streams ASSUMED, sensitivities shifted −3 dB from the
  20 MHz reference (ASSUMED bandwidth scaling), efficiency 0.6 ASSUMED with
  a Monte Carlo range. Step-shaped, matches how the radio actually adapts.
- **B: Shannon bound.** Capacity = B·log2(1+SNR) × efficiency, noise floor
  from kTB plus an ASSUMED noise figure. Smooth, fewer table assumptions,
  but no real radio reaches it.

Both are TO_BE_VERIFIED against airOS capacity readings on hardware.

### 3.4 Real trajectories (OWNER CHOICE, review K1a)

Optionally replace the synthetic trajectories with GPS tracks extracted from
`00000030.BIN` (B0) and `00000143.BIN` (B1). This needs no RF calibration.
Only a derived trajectory table (time, lat, lon, alt) would be committed; the
raw logs stay uncommitted (repository rule).

## 4. Technical justification

It turns the cross-layer claim of D-012 into a measurable result and replaces
two ASSUMED antennas with DATASHEET values. The expected (not yet shown)
outcome is that prediction matters for the video beam and hardly at all for
the telemetry beam, which is a reportable finding either way.

## 5. Affected files and models

New `config/week13_interaction_design.json`, a capacity-mapping function in
`src/video/` or `src/rf/`, `experiments/week13*`, tests and Python replay,
registry rows for every new parameter, SOURCE_REGISTRY entries for Kraus and
IEEE 802.11ac. Existing functions are reused unchanged.

## 6. Advantages and risks

Advantages: uses existing tested blocks; DATASHEET over ASSUMED values; the
first result that exercises the whole architecture.
Risks: the HPBW is derived, not measured; the capacity mapping adds several
ASSUMED values; synthetic trajectories may still not stress the system
(mitigated by 3.4); all results remain synthetic until hardware data exist.

## K2 (documented, not changed)

The RFD868x → RFD900x choice has no written rationale in the repository, and
902–928 MHz operation in Turkey is not verified against the BTK short-range
device rules. The architecture is unchanged; the question is recorded in
PROJECT_DECISIONS for an owner decision.
