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
          |
  Link metrics / MAVLink
```

## Ground tracker

```text
                  UAV position / prediction
                            |
                     Azimuth / Elevation
                            |
                      Pan / Tilt command
                            |
              +-------------+-------------+
              |                           |
      900 MHz Yagi                 LiteBeam 5AC
       telemetry                     5 GHz video
              |                           |
        Q_telemetry                  Q_video
              +-------------+-------------+
                            |
                       LQE / policy
```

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
