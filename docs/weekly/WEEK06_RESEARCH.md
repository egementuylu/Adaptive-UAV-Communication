# Week06 — research and learning tasks

Current Week6 scope is owner-closed; student learning/review tasks below are
optional opportunities under OWNER_DECISION_20261109_WEEK06_CLOSURE.md, not
mandatory human-review blockers. Scientific measurement restrictions remain.


The roadmap objective is calibration versus held-out validation. This increment
reuses the versioned source screening in WEEK05_RESEARCH and SOURCE_REGISTRY;
it adds metric definitions, not a newly selected propagation model. Registry
source review is not independent human applicability approval.

Student A/owner: explain CI FSPL-anchored versus floating-intercept log-distance
models, units, parameter identifiability and residual sign. Propose the next
synthetic calibration experiment using calibration data only, a fixed holdout
and a known synthetic parameter oracle. Explain why raw RSSI is not path-loss
dB and why historical RFD868x cannot calibrate RFD900x/video hardware.

Student B: independently derive the metric oracle in WEEK06_IMPLEMENTATION;
audit calibration/holdout identity separation and the limits of declared block
labels. Review near-paired RAD observations, correlation and guard adequacy
before proposing an effective-sample or generalisation claim. B1's 402 candidate
holdout rows are not 402 independent validation trials. B0 without recovery has
zero holdout; do not retune the split to obtain a favourable result.

Both: review original Week5 source/applicability, LOS/Fresnel, antenna/height,
firmware semantics, normalization/flags and hardware configuration carry-forward
in OWNER_DECISION_20261109_WEEK05_CLOSURE before model freeze or measured fitting.
Record reviewed versions, equations/units, own explanation and exact SHA. No
new literature check, student execution or acceptance is asserted here.
