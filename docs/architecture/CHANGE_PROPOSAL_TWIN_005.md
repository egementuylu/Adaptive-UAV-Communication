# CP TWIN 005: a calmer hand and wrong-aircraft spells for the hand operator (V7.3, V7.4)

2026-11-26. **Requested by the owner, 2026-11-26** (see the
[owner decision](../reviews/OWNER_DECISION_20261126_TWIN_005.md)). Written by
Claude (AI). Implemented as the frozen designs `W14-TWIN-V7.3` and
`W14-TWIN-V7.4`; V1–V7.2 and their packs stay frozen and readable.

## 1. Current approach (W14-TWIN-V7.2)

The old competition system with a hand operator (`legacy_manual`, CP W14 003)
aims the dish at what the operator sees (EYE) while the UAV is within the
visual range, and at spoken directions from the ground station (CALLOUT)
beyond it. The hand adds a first-order Gauss–Markov wobble with
σ = 4° and τ = 1 s (ASSUMED), independent on pan and tilt.

## 2. Problems the owner reported

| # | Owner, 2026-11-26 (verbatim) | What it means for the model |
|---|---|---|
| H1 | "el operatörü çok fazla titrasyon yapıyor. daha stabil aynı el hareketleri gibi olması lazım" | 4° with a 1 s correlation time is a fast tremor; a hand holding a dish drifts slowly and is corrected |
| H2 | "bazen uçağı başka bir uçakla karıştırıp anten tuttuğumuzda oldu" | the operator sometimes followed another aircraft; the model had no such event |

## 3. Proposed change

**V7.3 (all 16 V7.2 scenarios, `legacy_manual` only):**

- Hand wobble σ = 2° (the low end of the V3 sweep 2/4/6°), τ = 4 s. Still
  ASSUMED; the V3 sweep remains the way to see the sensitivity.
- Wrong-aircraft spells while the UAV is in sight: Poisson events, on
  average one per 60 s; each lasts 5 s (until the ground station notices and
  corrects); the other aircraft is 15–40° away in azimuth (either side) and
  up to ±5° in elevation; own random stream (nominal seed + 6). That it
  happened is USER_RECORDED; rate, duration and offsets are ASSUMED.
- The twin timeline marks these seconds `operatorMode = WRONG_TARGET`; the
  summary counts spells and their time.

**V7.4 (V7.3 plus one scenario):** with the frozen V7.3 random stream no
spell fell inside the visible part of the two hand-operator windows. The
seed is not changed to make one appear. Instead V7.4 adds one clearly
labelled DEMONSTRATION scenario, `MANUAL_B0_fast_wrongtarget`, with one
explicit spell (start 40 s, 5 s, 30° in azimuth, 2° in elevation, values
inside the V7.3 ranges). It shows the mechanism; it is not a probability
statement.

## 4. Technical justification

- H1: a slower, smaller wobble is the documented low end of the existing
  sweep, not a new value range.
- H2: an event the owner recorded from competitions should be visible in
  the twin; the angular offset is bounded by the visual separation at which
  an operator could mistake one aircraft for another, which is ASSUMED.
- The demonstration scenario is separated from the nominal set so that the
  nominal results remain free of hand-picked events.

## 5. Affected files

`src/tracker/manualOperatorObservations.m`, `experiments/week13InteractionRun.m`,
`experiments/digitalTwinRun.m`, `experiments/twinConfiguration.m` (a derived
configuration's operator overlays its base's), `scripts/runDigitalTwin.m`
(default V7.4), `scripts/week14_twin_audit.py`,
`config/week14_twin_design_v7_3.json` (SRC-051, P-200..P-204),
`config/week14_twin_design_v7_4.json` (SRC-052), tests
`tests/unit/test_twin_v7_3.m`, `scripts/test_week14_v7_3.py`,
`scripts/test_week14_v7_4.py`.

## 6. Advantages and risks

- + The hand operator behaves like the owner's competition experience.
- + All other configurations and scenarios are unchanged (checked: the 13
  non-manual V7.3 timelines equal V7.2, the 16 V7.4 timelines equal V7.3
  byte for byte).
- − Every new value is ASSUMED; a spell's effect depends strongly on range
  (see the WEEK14 appendix).
- − The random spells are a single realisation per scenario; a Monte Carlo
  over seeds would be needed for any statement about how often a spell
  costs the video.
