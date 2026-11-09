# W9-KALMAN-ANALYTICAL-REPLAY-V1

Pre-export design2026-11-09, Codex AI. Reuse four frozen baseline fixtures
(hand,irregular,stationary,empty),8 observations and17 decisions. Kalman defaults
from W9 frozen JSON; no tuning. Export JSON rows with caseID,decisionTime_s,
available,velocityInitialized,latestObservationIndex,measurementTime_s,
positionAge_s,positionEnu_m(3),velocityEnu_m_s(3),covariance(6x6).
Unavailable numeric fields are JSON null (NaN in MATLAB), flags false/index0.
Separate Python rebuilds the frozen fixtures, replays each decision from scratch
using independent scalar2x2 axis filters and conditional-covariance subtraction.
Audit every field/shape/count with state/covariance abs tolerance1e-8, no rtol.
Test corrupted state/covariance/metadata, unavailable substitution and duplicates.
Clean-source full suites and two exclusive exports; repeated numeric JSON bytes
identical. Source identity metadata/hashes separate from arithmetic validation.
This is an analytical component replay, not the4-case noisy tracker/RF benchmark.
