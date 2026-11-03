# 14-Week Simulation and Modelling Roadmap

Responsibility target: Student A ~50%, Student B ~50%.

| Week | Primary objective | Core deliverable |
|---|---|---|
| 1 | Repository, source/provenance discipline, environment audit, dB fundamentals | Reproducible project foundation |
| 2 | Pure 3D UAV-GCS geometry, NED/ENU, azimuth/elevation | Geometry library + unit tests |
| 3 | RFD868x measured baseline + common time-series schema | Clean-vs-competition baseline + normalized dataset structure |
| 4 | RF link-budget engine + uncertainty bookkeeping | 868/900 MHz and 5 GHz analytical baselines |
| 5 | Air-to-ground channel-model selection | FSPL -> CI/log-distance + shadowing baseline; optional higher-complexity candidates |
| 6 | Calibration versus held-out validation | Fitted model + RMSE/MAE validation package |
| 7 | 3D antenna patterns, orientation, boresight offsets and common pointing | Link-specific gain-vs-pointing-error models |
| 8 | Tracker dynamics and control | Ideal/delayed/backlash tracker model |
| 9 | Position age, GPS uncertainty and prediction | No-prediction vs constant-velocity vs Kalman benchmark |
| 10 | Telemetry continuity and multi-metric LQE | Filtering + normalization + composite LQE + hysteresis evaluation |
| 11 | Competition video/network baseline + capacity estimator | Fixed 3 Mbps baseline + link-capacity/video-budget model |
| 12 | Bitrate-first adaptive video and QoE | Fixed-vs-adaptive comparison; optional flight-state predictors |
| 13 | Monte Carlo, uncertainty, sensitivity and interaction analysis | Robustness + telemetry/tracker/video interaction study |
| 14 | Multi-fidelity integrated digital twin | Reproducible calibrated and validated final simulation system |

Week gates are mandatory under `PROJECT_RULES.md`: do not implement future-week modules before the current week gate passes. Week 1 passed on 2026-10-07. Week 2 passed on 2026-10-20. Week 3 was closed PASS by the user's explicit transition decision on 2026-11-03, with technical evidence gaps carried forward in WEEK03_REVIEW.md. Week 4 is now ACTIVE / RESEARCH (RF link budget and uncertainty). This is not a claim that all Week 3 evidence gaps were resolved. Week 4 formula implementation/model freeze requires its own human research review; Week 5+ implementation remains blocked.