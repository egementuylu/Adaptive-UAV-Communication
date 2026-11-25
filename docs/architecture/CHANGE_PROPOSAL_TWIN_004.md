# CP TWIN 004: a more realistic twin (V4) in three stages

2026-11-25. **ACCEPTED BY OWNER, 2026-11-26** (all three stages; Stage 1 keyhole option a; Stage 3 narrow scope; see the [owner decision](../reviews/OWNER_DECISION_20261126_TWIN_004.md)). Not yet implemented. Written by Claude
(AI) from the 2026-11-25 project analysis
(`Proje toparlama derin analizi`, delivered to the owner). Nothing in this
file changes a model, a config or a result. Each stage below needs its own
owner decision; a stage that is accepted is implemented as a new frozen
design version (`W14-TWIN-V4`, then V5, …), V1–V3 and their packs stay
frozen and readable.

The 14-week plan is closed. This proposal is post-plan work on the
owner's personal development copy of the project.

## 1. Current approach (W14-TWIN-V3)

The twin runs the whole chain (trajectory → az/el → tracker → pointing
error → antenna gain → free-space link budget → modulation/capacity → LQE →
fixed and adaptive video queue) on 16 scenarios. Its arithmetic is
checked (FSPL against ITU-R P.525 values, dB budgets, Gauss–Markov
discretisation, Kalman update; independent Python audit PASS).

## 2. Problems (from the analysis; details in WEEK14_RESULT "Limitations")

| # | Problem | Evidence | Effect |
|---|---|---|---|
| P1 | Video PHY rates assume 2 spatial streams; the Bullet AC has one N-type connector (1 RF chain) | `config/week13_interaction_design.json` `phyRateClass`; Bullet AC datasheet "Antenna Connector: N-Type Connector" | capacity ~2× high (46.8 → 23.4 Mbit/s DERIVED) |
| P2 | One ASSUMED 30 dB pattern floor for both antennas; Yagi datasheet F/B "> 13 dB" | `maxAtten_dB` in the same config; `literature/antennas/ANT-900-YAGI-3EL-6dBi_Datasheet.pdf` | several P95 results equal the floor, not a computed loss |
| P3 | Tilt limit ±80°, keyhole pan-hold at 85° | `tiltMin_deg/tiltMax_deg`, `keyholeElevation_deg` | 80–85°: pan chases azimuth while tilt is saturated |
| P4 | Channel = free space only; no ground reflection, no fading | `freeSpaceLinkBudget` | 35–50 dB margins: LQE saturated, adaptation never acts |
| P5 | Telemetry outage imposed (ASSUMED start/length), not caused by the margin | `week13InteractionRun.m` outage window | the dependency loop is open on the telemetry side |
| P6 | Adapter reads an oracle probe (exact modelled capacity, `probeFactor` 1); LQE does not drive it | `week13InteractionRun.m` probe; CP LQE 001 still PROPOSED | the adaptive policy uses information a real system does not have |
| P7 | No model is tied to the two measured RFD868x flights (`fittingAuthorized` false, RSSI relative-only) | `WEEK05_GATE_STATUS.md` | no measurement–model link at all |

## 3. Proposed change, in three stages

### Stage 1 — parameter corrections (config only, no new physics)

| Item | Change | Class of the new value |
|---|---|---|
| 1a (P1) | PHY rate table = 802.11ac VHT MCS0–8, **1 SS**, 10 MHz (half of the 20 MHz 1 SS table: 3.25 … 39 Mbit/s), MAC efficiency 0.6 unchanged | LITERATURE (IEEE 802.11ac rate table) + DATASHEET (single connector) |
| 1b (P2) | Ground Yagi floor = **13 dB** (datasheet lower bound of F/B), swept 13 / 20 / 30 dB. LiteBeam floor stays 30 dB ASSUMED until a value is read from its datasheet polar plot (TO_BE_VERIFIED), swept 15 / 20 / 30 dB | DATASHEET (Yagi) / ASSUMED + sweep (LiteBeam) |
| 1c (P3) | Make the keyhole consistent with the tilt limit. **Option a:** pan-hold from 80° (= tilt limit). **Option b:** tilt limit 90° (needs the mechanics to allow it). This also needs a decision on CP-L1-002 | ASSUMED (policy) |

Validation: unit tests for the new rate table (MCS0 and MCS8 values),
for the floor parameter per antenna, and for the keyhole boundary; rerun the
twin; the Python audit re-derives capacity and budgets with the new values.
Expected effect: capacities about halve, still ≫ 3 Mbit/s; legacy/hold P95
numbers drop from 30 dB to the new floor where the UAV leaves the main lobe.
Effort: about one day.

### Stage 2 — channel realism and closed loops (new models)

