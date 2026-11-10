# Week11 fixed video service-capacity and queue report

2026-11-10 Codex AI. ACTIVE/PENDING;gate OPEN. Synthetic implementation and
experiment executed,not physical calibration or final weekly approval.
Design c3efa33 BEFORE implementation0d30fab. Actual clean source b08ec07:
MATLAB R2026aU5 PCWIN64 203 PASS/0failed/incomplete,exit0;Python3.11.1 209
PASS,exit0. Seven new MATLAB groups and6Python groups;same AI author,
separate arithmetic,not human independent review.
First estimator is explicitly a last-arrived saturated-service probe estimate,
not ordinary-throughput-as-capacity,not LQE->Mbps or PHY/MCS mapping. Production
admission/saturation/clock association still requires actual measurements.

115observations/510decisions/120queue rows/6summaries independently replayed;
both runs'4CSVs byte-identical. Numeric/state/identity/schema/admission corruption
tests pass. Source/config/registry/evidence hashes,full per-test rows,logs and
actual failed setup/export attempts are in
[execution](../../evidence/week11-capacity-queue-20261110/execution.json) and
[manifest](../../evidence/week11-capacity-queue-20261110/manifest.json).
14ASSUMED/TO_BE_VERIFIED parameter rows and hashed internalSRC-033 appended;
original registry Git bytes preserved,IDs unique,source hash resolves.

| Case | Available decisions | RMSE bit/s | Arrived Mbit | Served Mbit | Dropped Mbit | End queue Mbit |
|---|---:|---:|---:|---:|---:|---:|
| healthy | 80/85 | 483735.464898 | 72 | 72 | 0 | 0 |
| bottleneck | 80/85 | 1387804.020746 | 72 | 65.6 | 6.4 | 0 |
| outage/recovery | 80/85 | 2100000 | 72 | 57.6 | 14.4 | 0 |
| missing | 64/85 | 474341.649025 | 72 | 72 | 0 | 0 |
| stale | 63/85 | 495695.759226 | 72 | 72 | 0 | 0 |
| unsaturated | 64/85 | 474341.649025 | 72 | 72 | 0 | 0 |

Full precision [summary](../../evidence/week11-capacity-queue-20261110/summary.csv).
Unavailable RMSE samples excluded EXPLICITLY;coverage reported,not silently
imputed. Lower RMSE in missing case does not establish a better estimator:
mask excludes some samples. Delay/noise/change timing create error even though
fixture probe counts are generated from truth. No fitting or parameter tuning.
Healthy6Mbps truth provides4.8Mbps usable service;fixed payload3Mbps expands
to3.6Mbps demand. 5s2Mbps bottleneck/outage causes queue accumulation and
arrival-first tail-drop. Bounded queue conservation holds every row. Peak
post-service queue5.6/7.2Mbit respectively;healthy0. Recovery drains end queues
to0. No universal buffer sizing recommendation follows from these assumptions.

Queue is interval-discrete and arrival-before-service,not exact continuous
fluid;changing timestep changes admission/drop. clearanceTime is hypothetical
Qend/service,Inf during positive-backlog outage,not measured packet latency.
Residual is right-censored until drained,not automatically lost. No packets,
codec frames,PSNR/SSIM,server decode or QoE model. Physical actual delay/loss
remains unknown;buffer results cannot validate the aircraft network.
Queue uses truth service independently of estimate to isolate fixed-rate
overload;no estimator-driven adaptive controller. Telemetry separate,not
subtracted. LQE_V integration/Week12 bitrate actions NOT IMPLEMENTED.

Human reviews optional/NOT DONE where absent;full audit is same-AI provenance.
Generic runner Week6 footer historical,not weekly gate. Failures before final
clean run are retained,not PASS. Known real owner settings/video are separate
USER_RECORDED evidence;no calibration admission. Measurements0,fitting BLOCKED,
CP-L1-002 OPEN,CP-LQE-001 NOT ACCEPTED/NOT IMPLEMENTED. No new Studio adapter
needed for this scientific slice;prior packaged201sample lifecycle remains
separate evidence. Week11 closure still needs distinct owner disposition.
