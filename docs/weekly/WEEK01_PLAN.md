# Week 01 — Project Foundation, Source Discipline and Environment Audit

## Goal

Create a trustworthy engineering workspace before mathematical implementation starts.

No RF-channel model, tracker, Kalman filter, LQE or adaptive-video implementation is approved in Week 1.

## Student A — Technical Lead (~70%)

- Validate the project architecture against source documents.
- Install / audit MATLAB and required toolboxes.
- Create the parameter-provenance workflow.
- Learn and hand-derive:
  - power vs dB
  - dBm
  - dBi
  - gain/loss arithmetic
- Review all frozen project decisions.
- Approve the repository structure and naming conventions.

## Student B — Validation & Data (~30%)

- Build the source inventory.
- Register all measured datasets.
- Register datasheets and competition documents.
- Place canonical raw logs in the documented local locations.
- Extract the legacy TÜBİTAK ZIP into `legacy/tubitak_video_optimization/`.
- Verify that raw data is not modified.

## Week 1 deliverables

1. Repository initialized.
2. MATLAB environment audit documented.
3. `SOURCE_REGISTRY.csv` completed for currently available sources.
4. `PARAMETER_REGISTRY.csv` started.
5. Canonical dataset metadata completed.
6. Technical Note 001: dB / dBm / dBi written by the students.
7. Raw-data placement verified.
8. Legacy TÜBİTAK project placed in the correct directory.
9. No future-week model implementation.

## Exit gate

Week 1 passes only if:
- measured vs proposed systems are not confused,
- critical parameters have provenance,
- raw data is immutable,
- repository is reproducible,
- students can explain dB/dBm/dBi without AI,
- MATLAB/toolbox availability is known.
