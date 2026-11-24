# Week13: telemetry → tracker → video interaction, Monte Carlo and sensitivity

2026-11-24. ACTIVE; 2026-11-25 CLOSED / PASS for the bounded simulated scope on
owner merge ([result](WEEK13_RESULT.md), [packet](WEEK13_COMPLETION_PACKET.md)). Scope from the accepted
[CP W13 001](../architecture/CHANGE_PROPOSAL_W13_001.md) (owner: accepted,
capacity option A, real trajectories yes). AI-authored (Claude); human review
NOT RECORDED. Inputs ASSUMED / DATASHEET / USER_RECORDED as labelled; approved
RF measurements 0; results SIMULATED.

## Research question

When the telemetry link that feeds the tracker drops out for D seconds, how
much 5 GHz video gain, capacity and delivered payload is lost on the common
pan/tilt mount, how much do position prediction (hold / constant velocity /
Kalman) and the adaptive bitrate policy recover, and how sensitive is the
answer to the uncertain LiteBeam beamwidth?

## Inputs

| Input | Value | Class |
| --- | --- | --- |
| Video ground antenna | 23 dBi; HPBW nominal 12°, MC 9–15° | DATASHEET / DERIVED+ASSUMED |
| Telemetry ground Yagi | 6 dBi, 60° H / 50° V | DATASHEET |
| Air video TX | 21 dBm, 3 dBi, 2 dB cable (Bullet UI) | USER_RECORDED |
| Video channel | 5735 MHz, 10 MHz | USER_RECORDED |
| Receiver thresholds | LBE-5AC-Gen2 sensitivity per modulation, ±2 dB | DATASHEET |
| PHY rate per modulation | IEEE 802.11ac MCS table, 10 MHz, 2 streams | LITERATURE + ASSUMED |
| MAC efficiency | 0.6, MC 0.5–0.7 | ASSUMED |
| Position stream | 10 Hz configured (P-028); age as in D-013 | USER_RECORDED / ASSUMED |
| Tracker | Week08/09 SLEW model, 20°/s pan, 15°/s tilt, 0.25 s latency | ASSUMED |
| Trajectories | B0 `00000030.BIN`, B1 `00000143.BIN` GPS (5 Hz), ground station at the arming point; synthetic close, overhead and distant passes | USER_RECORDED (log) + ASSUMED (station) |

Real-flight geometry from the logs (home as station): B0 range up to 432 m,
azimuth rate p99 15.6°/s and max 23.9°/s; B1 range up to 920 m, max
30.5°/s. Both exceed the modelled 20°/s pan rate at times.

## Data handling (repository rule, WEEK05_NORMALIZED_EXPORT.md)

Coordinate tables are never committed. `scripts/week13_extract_trajectory.py`
(committed) reads a log read-only and writes an ENU table relative to the
arming point OUTSIDE the repository; its SHA-256 and size are committed so a
reviewer can regenerate it. Committed evidence contains only station-relative
quantities (range, azimuth, elevation, losses, rates) and summaries.

## Frozen before scoring

- **Window rule:** from each log, the 120 s armed window with the largest
  95th-percentile azimuth rate (range > 30 m), plus the 120 s window around
  the closest pass with range > 30 m. Chosen by rule, not by result.
- **Outages:** D ∈ {0, 1, 2, 5, 10} s, starting at the window's peak
  azimuth rate (worst case) and at a uniformly random time (Monte Carlo).
- **Predictors:** hold, constant velocity, Kalman (Week09 functions, frozen
  parameters).
- **Monte Carlo:** 200 seeded runs per cell (reduced from the planned
  ≥ 1000 before any result was seen: ~1.1 s per run, 120 cells; see config) over
  HPBW, mount boresight offset, position noise, command latency, MAC
  efficiency, sensitivity tolerance and outage start; mean and 5/50/95 %
  quantiles with batch-mean convergence check.
- **Metrics:** video pointing loss, time below each modulation threshold,
  capacity, delivered payload and drops for fixed 3 Mbit/s and the Week12
  adaptive policy (exact fluid queue), telemetry pointing loss.
- No result is required to favour prediction or adaptation.

## Work items

| | Item |
| --- | --- |
| W13-1 | Trajectory extractor + window rule (Python), hashes recorded |
| W13-2 | `modulationCapacity` (received power → capacity), tests, registry rows |
| W13-3 | Versioned `config/week13_interaction_design.json` and the single-run chain |
| W13-4 | Monte Carlo driver, convergence check, export, independent Python replay of capacity and aggregation |
| W13-5 | Report, Turkish note, completion packet |
