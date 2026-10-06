# System Architecture Freeze — Week 1

## Historical measured telemetry

RFD868x only.

## Proposed telemetry

```text
[Autopilot / Cube Orange+]
          |
       MAVLink
          |
       RFD900x
       /      \
 diversity UAV antennas
          |
       900 MHz RF
          |
   Ground RFD900x
      /        \
 Yagi (tracker)  ~3 dBi omni/dipole
                 (DESIGN CONCEPT)
          |
  Link metrics / MAVLink
```

Ground RFD900x second antenna path: approximately 3 dBi omni/dipole fallback / diversity path. Status: **DESIGN CONCEPT** (Week 1 handoff, SRC-020). The exact antenna is not selected — see `P-019`. Exact diversity/fallback behavior depends on modem configuration and firmware and remains **TO_BE_VERIFIED**. This is not a guaranteed software-selectable antenna switch; no deterministic switching policy is frozen or implemented in Week 1.

## Ground tracker

```text
             GNSS / Cube-derived state
          position + velocity + timestamp
                        |
                  MAVLink telemetry
                        |
               Ground reception
                        |
             GCS / Tracker Gateway
                        |
              Position freshness
           T_age = t_now - t_position
                        |
         Prediction layer (bypassed until W9)
        No prediction / CV / Kalman
                        |
             Pure geometry module
                Azimuth / Elevation
                        |
               Tracker dynamics
                        |
             Common pan / tilt pose
                 /              \
                /                \
       900 MHz branch          5 GHz branch
       boresight offset        boresight offset
       Yagi 3D pattern         LiteBeam pattern
       pointing error          pointing error
       antenna gain            antenna gain
                \                /
                 \              /
                   Link metrics
                        |
             validation / decoding
                        |
                      LQE
                        |
                Capacity estimate
                        |
       telemetry/control safety budget
                        |
                 video capacity
                        |
            adaptive video policy
```

The agreed boundary delivers Cube-derived position information through the **GCS Interface / Tracker Gateway** to the common tracker. The GCS UI/interface is being redesigned from scratch: its internal implementation, transport, packet format, threading and tracker-command protocol are **TO_BE_DEFINED**. The exact MAVLink position message is **TO_BE_VERIFIED**; no message identity or separate ground estimator is frozen here. The telemetry leg is historical **RFD868x** for competition evidence and proposed **RFD900x** for future design studies.

Tracker input is the position received through this chain, not ideal instantaneous UAV ground truth. End-to-end delay, message loss and age of the last received position are future modelling considerations; their values and stale-data behavior remain **TO_BE_VERIFIED** / **TO_BE_DEFINED**. GNSS configuration rate, configured MAVLink stream rate and actual tracker delivery rate are distinct. This boundary clarification adds no RF, tracker, LQE or video implementation and does not change the Week 1 gate or responsibility split.

### Historical competition configuration evidence

`SRC-021` preserves the uploaded `parametre.param` byte-for-byte at `data/raw/config_snapshots/competition/OrangeCubePlus.param`. It is a **USER_RECORDED** competition Orange Cube+ configuration snapshot, not an RF performance measurement or a proposed RFD900x configuration. Capture date, firmware version, runtime behavior and correspondence to a particular flight log remain **TO_BE_VERIFIED**.

`P-020` through `P-034` register only communication/tracker-relevant settings. `SNAPSHOT_VALUE_VERIFIED` means the raw value was checked against the file, not that its firmware interpretation or operational effect was verified. Enum meanings are left **TO_BE_VERIFIED** except for explicitly labelled **LITERATURE** serial mappings; those mappings use [ArduPilot serial-manager documentation in source](https://github.com/ArduPilot/ardupilot/blob/master/libraries/AP_SerialManager/AP_SerialManager.cpp) and still require matching to the historical firmware. In particular, `SERIAL1_BAUD=57` is a device code documented as 57600 baud, not 57 baud and not the RF air rate. `GPS1_RATE_MS=200` and `MAV1_POSITION=10` do not establish fresh position delivery at 10 Hz to the tracker.

## Video baseline

```text
Camera
  -> 1280x720 @ 30 fps
  -> H.264 encoder (~3 Mbps target)
  -> h264parse
  -> MPEG-TS
  -> UDP multicast
  -> 5 GHz radio link
  -> ground network
  -> VLC / FFplay-compatible playback
```

## Explicit exclusions

- LTE is not part of the final architecture.
- Historical RFD868x logs are not evidence of RFD900x performance.
- Generic WLAN simulation is not to be described as an exact airMAX simulation.

### Position freshness and prediction boundary

Position information is time-dependent evidence rather than instantaneous UAV ground truth.

The primary freshness metric is:

`T_age = t_now - t_position`

Configured GNSS rate, configured MAVLink stream rate, packet arrival rate and usable-position age are different quantities.

Week 2 computes geometry only. Prediction is introduced later as an external layer so the geometry functions remain deterministic and independently testable.

Week 9 will compare no prediction, constant-velocity extrapolation and Kalman-based prediction.

### Link-specific pointing model

Both directional antennas share the same mechanical pan/tilt platform, but they do not necessarily share an identical effective boresight.

Future models therefore support separate calibration terms for the telemetry and video links.

Conceptually:

`e_900 = f(tracker_pose, LOS, calibration_900)`

`e_5G = f(tracker_pose, LOS, calibration_5G)`

The corresponding gain losses are evaluated independently because the two antennas have different radiation patterns and beamwidths.

Calibration values remain `TO_BE_VERIFIED` until evidence exists.

### LQE data semantics

Radio telemetry must preserve raw observations separately from decoded or derived quantities.

Example dataset fields may include:

- `rssi_raw`
- `rssi_decoded`
- `rssi_decode_method`
- `rssi_decode_source`
- `radio_model`
- `firmware`

Cumulative radio counters must be converted to interval changes or rates before use as dynamic link-quality features.

The baseline LQE remains transparent and interpretable:

`metrics -> filtering -> normalization -> composite score -> hysteresis -> GOOD/MARGINAL/BAD`

### Capacity-aware video policy

The adaptive-video path does not map RSSI directly to encoder bitrate.

The intended abstraction is:

`LQE -> available-capacity estimate -> protected telemetry/control budget -> video budget -> encoder action`

The initial controller changes bitrate only.

Additional encoder controls such as GOP, FPS and resolution are later extensions.

### Multi-fidelity modelling

The primary simulator remains MATLAB/Simulink.

High-fidelity electromagnetic or ray-tracing tools may later provide reference data for selected scenarios, but they are not required for the baseline digital twin.

AERPAW and other external datasets are benchmark/model-validation resources and must not be presented as measurements of the project's own hardware.