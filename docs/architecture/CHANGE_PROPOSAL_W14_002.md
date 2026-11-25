# CP W14 002: twin V2, the old system and a video-degradation case

2026-11-25. **ACCEPTED BY OWNER, 2026-11-25** ("Kabul, uygula"; LiteBeam was
**turned by hand** in the old system; polarisation loss **not** modelled,
recorded as a limitation). See the amendment at the end. Written by Claude (AI) after the
owner asked to add a scenario where the video link degrades
("C) ekle", 2026-11-25), and supplied the old-system antennas in the same
message.

## 1. Current approach

`W14-TWIN-V1` has eight scenarios, all with the proposed system: an RFD900x
link through a 6 dBi Yagi, and a 23 dBi LiteBeam on the common tracker. In
all eight, and in all 24 000 Week13 runs, the video capacity never fell below
the 3.6 Mbit/s wire rate. The camera feed in the Studio would therefore
never degrade, and the "old system → problem" story has no scenario of its
own.

## 2. New information from the owner (2026-11-25, USER_RECORDED)

| Item | Old (competition) system |
| --- | --- |
| Ground telemetry antenna | RFD868x stock straight antenna (photo supplied). P-051 already records "stock small straight antennas"; SRC-006 §8.3 lists a **2 dBi** straight monopole and a 3 dBi dipole |
| Air telemetry antenna | RFD868x stock right-angle stub antenna (photo supplied), gain not stated |
| Ground video antenna | LiteBeam (the same 23 dBi LBE-5AC-Gen2 class) |
| Air video antenna | Bullet AC + **Foxeer Lollipop 5.8 GHz, 2.6 dBi** (photo supplied) |
| Tracker | none. The common tracker is this project's proposal; how the LiteBeam was aimed is not stated (see question Q2) |

Two observations to verify, not yet modelled:

- The Bullet UI value used since Week13 is a 3 dBi air antenna (P-117..P-119).
  The physical antenna is 2.6 dBi. The 0.4 dB difference is below the
  Monte Carlo spread.
- Foxeer Lollipop antennas are sold as circularly polarised (RHCP). The
  LiteBeam is linearly polarised. A circular-to-linear link loses about
  **3 dB** (LITERATURE; to be verified for this exact antenna). This effect
  is in the review's list of missing physics.

## 3. What a degradation needs (hand calculation, existing model)

Video is out when Prx < −99 dBm (BPSK ½ threshold −96 − 3 dB, nominal).
With the dish at the 30 dB attenuation cap:

    45 − FSPL(d) − 30 < −99  →  FSPL(5735 MHz) > 114 dB  →  d > ≈ 2.1 km

With 10 dB of pointing loss the same holds only beyond about 21 km. At the
logged competition ranges (≤ 0.9 km), free-space pointing loss alone cannot
starve the video, not even with a fixed antenna. This is an honest result.
The video problems seen at the competition are therefore more likely
caused by effects the model does not have: interference in a dense RF
environment, multipath, body shadowing, and polarisation. The Studio
story will say so.

## 4. Proposed change: design `W14-TWIN-V2` (additive)

V1 stays frozen and its pack unchanged. V2 adds a configuration switch and
five scenarios. No existing model equation changes.

**Old-system configuration ("legacy"):**

- **Telemetry:** 868 MHz, 30 dBm (P-008, USER_RECORDED); ground stock
  antenna 2 dBi omni (DATASHEET listing, model TO_BE_VERIFIED); air stub
  antenna 2 dBi (ASSUMED); threshold −96 dBm at 200 kbit/s (P-037, SRC-006).
  Omni = no pointing loss: the existing pattern with `maxAtten_dB = 0`.
- **Video:** the LiteBeam has a **fixed pose**: no tracker, so pan/tilt rate
  = 0 and the initial pose is the field-centre direction (ASSUMED, Q2). The
  air antenna is the Lollipop at 2.6 dBi (USER_RECORDED). Polarisation loss
  is 0 by default (Q3).

**New scenarios:**

| ID | Configuration | Track | Outage | Purpose |
| --- | --- | --- | --- | --- |
| `LEGACY_B1_landing` | legacy | B1 window | n/a | The old system on the real competition flight |
| `LEGACY_B0_fast` | legacy | B0 fast window | n/a | The old system on a fast pass |
| `LEGACY_SYN_far3km` | legacy | synthetic line, 3 km offset | n/a | A fixed dish loses the UAV at range: video out |
| `SYN_far3km_hold_out60` | proposed | same line | 60 s, hold (amended, was 10 s) | The tracker loses the UAV during an outage: video degrades, and the adapter steps down |
| `SYN_far3km_kalman_out60` | proposed | same line | 60 s, Kalman (amended) | Prediction keeps the dish on target |

The 3 km line is a stress geometry beyond the logged flights. It is labelled
as such and makes no claim about the competition area. The same audit,
the same tests and one more hand-value test (video out at 3 km with the dish
at the cap) are added.

## 5. Affected files

New: `config/week14_twin_design_v2.json`, scenario/legacy handling in
`digitalTwinRun` / `runDigitalTwin` (version argument), tests, a new pack
`evidence/week14-twin-v2-…`, registry rows for the new parameters, and an
appendix to WEEK14_RESULT. Unchanged: V1 config, V1 pack, and every
Week08–13 model.

## 6. Advantages and risks

- **Advantages:** the Studio can show the old system, the problem and
  the cost of a lost track with real numbers. The adaptive policy is
  exercised for the first time. The legacy runs answer a real question:
  could pointing alone explain the competition video problems? The
  free-space answer is no.
- **Risks:** the 3 km geometry is artificial. The legacy antenna gains and
  the fixed aim are partly ASSUMED. Polarisation, if switched on, is a new
  physical effect from literature, not a measurement.

## Questions for the owner

- **Q1:** accept V2 with the five scenarios above?
- **Q2:** in the old system, was the LiteBeam fixed (aimed once at the field)
  or turned by hand during the flight? The default proposed here is fixed,
  aimed at the field centre.
- **Q3:** include the 3 dB circular-to-linear polarisation loss? It would
  apply to the legacy scenarios, and to the proposed system too if it keeps
  the Lollipop. The default proposed here is no; it stays a flagged
  limitation.

## Owner answers and amendment before any output (2026-11-25)

- Q1 accepted. Q2: the LiteBeam was **turned by hand**. The legacy video
  pose is therefore modelled as a human operator, not as a fixed dish:
  the operator sees the UAV (true position, no GPS noise, unaffected by a
  telemetry outage), reacts after 1.0 s, and turns at up to 30°/s pan and
  10°/s tilt with no backlash. All of these values are ASSUMED. Legacy
  telemetry uses the omni stock antennas (no pointing loss). Q3:
  polarisation is not modelled; it is recorded as a limitation.
- **Outage length for the 3 km pass: 10 s → 60 s.** A hand calculation done
  before any twin output showed that a 10 s hold at 3 km sweeps only about
  3.8° (1.2 dB), and a 30 s hold about 11° (10.9 dB, still a capacity of at
  least 23 Mbit/s). Neither would starve the video. A 60 s hold starting at
  30 s gives up to the 30 dB cap and about 13 s with the video out. This is
  the purpose of the scenario, so 60 s is used. Finding: in free space the
  dependency loop limits itself. Where the angular error is large (close in),
  the margin is large; where the margin is small (far out), the angular
  error grows slowly. Only a long outage at long range starves the video.
