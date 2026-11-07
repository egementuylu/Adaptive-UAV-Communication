# CP-L1-002 mechanical envelope evidence template

Status: hardware model UNSELECTED; all values UNKNOWN. POLICY OPEN.
No numeric default in this template may be substituted into motor commands.
Owner, actual hardware revision, serial number, controller firmware and date: PENDING.

For each row record value, unit, lower/upper bound, operating conditions,
source tag (MEASURED / DATASHEET / ASSUMED), document URL/file + revision +
page, measurement procedure/instrument/calibration, uncertainty, owner and date.
An ASSUMED value permits synthetic studies only. A datasheet maximum is not
automatically a safe operating limit. Resolve conflicting evidence explicitly.

| Required evidence | Value | Decision affected |
|---|---|---|
| Pan hard stops, home/reference, positive direction | UNKNOWN | Reachable path; reject unreachable targets; recovery route |
| Slip ring present, channels, electrical rating, continuous rotation rating | UNKNOWN | Whether unlimited pan travel is even permissible |
| Cable routing, allowable twist, neutral reference, connector strain | UNKNOWN | Cumulative twist budget and unwind strategy |
| Tilt min/max, collision envelope, forbidden orientations | UNKNOWN | Zenith traversal and candidate rejection |
| Pan/tilt velocity vs load/voltage/temperature | UNKNOWN | Required lead time and tracking feasibility |
| Pan/tilt acceleration/deceleration and emergency stop distance | UNKNOWN | Early-turn ramp and braking guard |
| Antenna/payload inertia and center of mass | UNKNOWN | Torque margin and acceleration derating |
| Gear backlash, compliance and repeatability | UNKNOWN | Deadband; pointing uncertainty and RF penalty |
| Absolute/incremental encoder range, wrap, resolution, update period | UNKNOWN | Observable unwrapped pose and twist state |
| Home/yaw calibration, true-north reference, ENU sign conventions | UNKNOWN | Correct signed turn and physical azimuth |
| GNSS timestamp origin, age limit, transport latency, clock sync | UNKNOWN | Predictive pointing validity and stale-data rejection |
| GNSS/encoder dropout watchdog and safe stop/hold state | UNKNOWN | Inhibit motion on stale/invalid inputs |

Acceptance requires a human-approved envelope, verified coordinate conventions,
and bench tests with independent stop/inhibit protection before any actuator
integration. Current simulation has cyclic pan, rate clipping and unbounded
acceleration; sampled finite differences are not hardware acceleration evidence.
900MHz telemetry and 5.735GHz video remain synthetic RF assumptions; confirm
actual antenna/radio model and rated band separately. No invented RFD868x claim.
