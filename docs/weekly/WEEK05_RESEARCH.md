# Week05 — primary-source applicability research

Checked 2026-11-07. Research screening is not model-selection approval.

| Candidate / primary source | Applicability and missing evidence | Decision in this increment |
|---|---|---|
| [ITU-R P.525-5 (11/2024)](https://www.itu.int/rec/R-REC-P.525/en) | Ideal unobstructed free-space baseline; distance is slant range. No terrain, blockage, multipath or antenna effects. Positive distance alone does not establish antenna far field or Fresnel clearance. | Reuse existing exact-SI-c FSPL, no replacement. |
| [ns-3 propagation model documentation](https://www.nsnam.org/docs/models/html/propagation.html#logdistancepropagationlossmodel) | Empirical log-distance trend needs explicit reference loss, reference distance and exponent. Environment, frequency, height, orientation and distance validity must be justified per link. | Synthetic sensitivity only, FSPL anchor; n=2 and n=3 are ASSUMED fixtures, no fitted hardware values. Unlike ns-3 below-reference behavior, this interface rejects d<d0. |
| [MathWorks twoRayChannel](https://www.mathworks.com/help/radar/ref/tworaychannel-system-object.html) | Coherent direct/reflected paths need heights, horizontal geometry, polarization, ground permittivity/conductivity/reflection, roughness and flat-ground/curvature validity. Far-distance d^-4 asymptote alone is not a universal UAV path-loss law. | Deferred; no hidden reflection coefficient or guessed ground constants. |
| [ITU-R P.528-5 (09/2021)](https://www.itu.int/rec/R-REC-P.528/en) and [NTIA reference implementation](https://github.com/NTIA/p528) | Aeronautical VHF/UHF/SHF screening candidate; full review must check version-specific frequency, terminal height, path-distance, polarization and time-percentage domains. Frequency inclusion alone does not establish applicability to this low-altitude site. | No implementation/vendor dependency. Student B must review the full recommendation, input-domain checks and independent validation vectors before proposing adoption. |
| [ITU-R P.452-18 (10/2023)](https://www.itu.int/rec/R-REC-P.452/en) | Interference between stations on Earth's surface above about 100MHz. It is not automatically a desired airborne-link coverage model. Terrain/clutter/path and refractivity/time statistics must be available. | Not selected; separate interference study only if justified. |
| [ITU-R P.1812-8 (09/2025)](https://www.itu.int/rec/R-REC-P.1812/en) | Path-specific point-to-area terrestrial services, 30MHz–6GHz. 900MHz/5.735GHz frequency inclusion does not validate airborne heights or geometry. Requires terrain/clutter and statistical inputs. | Deferred pending domain/input review. Official page warns about superseded -7 short-distance troposcatter errors; do not silently adopt old versions. |

Equations and units:
- FSPL(d,f)=20log10(4*pi*d*f/c) [dB], d [m], f [Hz], c=299792458 [m/s].
- Candidate L(d)=FSPL(d0,f)+10*n*log10(d/d0) [dB], d>=d0>0 [m], n>0 dimensionless.
  d=d0 yields the anchor, n=2 recovers FSPL; n=3 gives +30dB per decade.
  Numerically this is computed as log10(d)-log10(d0) to avoid ratio overflow.
- No random shadowing, uncertainty distribution, calibrated n, received-power,
  capacity or margin output. Heights/LOS are explicit screening metadata, not
  terrain/Fresnel/antenna-far-field validation. Assumed 50m/2m AGL and 100–10000m
  ranges are executable synthetic fixtures only, not flight/hardware assertions.

Measurement readiness: local read-only inspection found 00000030.BIN (22515712
bytes, SHA256 8B51525E6BFA1658176F1A3FAA3B1D89476D9F2494BA6604AC32A8167DB38DAB)
and 00000143.BIN (43298816 bytes, SHA256
367B968691DE9653E12844C85FCE536F0FBE3002DD6F1697EE3458D97F3E76EE) under
E:\Adaptive-UAV-Communication\data\raw\flight_logs. Existence/hash were checked;
no new parser rerun or QA acceptance is claimed. A secondary 00000141.BIN also
exists, not admitted to fitting. No raw log was copied, edited or committed.
See WEEK03_REVIEW.md: B0 ATT/BAT nonmonotonic/implausible timestamps and parser
scope; B1 final RAD; GPS datum/time alignment; firmware/radio encoding and
reset-aware counter semantics remain unresolved. Data availability is not fit eligibility.

Hardware measured sensitivity/mode-specific receiver thresholds are UNKNOWN.
Historical RFD868x logs cannot calibrate untested RFD900x or video equipment.
Before fitting, collect/verify per-link configuration, calibrated RF observations,
position/time/height uncertainty and antenna orientation, and freeze calibration
versus held-out validation partitions. No synthetic result is labeled MEASURED.
