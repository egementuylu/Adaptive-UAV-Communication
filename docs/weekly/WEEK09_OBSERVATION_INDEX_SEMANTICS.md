# Week9 observation identifiers

2026-11-09 clarification, no schema/data/API change. All timestamps use seconds.

| Field/context | Exact meaning |
|---|---|
| causalPositionBaseline/causalKalmanPosition.latestObservationIndex | 1-based ROW ORDINAL within the supplied filtered case stream;0 if unavailable. Not an original sample ID. |
| baseline replay observations.csv index | 1-based row ordinal within that replay case. |
| comparison observations.csv index | Original0-based integer sample i before dropout; used for frozen noise/arrival formula, not a row ordinal. |
| comparison decision.csv latestObservationIndex | Same1-based filtered stream row ordinal as APIs;0 if unavailable. |

Example: comparison dropout at decision20 has latestObservationIndex16,
measurementTime_s19; the observation at that ordinal has original index19.
Missing original indices8..11 are not renumbered in observations.csv.
To join exported available decisions with observations, use(caseID,
measurementTime_s), which is unique under the strict increasing-time contract.
Do not join latestObservationIndex directly to comparison index. Alternatively
sort that case's observation stream by measurementTime_s and select row ordinal.
Unavailable rows have no join target; do not interpret sentinel0 as sample0.

Future consumers needing explicit original IDs should add a named
latestObservationOriginalIndex under a new declared schema version and new
exports, preserving existing evidence. No Studio/LQE consumer added here.
