"""Read-only QA of raw RAD (radio status) fields; no unit conversion, no approval.

Purpose: describe what the logged RAD integers are, using the file's own FMTU,
UNIT and MULT records, and how the raw counters behave. This supports the Week 5
"modem/firmware decoding" gate (readiness `radioDecoding`, PENDING) without
converting RSSI/Noise to dBm or RxErrors to packet loss.

Theory and sources (see docs/weekly/WEEK05_RADIO_DECODING_EVIDENCE.md):
* MAVLink RADIO_STATUS: rssi/remrssi/txbuf/noise/remnoise are uint8,
  rxerrors/fixed are uint16; txbuf documented as remaining free buffer percent.
* ArduPilot logs the radio's values; the file's FMTU declares unit/multiplier
  for each RAD column, which this tool reports verbatim.
* Counters are cumulative inside the radio, so a decrease is either a uint16
  wrap or a counter reset. Classification below is a DERIVED heuristic.

Inputs: canonical/secondary raw path and identity (B0, B1, S1). Outputs: JSON
with FMTU declarations, per-field ranges, counter discontinuities and rows with
zero remote values. Units: TimeUS in microseconds; all RAD fields as logged.
"""
import argparse
import json
from pathlib import Path

from week05_recovery_corroboration import KEEP, audit_bytes, decode, walk

RAD_FIELDS = ('RSSI', 'RemRSSI', 'TxBuf', 'Noise', 'RemNoise', 'RxErrors', 'Fixed')
COUNTERS = ('RxErrors', 'Fixed')
UINT16_MAX = 65535
WRAP_MARGIN = 1024  # ASSUMED: a decrease from within this distance of 65535 is a wrap candidate


def declarations(data, walked):
    rows = {r[3]: [] for r in walked['kept']}
    for r in walked['kept']:
        rows[r[3]].append(decode(data, walked['schemas'], r))
    units = {f['Id']: f['Label'] for f in rows.get('UNIT', [])}
    mults = {f['Id']: f['Mult'] for f in rows.get('MULT', [])}
    rad_tid = next((t for t, s in walked['schemas'].items() if s[1] == 'RAD'), None)
    if rad_tid is None:
        return None
    columns = walked['schemas'][rad_tid][3]
    fmtu = next((f for f in rows.get('FMTU', []) if f['FmtType'] == rad_tid), None)
    if fmtu is None:
        return dict(status='NO_FMTU_FOR_RAD', columns=columns)
    key = lambda c: ord(c)
    return dict(status='DECLARED_IN_FILE', typeId=rad_tid, columns=columns,
                unitIds=fmtu['UnitIds'], multIds=fmtu['MultIds'],
                perColumn={col: dict(unit=units.get(key(u), f'UNDEFINED:{u}'),
                                     multiplier=('none' if m == '-' else mults.get(key(m), f'UNDEFINED:{m}')))
                           for col, u, m in zip(columns, fmtu['UnitIds'], fmtu['MultIds'])})


def counter_events(rows, name):
    events = []
    for (_, a), (_, b) in zip(rows, rows[1:]):
        if b[name] < a[name]:
            kind = 'UINT16_WRAP_CANDIDATE' if a[name] >= UINT16_MAX - WRAP_MARGIN else 'RESET_CANDIDATE'
            events.append(dict(fromTimeUS=str(a['TimeUS']), toTimeUS=str(b['TimeUS']),
                               before=a[name], after=b[name], classification=kind))
    return events


def qa(data):
    walked = walk(data, keep=KEEP | {'FMTU', 'UNIT', 'MULT'})
    rad = [(r, decode(data, walked['schemas'], r)) for r in walked['kept'] if r[3] == 'RAD']
    cls = lambda r: walked['chains'][r[4]]['classification']
    fields = {}
    for name in RAD_FIELDS:
        values = [f[name] for _, f in rad]
        if values:
            top = max(values)
            fields[name] = dict(min=min(values), max=top, distinct=len(set(values)),
                                zeros=values.count(0), atMax=values.count(top))
    counters = {name: dict(first=rad[0][1][name] if rad else None,
                           allZero=all(f[name] == 0 for _, f in rad) if rad else None,
                           discontinuities=counter_events(rad, name)) for name in COUNTERS}
    remote_zero = [dict(TimeUSExact=str(f['TimeUS']), **{k: f[k] for k in RAD_FIELDS}, classification=cls(r))
                   for r, f in rad if f['RemRSSI'] == 0 or f['RemNoise'] == 0 or f['RSSI'] == 0]
    return dict(
        provenance='DERIVED raw-field QA; no dBm, PLR or link-quality conversion',
        radioDecodingStatus='PENDING', rssiToDbm='NOT_ESTABLISHED_FOR_THIS_MODEM_AND_FIRMWARE',
        rxErrorsToPacketLoss='NOT_AUTHORIZED', approvedMeasurements=0, fittingAuthorized=False,
        assumedParameters=dict(wrapMarginCounts=WRAP_MARGIN),
        records=len(rad), postRecoveryRecords=sum(cls(r) != 'PRE_RECOVERY' for r, _ in rad),
        fmtu=declarations(data, walked), fields=fields, counters=counters,
        txBufWithinPercentRange=all(0 <= f['TxBuf'] <= 100 for _, f in rad) if rad else None,
        zeroRemoteOrLocalRows=remote_zero)


def audit(path, label, expected=None):
    data, meta = audit_bytes(path, label, expected)
    return dict(qa(data), **meta)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--raw', type=Path, required=True)
    parser.add_argument('--identity', choices=['B0', 'B1', 'S1'], required=True)
    args = parser.parse_args()
    print(json.dumps(audit(args.raw, args.identity), indent=2))
