# Isolated Digital Twin Studio MVP

Owner request: build and verify a local application in a separate clean clone and feature branch; submit a draft PR, without merge or hardware operation.

This adds an orchestration and visualization layer under `studio/`. Existing scientific functions, parameters, historical evidence and week gates are unchanged. No future scientific algorithm is silently introduced. MATLAB remains the computation environment. The practical backend uses Node/Express rather than FastAPI because Node is available and shares the frontend's reproducible dependency lock; MATLAB runs as a non-interactive process with a fixed wrapper.

The visualization contract is v1 and typed at the server boundary. All scalar values remain associated with model input provenance, source SHA and actual run records. A trusted local API can launch only reviewed experiment IDs and a full test suite; it cannot actuate hardware. Current samples are synthetic assumptions evaluated by existing MATLAB code, not measurements.

Acceptance evidence is in `VALIDATION.md`, exported data and UUID job artifacts. Human code explanation, scientific review and merge approval remain pending. CP-L1-002 policy remains OPEN. This proposal records the implementation scope explicitly authorized by the owner; it is not a model freeze or safety approval.
