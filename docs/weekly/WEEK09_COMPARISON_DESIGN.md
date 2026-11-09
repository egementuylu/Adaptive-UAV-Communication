# W9-PREDICTION-COMPARISON-V1

Frozen preimplementation benchmark, 2026-11-09, Codex AI. All hardware/GNSS/RF
inputs ASSUMED. No random draws, fitting, winner requirement or scored result.
Depends on WEEK09_KALMAN_DESIGN and config/week09_prediction_design.json.

## Truth, observations and information equality

ENU metres with GCS at origin, t seconds in[0,20]. Four named cases:
- stationary: [1000,200,100].
- cv: [1000+10*t,200-2*t,100+t].
- maneuver: [1000+8*t+0.4*t^2,200-3*t,100+0.2*t^2].
- dropout: same truth as cv, omit measurements with original indices8..11.

Measurement times i=0..20 seconds, observation truth(t_i)+error(i) where
error(i)=[2*sin(0.7*i),cos(0.4*i),0.5*sin(0.3*i)]m, angles radians.
Original i retained through dropout; arrivals=i+0.25+0.05*mod(i,3).
These deterministic disturbances are not draws from R=4I and do not establish
calibrated covariance/coverage. All three methods receive identical arrays.
No tuning, warm-up exclusion, truth injection, future samples or shared filter
state. Kalman parameters exactly those frozen in JSON. Methods hold/CV/Kalman.

Decision times j/5,j=0..100; output times k/10,k=0..200. This integer-index
definition prevents accumulated floating-point schedule drift. Predict only to
decision time. Missing prediction means NO command generated, not command0.
First available command is at0.4; physical tracker initially remains at the
same fixed pose80deg pan/5deg tilt for every method. Include this acquisition
period in RF metrics. Retain unavailable decision rows with NaNs/false flags.
Each method independently controls its own otherwise identical common mount.

Truth-derived LOS/range at output timestamps drives evaluate-only geometry/RF;
estimated positions drive command az/el at decision times ONLY. Never use true
LOS as command fallback. RF range is true physical separation, not estimated
range. Pure enuToAzEl is reused, not altered. Explicit nonfinite/zero-range
estimates unavailable/rejected; no fabricated pose. Baseline fixtures have no
vertical crossing; keyhole policy validation is not part of this benchmark.

Tracker SLEW with JSON limits/latency/backlash and shared initial motor/output;
no IDEAL variant in method scoring. Separate link patterns/RF fixed by JSON;
no receiver threshold, outage, capacity or QoS claim. Telemetry900MHz, video
5.735GHz; these assumed values do not represent measured project equipment.

## Export and metrics contract

observations.csv: caseID,index,measurementTime_s,arrivalTime_s,E,N,U.
80 rows:3*21+17. decision.csv: caseID,method,decisionTime_s,available,
velocityInitialized,latestObservationIndex,measurementTime_s,positionAge_s,
truthE,truthN,truthU,estimateE,estimateN,estimateU,velocityE,velocityN,velocityU,
positionError_m,losSeparation_deg and P11,P12,... upper-triangle21 elements.
1212 rows=4*3*101. Hold velocity unavailable; CV zero at cold-start and finite
difference thereafter; covariance only Kalman, others NaN. Unavailable errors
and estimates NaN. positionError is Euclidean3D, not axiswise RMSE.

Post-review semantic clarification, no schema/data change: observation index
is original0-based sample i; latestObservationIndex is1-based row ordinal in
the supplied filtered case stream,0 if unavailable. Join available records by
(caseID,measurementTime_s), not by equating these indices. See
[index semantics](WEEK09_OBSERVATION_INDEX_SEMANTICS.md).

tracker.csv: caseID,method,link,time_s,truthAz_deg,truthEl_deg,range_m,
pan_deg,tilt_deg,motorPanUnwrapped_deg,motorTilt_deg,outputPanUnwrapped_deg,
commandAge_s,keyholeActive,poseError_deg,gain_dBi,attenuation_dB,pathLoss_dB,
rxPower_dBm. 4824 rows=4*3*2*201. keyholeActive is truth LOS-region diagnostic,
not delayed actuator hold duration. commandAge and positionAge never conflated.
Observation age at RF output is not approximated using commandAge.

decision-summary.csv (12 groups): caseID,method,totalRows,availableRows,coldStartRows,
positionRmse_m,positionMae_m,positionMax_m,losMean_deg,losMax_deg,ageMean_s,ageMax_s.
Available rows only for numeric metrics, retain counts; all cold-start included.
RF-summary.csv (24 groups): caseID,method,link,sampleCount,poseMean_deg,poseMax_deg,
attenuationMean_dB,attenuationMax_dB,rxMean_dBm,rxMin_dBm. Sample-weighted,
not continuous-time guarantees. No benefit threshold or superiority exit test.

Separate Python replay regenerates frozen truth/observations, causal estimates,
Kalman/covariances, tracker and both links; checks ALL fields and group summaries
using frozen tolerances in Kalman design. Strict headers, counts, identities,
finite/unavailable semantics; reject altered inputs/results, dropped/duplicated
rows, future leakage, clock mixups and tampered statistics. Tracked exclusive
summary generator may write only after raw-row audit, never overwrite evidence.
Full clean MATLAB/Python suites; two exclusive exports with byte-identical CSVs;
source/tree identities, source-blob hashes, full logs/results and manifest.
Grid-invariance diagnostic reruns outputs at k/20 with SAME commands and checks
common timestamps; decisions unchanged. It is a validation test, not new score.
Video-spec mutation must leave mount and telemetry unchanged. These checks
must actually execute before claiming criterion PASS.

## Disposition

Historical preimplementation checkpoint (superseded only in execution status
by WEEK09_COMPARISON_REPORT; frozen numerical design above unchanged):
Design exists; implementation/benchmark NOT RUN. Baseline MATLAB165/Python185
are prior entry evidence, never Kalman/benchmark PASS. Student roles suggested;
no student signature or corrected-head Claude review invented. Week9 gate OPEN;
explicit closure remains separate. Measured fitting BLOCKED,observations0,
hardware applicability unestablished,CP-L1-002 OPEN,Studio pin unchanged.
