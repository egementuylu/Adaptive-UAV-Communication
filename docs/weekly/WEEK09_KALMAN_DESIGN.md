# W9 Kalman API and numerical design — V1

2026-11-09, Codex AI. Preimplementation design, not an executed predictor.
Depends on implemented hold/CV slice and pending replay PR91. No merge implied.
Numerical inputs are ASSUMED, outputs DERIVED; GNSS calibration unavailable.
Machine-readable defaults: config/week09_prediction_design.json.

## API and clocks

Planned pure batch causalKalmanPosition(measurementTime_s,arrivalTime_s,
positionEnu_m,decisionTime_s,spec). Same strict real finite double column/shape,
increasing clock, arrival>=measurement, empty-stream and unavailable semantics
as causalPositionBaseline. spec fields q_m2_s3,R_m2,initialPositionVariance_m2,
initialVelocityVariance_m2_s2,initialVelocity_m_s,covarianceUpdate and covariance tolerances are
explicit, mandatory. Reject missing/extra fields to avoid ignored assumptions.
No true-state input. Benchmark defaults fixed in JSON; unit cases may explicitly
override q/R/P0/prior as separately labeled analytical tests, never score tuning.

State x=[E,N,U,vE,vN,vU]' in m and m/s. Updates process newly AVAILABLE records
in measurement order. Each update dt uses successive measurement epochs.
At first available observation initialize x=[z;initialVelocity_m_s] at its measurement time,
P=diag([4,4,4,25,25,25]); position uncertainty is the assumed measurement R=4I.
This initialization consumes that observation ONCE; do not also update it.
General API initializes position covariance from explicit scalar position prior,
not secretly R. velocityInitialized is false with one sample, true after two;
it is a bookkeeping flag, not an observability or confidence guarantee.
Before availability outputs NaN; no zero-pose substitute. All methods may use
the same zero-velocity cold-start assumption, never true velocity.

F=[I,dt*I;0,I], H=[I,0], Q=q*[dt^3/3*I,dt^2/2*I;dt^2/2*I,dt*I].
q=1 m^2/s^3, R=4I m^2; q>=0, R symmetric strictly PD; initial variances>=0.
Use linear solve K=(Pminus*H')/S, S=H*Pminus*H'+R, no inverse.
Pplus=(I-KH)*Pminus*(I-KH)'+K*R*K' (Joseph).
Require symmetric covariance within1e-12*max(1,norm(P,'fro')); symmetrize
P=(P+P')/2 after updates/projections; reject eigmin<-1e-12*max(1,norm(P,2)).
Do not clip eigenvalues, add jitter or silently repair invalid spec values.
All derived values finite or fail explicitly. R symmetry checked before chol;
chol on its symmetrized value must succeed. q and scalar variances finite real
double scalars; velocity prior finite real double3-by-1. Tolerances fixed1e-12,
not caller-tunable relaxation. covarianceUpdate must equal the literal JSON
design string; it does not select arbitrary algorithms. JSON adapter reshapes
initialVelocity_m_s to3-by-1; MATLAB API requires that exact column shape.
Zero R outside domain; low-noise tests use1e-6I.

For each decision project a COPY of the latest corrected state/covariance by
age=decision-latestMeasurement using same F/Q; never feed projection back into
filter. No repeated measurement update at extra output/decision times.
Strict arrival order deliberately excludes out-of-sequence assimilation.

Outputs: available,velocityInitialized,latestObservationIndex,measurementTime_s,
positionAge_s plus positionEnu_m(Mx3),velocityEnu_m_s(Mx3),covariance(6x6xM).
Unavailable covariance and velocity are NaN. Covariance is model-conditional;
no empirical coverage/confidence interpretation of assumed GNSS uncertainty.
Tracker consumes predicted POSITION only; command generation occurs at decision
time, commandLatency applied once downstream, with no actuation look-ahead.

## Analytical oracle and acceptance

Single-axis q=1,R=4, initial z0=100 and velocity0/P=diag(4,25), second z1=110,
measurement dt1: predicted x=[100,0], Pminus=[[88/3,51/2],[51/2,26]].
S=100/3, K=[22/25,153/200], corrected x=[108.8,7.65].
Pplus=[[88/25,153/50],[153/50,2597/400]] (6.4925 velocity variance).
Other axes independent; no arbitrary cross-axis terms.
At decision1.25 after measurement1 arrives, East estimate110.7125.
This explicit oracle uses arrivals[.25,1.25], decisions[.2,.25,1.25].
At.25 first estimate100 (zero-velocity fallback), projected variance includes
elapsed-time Q; internal initialization covariance stays at measurement epoch.

Required tests: hand oracle all covariance blocks; stationary noiseless and
low-noise CV with explicit prior; q0 propagation; finite/symmetric/PSD outputs;
invalid/asymmetric/non-PD inputs; cold start/no observation; irregular measured
vs arrival intervals; dropout projection growth; future-value mutation and
common-decision-grid invariance; changing held/CV must not alter Kalman or RF
specs. Separate Python scalar-axis filter/replay for all experiment rows.
State/covariance oracle tolerances1e-10 absolute for hand case; full replay
state/covariance1e-8 absolute, LOS/pose1e-7deg, RF1e-8dB. Frozen now, not widened
to accommodate failures. No gate or accuracy score until actual execution.

Post-review numerical implementation note: symmetry and PSD inequalities are
evaluated after division by max(1,max(abs(P))). This is algebraically the same
absolute/relative1e-12 bound while avoiding overflow of norms or P-P'. No
parameter/tolerance change. See WEEK09_CLAUDE_DISPOSITION for actual tests.