| Item | Model | Variables / units | Sources and classes |
|---|---|---|---|
| 2a (P4) | **Two-ray ground reflection**: PL = −20·log10( λ/(4π) · \|e^{−jkR₁}/R₁ + Γ·e^{−jkR₂}/R₂\| ), R₁ direct, R₂ via the ground image, Γ Fresnel coefficient of a flat ground for the antenna polarisation | λ [m], k = 2π/λ [rad/m], R [m], ground ε_r, σ [S/m] | model: Khawaja et al. 2019 survey; ground constants LITERATURE (ITU-R P.527 class, TO_BE_VERIFIED) / ASSUMED; antenna heights USER_RECORDED or ASSUMED |
| 2b (P4) | **Small-scale fading**: Rician envelope with factor K, time-correlated by a first-order process with coherence time T_c | K [dB], T_c [s] | K: Matolak & Sun A2G campaign (L-band ≈ 12–15 dB, C-band ≈ 27–31 dB; LITERATURE, flown at 520–1952 m, so a geometry mismatch to state); T_c ASSUMED, swept |
| 2c (P4) | **Stress sweep**: extra loss `otherLoss_dB` 0–40 dB to find where the LQE and the adapter actually act | dB | ASSUMED sweep (sensitivity, not a claim about the field) |
| 2d (P5) | **Closed telemetry loop**: a position report arrives only if margin(t) + fade(t) > 0 at its send time; position age and the tracker input follow from the received reports | report rate [Hz], margin [dB] | report rate USER_RECORDED (logs) or ASSUMED; the imposed outage window stays available as a separate scenario family |
| 2e (P6) | **LQE drives the adapter** (realises CP LQE 001): the adapter sees a lagged, noisy throughput measurement instead of the oracle; LQE signal range rescaled so it is not saturated; asymmetric hysteresis and hold times | lag [s], hold times [s], thresholds | structure: OpenIPC adaptive-link (15 % hysteresis, hold-down timers; LITERATURE/open source); values ASSUMED, swept; encoder reaction lag ≥ 1–2 s (user report, TO_BE_VERIFIED by measuring the competition pipeline) |

Validation: unit tests against hand calculations (two-ray: free-space limit
when Γ = 0, first null distance for a given geometry; Rician: sample mean
power and K recovered from a long run; closed loop: age resets only on
delivered reports); twin rerun; audit extended to the new columns. Each new
value enters `PARAMETER_REGISTRY.csv` with its class. Effort: about 2 weeks.

### Stage 3 — first measurement–model link (relative only)

| Item | Method | Output class |
|---|---|---|
| 3a (P7) | Inside each measured flight separately (B0 `00000030.BIN`, B1 `00000143.BIN`), regress the **raw relative RSSI** against 10·log10(d) in blocks, with a floating intercept (no RSSI→dBm mapping needed, the Week06 estimator already supports this). Exclude or regress out banking (roll) periods. Report the slope n and the residual σ per flight, compare with Matolak L-band σ ≈ 2–4 dB | **FITTED (RFD868x)**; never transferred to RFD900x |

This needs a narrow change of the owner decisions "RSSI relative-only" and
`fittingAuthorized=false`: only a relative slope/scatter fit, only for
RFD868x, results labelled as above. Effort: 3–5 days.

## 4. Technical justification

- Stage 1 removes values that contradict the project's own datasheets.
- Stage 2 is the minimum needed for the adaptive half of the chain (LQE,
  QoS, adaptive video) to be tested at all; in free space it never acts.
- Stage 3 is the minimum practice in the A2G literature (fit a log-distance
  model to measurements) and the only way to tie the twin to real data
  without hardware that does not exist yet.

## 5. Affected files

`config/week14_twin_design_v4.json` (new), `config/week13_interaction_design.json`
(read only; V4 overrides), `src/rf/modulationCapacity.m`,
`src/antenna/assumedDirectionalGain.m` (floor per antenna),
`src/tracker/advanceCommonTracker.m` (keyhole), new `src/rf/twoRayPathLoss.m`,
new `src/rf/ricianFading.m`, `experiments/week13InteractionRun.m`,
`experiments/digitalTwinRun.m`, `src/lqe/*`, `src/video/causalBitrateAdapter.m`,
`scripts/week14_twin_audit.py`, tests under `tests/unit` and
`tests/integration`, `PARAMETER_REGISTRY.csv`, `SOURCE_REGISTRY.csv`, new
evidence packs, Studio pin and narrative test after each pack.

## 6. Advantages and risks

| Advantages | Risks |
|---|---|
| Numbers agree with the datasheets | Results of V1–V3 change; old packs stay, but every summary must say which design it uses |
| The adaptive part of the chain is finally exercised | More ASSUMED values (ground constants, T_c, hold times): each needs a sweep, not a single number |
| One honest link to measured data | The relative fit may show that the logs do not follow distance well (dense RF at the competition); that is a result, not a failure |
| Studio can show a real "fixed vs adaptive" difference | More code to understand and explain; staged delivery keeps each step small |

## 7. Decisions requested from the owner

1. Stage 1: accept / reject; for 1c choose option a or b.
2. Stage 2: accept all, accept a subset (name the items), or postpone.
3. Stage 3: allow the narrow relative-only RSSI slope fit on RFD868x, or keep fitting blocked.
4. Status of earlier proposals: CP-L1-001 (implemented on main), CP-L1-002
   (open keyhole policy), CP W14 003 (V3, merged): accept, keep open, or reject.
