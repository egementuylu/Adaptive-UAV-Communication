"""Frozen Week8 arithmetic replay. Codex AI; not independent human review.

Standard library only. Does not call MATLAB. Explicit checks survive -O.
This checks declared arithmetic, not source authenticity or hardware accuracy.
"""
import csv
import json
import math
import pathlib
import re
import sys

SCALAR_HEADER = ['sequenceID', 'step', 'motor_deg', 'previousOutput_deg', 'output_deg', 'halfWidth_deg']
SUMMARY_HEADER = ['caseID', 'mode', 'link', 'sampleCount', 'meanPoseError_deg', 'maxPoseError_deg', 'meanAttenuation_dB', 'maxAttenuation_dB']
TRACKER_HEADER = ['caseID', 'mode', 'link', 'time_s', 'losAz_deg', 'losEl_deg', 'range_m',
                  'pan_deg', 'tilt_deg', 'motorPanUnwrapped_deg', 'motorTilt_deg',
                  'outputPanUnwrapped_deg', 'commandAge_s', 'poseError_deg',
                  'gain_dBi', 'attenuation_dB', 'pathLoss_dB', 'rxPower_dBm']
HAND = [0, 1, 2, 3, 5, 4, 3, 1, -1, -4, -4]
SEQUENCES = [('hand', HAND, 2, 0), ('mirror', [-x for x in HAND], 2, 0),
             ('repeat', [0, 1, 1, 3, 3], 2, 0),
             ('fractional', [0, .25, .5, .25, 0, -.5], .25, .25),
             ('large', [0, 100, -100, 100], .25, 0), ('zero', HAND, 0, 0)]
CASES = [
    ('wrap_reversal', [350, 370, 390, 360, 340, 380], [10, 20, 30, 10, -10, 20]),
    ('tilt_stops', [350, 355, 360, 365, 350, 340], [10, 90, -90, 90, -90, 0]),
    ('keyhole', [350, 370, 550, 530, 370, 350], [10, 86, 90, 86, 30, 10]),
    ('fractional_arrival', [350, 355, 330, 375, 345, 365], [10, 12, 8, 25, -5, 15])]
TIMES = [0, 1, 2, 3, 4, 6]


def require(ok, message):
    if not ok:
        raise ValueError(message)


def play(x, previous, width):
    # Independent branch formulation: slack until the motor/output gap exceeds b.
    if x - previous > width:
        return x - width
    if previous - x > width:
        return x + width
    return previous


def scalar_expected():
    rows = []
    for name, inputs, width, initial in SEQUENCES:
        y = initial
        for i, x in enumerate(inputs, 1):
            previous = y
            y = play(x, y, width)
            rows.append(dict(zip(SCALAR_HEADER, [name, i, x, previous, y, width])))
    return rows


def interp(values, t):
    if t >= 6:
        return values[-1]
    for i in range(5):
        if TIMES[i] <= t <= TIMES[i+1]:
            f = (t-TIMES[i])/(TIMES[i+1]-TIMES[i])
            return values[i] + f*(values[i+1]-values[i])
    raise ValueError('time outside frozen design')


def clamp(x, lo, hi):
    return min(hi, max(lo, x))


def sin(x):
    return math.sin(math.radians(x))


def cos(x):
    return math.cos(math.radians(x))


def direction(a, e):
    return (sin(a)*cos(e), cos(a)*cos(e), sin(e))


def dot(a, b):
    return sum(x*y for x, y in zip(a, b))


def separation(a, b):
    cross = (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])
    return math.degrees(math.atan2(math.sqrt(dot(cross, cross)), dot(a, b)))


def angular_loss(az, el, width_az, width_el, cap=30):
    return min(cap, 12*((az/width_az)**2+(el/width_el)**2))


def link_numbers(pan, tilt, az, el, video):
    u = direction(az, el)
    f = direction(pan, tilt)
    right = (cos(pan), -sin(pan), 0)
    up = (-sin(pan)*sin(tilt), -cos(pan)*sin(tilt), cos(tilt))
    x, y, z = dot(u, f), dot(u, right), dot(u, up)
    offset = 5 if video else 0
    along = cos(offset)*x+sin(offset)*y
    lateral = -sin(offset)*x+cos(offset)*y
    da = math.degrees(math.atan2(lateral, along))
    de = math.degrees(math.asin(clamp(z, -1, 1)))
    width_az, width_el, peak, frequency = (20, 20, 12, 5.735e9) if video else (30, 30, 10, 900e6)
    loss = angular_loss(da, de, width_az, width_el)
    gain = peak-loss
    pathloss = 20*math.log10(4*math.pi*1000*frequency/299792458)
    return gain, loss, pathloss, 20+gain-pathloss


