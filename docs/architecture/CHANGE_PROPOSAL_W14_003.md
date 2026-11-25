# CP W14 003: twin V3, a realistic hand operator for the old system

2026-11-25. **ACCEPTED BY OWNER, 2026-11-26** (merged in PR #120; [decision](../reviews/OWNER_DECISION_20261126_TWIN_004.md)). **REQUESTED BY OWNER, 2026-11-25 17:00** ("bunu da düşünerek
ekleyerek devam"). The owner also answered the three questions in §3 the
same day. Written by Claude (AI). The values marked ASSUMED are open for
owner review; changing them requires a new frozen design version.

## 1. Current approach (W14-TWIN-V2, CP W14 002)

The old competition system had no tracker: an operator turned the
LiteBeam by hand. V2 models that operator as **ideal**:

- the operator always sees the UAV (true position, no noise);
- the operator reacts after 1.0 s;
- the operator turns the dish at 30°/s pan and 10°/s tilt;
- the dish does not wobble.

On the logged flights this ideal operator keeps both links up. On the
fast pass it falls up to 15.4 dB behind, yet the video never leaves the
top modulation step.

## 2. Problem (owner, 2026-11-25, USER_RECORDED)

> Eski sistemde kontrol elle olduğu için trackerdaki gibi sabit ve kararlı
> bir şekilde uçağı antene tutamıyorduk. Özellikle de İHA'mız uzaklaştığı an
> havada çok küçük olduğu için gözümüzden kaçabiliyordu.

The owner says two things:

1. **Not steady.** A hand cannot hold the dish on the UAV as steadily as a motor.
2. **Lost from sight.** Far away, the UAV is too small to see, so the operator loses it.

The ideal operator in V2 has neither effect, so V2 overstates how good the
old system was.

## 3. Owner answers (2026-11-25)

| Question | Answer | Class |
| --- | --- | --- |
| Distance at which the UAV was lost from sight | **about 500–800 m** | USER_RECORDED (estimate) |
| What the operator did once the UAV was out of sight | the dish was **aimed on directions given from the ground station** ("yer istasyonundan direktif verilerek yön verildi") | USER_RECORDED |
| Hand wobble size | no measurement: **scan an ASSUMED range** | owner choice |

## 4. Proposed change: design `W14-TWIN-V3` (additive)

V2 stays frozen. Its pack and all 13 scenarios are unchanged, and the
"legacy" configuration (ideal operator) is kept so the two operators can
be compared. V3 adds one configuration, `legacy_manual` (= `legacy` +
`operator`), and three scenarios on the same windows as the legacy ones:
`MANUAL_B1_landing`, `MANUAL_B0_fast` and `MANUAL_SYN_far3km`.

**Operator model.** The model only changes where the pointing information
comes from. The Week09 hold estimator, the Week08 tracker and every RF and
video equation are reused unchanged.

| Effect | Model | Value | Class |
| --- | --- | --- | --- |
| In sight | range ≤ R_vis: the operator follows each GPS fix by eye after the reaction time | R_vis = **650 m** (midpoint), swept 500 / 650 / 800 m; reaction time 1.0 s (V2 value) | USER_RECORDED estimate; ASSUMED |
| Out of sight | Spoken directions from the GCS map, one every T_call. Each direction is the GCS position at that instant, rounded to coarse steps and acted on after the verbal delay | T_call = 3 s; delay = 3 s; az steps 15°, el steps 5° | ASSUMED |
| Stale directions | A newer observation that arrives first makes older pending ones stale; the operator never goes back to an old direction | rule | ASSUMED |
| Hand wobble | First-order Gauss–Markov error on the aimed pan and tilt (independent): e_k = a·e_{k−1} + σ√(1−a²)·w_k, with a = exp(−Δt/τ) | σ = **4°**, swept 2 / 4 / 6°; τ = 1 s | ASSUMED |

The telemetry link is not touched. The old system's telemetry antenna is
omni, and the GCS keeps receiving positions, which is what makes the
spoken directions possible.

**Files**
- `src/tracker/manualOperatorObservations.m`, `src/tracker/gaussMarkovWobble.m`
- optional `opt.operator` in `experiments/week13InteractionRun.m`. Without it the function is unchanged: the telemetry draws are identical and the receive times are the same.
- `base` / `operator` in `experiments/twinConfiguration.m`
- an `operatorMode` column (TRACKER / EYE / CALLOUT) and the `timeOperatorOutOfSight_s` metric in `experiments/digitalTwinRun.m`, written only when the design lists that column
- `config/week14_twin_design_v3.json`
- `scripts/runDigitalTwin.m` (V3 default)
- `scripts/runManualOperatorSensitivity.m` (3 windows × 3 × 3 values × 20 seeds)
- `scripts/week14_twin_audit.py` (V3, independent operatorMode check)
- tests: `tests/unit/test_manual_operator.m`, `tests/unit/test_twin_v3.m`

## 5. Hand calculation (before any V3 output)

Pointing loss model (Week08):
A = min(30, 12(e_az/12°)² + 12(e_el/12°)²).
Old-system video budget: 21 − 2 + 2.6 + 23 = 44.6 dB before path loss.
The top modulation step needs −72 dBm; the video is lost below −99 dBm.

| Item | Value |
| --- | --- |
| FSPL at 5735 MHz: 650 / 921 / 3000 m | 103.9 / 106.9 / 117.2 dB |
| Rx with the dish on target: 650 / 921 / 3000 m | −59.3 / −62.3 / −72.6 dBm |
| Margin to the top step: 650 / 921 / 3000 m | 12.7 / 9.7 / −0.6 dB |
| Margin to video loss at 921 m | 36.7 dB, more than the 30 dB cap: **the video cannot be lost at ≤ 921 m in free space** |
| Mean loss from wobble alone, 2E[e²]·12/144: σ = 2 / 4 / 6° | 0.67 / 2.67 / 6.0 dB |
| Rounding to 15° az (uniform ±7.5°): mean / worst | 1.56 / 4.7 dB |
| Out of sight at 800 m, 20 m/s across the line of sight (1.43°/s) | a 3–6 s old direction is 4.3–8.6° behind; with rounding up to ~16° ⇒ about 20 dB |

**Expectations, written before the run:**
- **B1 landing:** beyond about 650 m the dish runs on spoken directions, and the loss rises to the 10–20 dB range. The video should drop **below the top modulation step for many seconds**, much longer than with the ideal operator, but it **should not be lost**.
- **B0 fast pass (≤ 309 m):** only the wobble matters. Expect a mean loss of a few dB and short excursions.
- **3 km pass:** always out of sight, and there is no margin at the top step. The modulation stays reduced for most of the window. A video loss needs more than 26.4 dB of loss, which is rare.

If these hold, the owner's experience ("we could not hold it steady") shows
up as **lower and fluctuating capacity**, not as video loss. Video loss at
the competition still needs effects outside the model: interference,
multipath and polarisation (CP W14 002 §3).

## 6. Advantages and risks

**Advantages**
- The old system is no longer shown better than it was.
- The tracker's benefit is measured against a realistic operator, not an ideal one.
- Every new input is a swept value or a labelled assumption.

**Risks**
- All operator values except R_vis are ASSUMED, and R_vis is a recollection.
- Re-acquisition is instant, with no search time.
- Callouts are evenly spaced.
- The wobble is Gaussian and not measured.

These are limitations, not results about people. Nothing here is a
measurement. All outputs are SIMULATED, approved measurements = 0.
