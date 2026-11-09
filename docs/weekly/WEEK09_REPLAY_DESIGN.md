# W9-CAUSAL-REPLAY-V1

Preimplementation, 2026-11-09. ASSUMED inputs, DERIVED outputs.
Export four fixtures from WEEK09_BASELINE_DESIGN: hand, irregular, stationary,
empty. Observations.csv columns caseID,index,measurementTime_s,arrivalTime_s,E,N,U.
Decisions.csv columns caseID,decisionTime_s,available,velocityInitialized,
latestObservationIndex,measurementTime_s,positionAge_s,heldE,heldN,heldU,cvE,cvN,cvU.
Hand decisions [0.2,.25,1.24,1.25,1.4]; irregular [0,1,3,4,7,8,20];
stationary [0,2,20] with measurements[0,1],arrivals[0,2],positions[3,4,5];
empty decisions[0,1]. Total8 observation rows and17 decision rows.
Independent Python constructs frozen inputs itself, selects available records
by filtering (not MATLAB cursor), computes CV with measurement dt, and checks
every field including NaN/flags/index; exact schemas and unique identities.
Numeric tolerance1e-12 absolute. Malformed/duplicate/missing/extra rows,
changed clocks/observations, future leakage and altered results must fail.
Export twice from clean tracked MATLAB source to exclusive external paths;
CSV bytes must match. Metadata binds source SHA/tree, design and provenance;
identity authentication is separately recorded via Git hashes, not just format.
No Kalman/benchmark metric/physical accuracy or human independent review claim.