def tracker_expected(step=.1):
    rows = []
    for name, az, el in CASES:
        for mode in ('ideal', 'delayed', 'play'):
            x, z, y, w = 350., 10., 350., 10.
            current, event, active = 0., 0, None

            def advance(stop):
                nonlocal x, z, y, w, current
                dt = stop-current
                if active is not None:
                    target = x if abs(el[active]) >= 85 else az[active]
                    delta = (target-x+180) % 360-180
                    x += clamp(delta, -20*dt, 20*dt)
                    z += clamp(clamp(el[active], -80, 80)-z, -15*dt, 15*dt)
                    y = play(x, y, 2)
                    w = play(z, w, 1)
                current = stop

            for k in range(round(8/step)+1):
                t = k*step
                la, le = interp(az, t), interp(el, t)
                age = float('nan')
                if mode == 'ideal':
                    if abs(le) < 85:
                        x = la % 360
                    z = clamp(le, -80, 80)
                    p, q, age = x % 360, z, 0.
                else:
                    while event < 6 and TIMES[event]+.25 <= t:
                        advance(TIMES[event]+.25)
                        active, event = event, event+1
                    advance(t)
                    if active is not None:
                        age = t-TIMES[active]
                    p, q = (y % 360, w) if mode == 'play' else (x % 360, z)
                motor = (x, z, y) if mode == 'play' else (float('nan'),)*3
                error = separation(direction(la, le), direction(p, q))
                for video in (False, True):
                    values = [name, mode, 'video' if video else 'telemetry', t, la, le, 1000,
                              p, q, *motor, age, error, *link_numbers(p, q, la, le, video)]
                    rows.append(dict(zip(TRACKER_HEADER, values)))
    # MATLAB exports one link's entire series at a time; identity, not ordering,
    # matches each row. Duplicate identities must still fail.
    return rows


def read_rows(file, header):
    with file.open(newline='', encoding='utf-8') as stream:
        reader = csv.DictReader(stream)
        require(reader.fieldnames == header, 'Unexpected CSV header')
        rows = list(reader)
    require(all(None not in row and all(v is not None for v in row.values()) for row in rows),
            'Extra or missing CSV cells')
    return rows


def compare(actual, expected, identity):
    require(len(actual) == len(expected), 'Unexpected row count')
    def key(row):
        return tuple(row[k] if k in ('sequenceID', 'caseID', 'mode', 'link') else
                     round(float(row[k]), 10) for k in identity)
    lookup = {}
    for row in actual:
        k = key(row)
        require(k not in lookup, 'Duplicate row identity')
        lookup[k] = row
    for exp in expected:
        k = key(exp)
        require(k in lookup, 'Missing row identity')
        row = lookup[k]
        for field, value in exp.items():
            if isinstance(value, str):
                require(row[field] == value, 'Wrong identity '+field)
                continue
            observed = float(row[field])
            if math.isnan(value):
                require(math.isnan(observed), 'Expected unavailable '+field)
            else:
                tol = 1e-7 if field == 'poseError_deg' else 1e-9
                require(math.isfinite(observed) and abs(observed-value) <= tol,
                        f'{k} {field}: {observed} != {value}')



def summarize(rows):
    """All samples, including acquisition/reversal; no temporal weighting."""
    groups = {}
    for row in rows:
        key = tuple(row[k] for k in ('caseID', 'mode', 'link'))
        groups.setdefault(key, []).append(row)
    result = []
    for key, group in groups.items():
        pose = [float(r['poseError_deg']) for r in group]
        attenuation = [float(r['attenuation_dB']) for r in group]
        result.append(dict(zip(SUMMARY_HEADER, [*key, len(group),
            math.fsum(pose)/len(group), max(pose),
            math.fsum(attenuation)/len(group), max(attenuation)])))
    return result


def audit(folder, write_summary=False):
    folder = pathlib.Path(folder)
    meta = json.loads((folder/'experiment.json').read_text(encoding='utf-8'))
    require(meta.get('schemaVersion') == 1 and meta.get('designID') == 'W8-TRACKER-PLAY-V1'
            and meta.get('scalarDesignID') == 'W8-SCALAR-PLAY-V1', 'Wrong design')
    for field in ('sourceSHA', 'sourceTree'):
        require(isinstance(meta.get(field), str) and re.fullmatch('[0-9a-f]{40}', meta[field]), 'Bad source identity')
    require(meta.get('inputProvenance') == 'ASSUMED' and meta.get('outputProvenance') == 'DERIVED', 'Wrong provenance')
    require(meta.get('fittingAuthorized') is False and type(meta.get('approvedMeasurements')) is int
            and meta['approvedMeasurements'] == 0 and meta.get('hardwareApplicability') == 'NOT_ESTABLISHED',
            'Forged admission/applicability')
    scalar, tracker = scalar_expected(), tracker_expected()
    require(meta.get('scalarRows') == len(scalar) and meta.get('trackerRows') == len(tracker), 'Bad metadata count')
    compare(read_rows(folder/'scalar.csv', SCALAR_HEADER), scalar, ('sequenceID', 'step'))
    actual_tracker = read_rows(folder/'tracker.csv', TRACKER_HEADER)
    compare(actual_tracker, tracker, ('caseID', 'mode', 'link', 'time_s'))
    summary = summarize(actual_tracker)
    if write_summary:
        # Exclusive creation: never overwrite archived or existing summaries.
        with (folder/'summary.csv').open('x', newline='', encoding='utf-8') as stream:
            writer = csv.DictWriter(stream, fieldnames=SUMMARY_HEADER)
            writer.writeheader()
            writer.writerows(summary)
    compare(read_rows(folder/'summary.csv', SUMMARY_HEADER), summary,
            ('caseID', 'mode', 'link'))
    return dict(status='PASS', scalarRows=len(scalar), trackerRows=len(tracker), sourceSHA=meta['sourceSHA'],
                scope='Synthetic arithmetic only; same AI author; no source authentication/hardware review')


if __name__ == '__main__':
    require(len(sys.argv) in (2, 3) and (len(sys.argv) == 2 or sys.argv[2] == '--write-summary'),
            'Usage: week08_tracker_audit.py FOLDER [--write-summary]')
    print(json.dumps(audit(sys.argv[1], write_summary=len(sys.argv) == 3), indent=2))
