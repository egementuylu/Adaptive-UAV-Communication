# 14-Week Simulation and Modelling Roadmap

Responsibility target: Student A ~50%, Student B ~50%.

| Week | Primary objective | Core deliverable |
|---|---|---|
| 1 | Repository, source/provenance discipline, environment audit, dB fundamentals | Reproducible project foundation |
| 2 | 3D UAV-GCS geometry, NED/ENU, azimuth/elevation | Geometry library + tests |
| 3 | RFD868x measured baseline analysis | Clean-vs-competition analysis |
| 4 | RF link-budget engine | 868/900 MHz and 5 GHz analytical baselines |
| 5 | Air-to-ground channel models | FSPL/log-distance/shadowing/two-ray/fading library |
| 6 | Channel calibration with measured data | Fitted model + validation metrics |
| 7 | Antenna patterns and joint Yagi/LiteBeam pointing | Gain-vs-pointing-error model |
| 8 | Tracker dynamics and control | Ideal/delayed/backlash tracker model |
| 9 | GPS noise, Kalman/prediction | Predictive-tracking benchmark |
| 10 | Telemetry continuity and LQE | Multi-metric state estimator |
| 11 | Competition video/network baseline model | Fixed 3 Mbps baseline and transport model |
| 12 | Adaptive video and rate-distortion/QoE | Fixed-vs-adaptive comparison |
| 13 | Monte Carlo, sensitivity and joint optimization | Robustness + telemetry/video trade-off |
| 14 | Integrated digital twin and validation package | Reproducible final simulation system |

Week gates are mandatory under `PROJECT_RULES.md`: do not implement future-week modules before the current week gate passes. In Week 1, only the foundation work in `WEEK01_PLAN.md` is approved.
````