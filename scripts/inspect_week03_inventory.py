"""Read-only inventory; preserves parser stderr alongside JSON stdout."""
import hashlib
import importlib.metadata
import json
import sys
import contextlib
import io
from pathlib import Path
from pymavlink import DFReader

types = ['RAD', 'ARM', 'DSF', 'GPS', 'GPA', 'POS', 'ATT', 'MODE', 'BAT', 'POWR']
expected = {
    '00000030.BIN': '8B51525E6BFA1658176F1A3FAA3B1D89476D9F2494BA6604AC32A8167DB38DAB',
    '00000143.BIN': '367B968691DE9653E12844C85FCE536F0FBE3002DD6F1697EE3458D97F3E76EE',
}
out = {'python': sys.version, 'pymavlink': importlib.metadata.version('pymavlink'), 'datasets': []}
for arg in sys.argv[1:]:
    path = Path(arg)
    digest = hashlib.sha256(path.read_bytes()).hexdigest().upper()
    if digest != expected[path.name]:
        raise SystemExit('Dataset hash mismatch: ' + path.name)
    diagnostics = io.StringIO()
    with contextlib.redirect_stderr(diagnostics):
        reader = DFReader.DFReader_binary(str(path))
    stats = {}
    while True:
        msg = reader.recv_match(type=types)
        if msg is None:
            break
        kind = msg.get_type()
        fields = msg.to_dict()
        s = stats.setdefault(kind, {'count': 0, 'timed_count': 0, 'first_time_us': None, 'last_time_us': None, 'min_time_us': None, 'max_time_us': None, 'time_regressions': 0, 'fields': []})
        s['count'] += 1
        s['fields'] = sorted(set(s['fields']) | set(fields))
        t = fields.get('TimeUS')
        if t is not None:
            s['timed_count'] += 1
            if s['first_time_us'] is None:
                s['first_time_us'] = t
                s['min_time_us'] = t
                s['max_time_us'] = t
            if s['last_time_us'] is not None and t < s['last_time_us']:
                s['time_regressions'] += 1
            s['last_time_us'] = t
            s['min_time_us'] = min(s['min_time_us'], t)
            s['max_time_us'] = max(s['max_time_us'], t)
    out['datasets'].append({'file': path.name, 'bytes': path.stat().st_size, 'sha256': digest, 'initialization_diagnostics': diagnostics.getvalue().splitlines(), 'messages': {k: stats.get(k, {'count': 0}) for k in types}})
print(json.dumps(out, indent=2))

