# Week 02 Review

Independent Week 2 review. Complete only from actual evidence.

Evidence compiled 2026-10-20 by Claude (AI assistant) from the repository. Human cross-reviews (Student A ↔ Student B) were held face to face and confirmed by Student A on 2026-10-20; detailed minutes are intentionally not kept.

## Gate result

- [x] PASS
- [ ] FAIL — Week 3 blocked

## Deliverables

- [x] `WEEK02_RESEARCH.md` research checkpoint completed — handwritten notes for both students; face-to-face review
- [x] Student A derivation human-reviewed (reviewer: Student B, face to face)
- [x] Student B derivation human-reviewed (reviewer: Student A, face to face)
- [x] `wgs84GeodeticToEcef.m`
- [x] `ecefDeltaToEnu.m`
- [x] `enuToNed.m`
- [x] `enuToAzEl.m`
- [x] `geodeticToAzEl.m`
- [x] `test_geometry.m`
- [x] actual MATLAB output recorded — [WEEK02_UNIT_TEST_RESULTS.txt](WEEK02_UNIT_TEST_RESULTS.txt)

## Exit criteria

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | WGS84 source/constants recorded | PASS | SRC-022 (NGA STND.0036 v1.0.0) and SRC-023 (IOGP 373-07-02) in `SOURCE_REGISTRY.csv`; constants and per-item provenance in `wgs84GeodeticToEcef.m` header |
| 2 | Coordinate/unit conventions frozen | PASS | "Frozen conventions" table in `WEEK02_MASTER.md`; enforced by `arguments` blocks and tests |
| 3 | Geodetic -> ECEF explained/reviewed | PASS (Student A reviewed Student B, face to face) | `weekly_notes/WEEK02_Student_B_Geodesy_Handwritten.pdf` |
| 4 | ECEF -> ENU/NED explained/reviewed | PASS (cross-review, face to face) | Student B notes (ECEF→ENU); Student A notes (ENU→NED) |
| 5 | ENU -> az/el/range explained/reviewed | PASS (Student B reviewed Student A, face to face) | `weekly_notes/WEEK02_Student_A_Geometry_Handwritten.pdf` |
| 6 | Singular cases specified | PASS | `enuToAzEl.m` (vertical axis, zero range, 360° wrap), `ecefDeltaToEnu.m` (poles), `geodeticToAzEl.m` (real-site overflight note); tests `verticalUp/Down`, `zeroRange`, `azimuthWrapStaysBelow360`, `coincidentPoints` |
| 7 | Geometry code contains no future-week logic | PASS | `src/geometry/` contains only the six planned files; no RF/antenna/tracker/Kalman/LQE/MAVLink/video code |
| 8 | Independent unit tests cover required cases | PASS | Cardinal, diagonal, vertical, zero-range, ENU/NED, WGS84 sanity, ECEF→ENU orientation, 4 end-to-end geodetic tests, invalid input (22 tests) |
| 9 | Actual MATLAB output recorded | PASS | R2026a Update 5, 2026-10-14: 22/0/0 and 30/0/0 — `WEEK02_UNIT_TEST_RESULTS.txt`; independent Student B re-run 22/0/0 recorded in `WEEK02_MASTER.md` |
| 10 | Both authors explain/review code | PASS | Face-to-face code explanation and cross-review, confirmed by Student A 2026-10-20 |
| 11 | Reference comparison independent | PASS | Expected values from hand calculations / closed-form geometry (tangent-chord −45°, b = a(1−f), pole El = −atan(a/b)); no project function used to create expected values; no toolbox used |
| 12 | Unresolved questions recorded, not guessed | PASS | Open questions below and in `WEEK02_MASTER.md` |

## Open questions

- MAVLink altitude semantics remain `TO_BE_VERIFIED`; not connected to geometry.
- Real-site vertical overflight returns an arbitrary finite azimuth (E, N ≈ 1e-10 m) instead of NaN; no tolerance added; carry to tracker overhead/keyhole work (Week 8).
- P-007/P-008 provenance follow-up before Week 3 (carried from Week 2 plan).
- AI-use disclosure requirements (carried from Week 1).

## Decision

**PASS — Week 2 closed on 2026-10-20. Week 3 may begin.**

All twelve exit criteria pass. The open questions above are carried forward and do not block Week 3.
