"""Read-only RADIO_STATUS context from a DataFlash log; never decoding or approval.

Purpose: collect the log-internal facts needed to judge where RAD records come
from and how TxBuf behaves, for docs/weekly/WEEK05_RADIO_STATUS_SOURCE_AUDIT.md:
  * autopilot firmware strings (MSG records containing 'Ardu' or 'ChibiOS');
  * every SERIALn_PROTOCOL value seen in PARM records (MAVLink ports 1/2 can
    carry a RADIO_STATUS that ArduPilot logs as RAD);
  * RAD TxBuf distribution and the RAD inter-arrival time;
  * near-pairs of RAD records (< CLOSE_PAIR_US apart): whether their counters
    (RxErrors, Fixed) agree, and how often the remote fields (RemRSSI, RemNoise)
    repeat between consecutive RAD records; counter decreases.
  One modem interleaved with a second RADIO_STATUS source would show counters
  jumping back and forth; equal counters in near-pairs and few decreases are
  consistent with one counter source (DERIVED, not proof of the modem identity).
Theory: ArduPilot (Plane-4.6.3 / bade6273) logs RAD from every RADIO or
RADIO_STATUS packet received on any MAVLink channel, timestamped on receipt
(GCS_Common.cpp handle_radio_status -> AP_Logger::Write_Radio). It throttles
streams when txbuf < 50, i.e. it treats txbuf as free space in percent.
Inputs: raw .BIN path and identity label (identity-gated, read once).
Outputs: JSON dict; times in seconds; TxBuf raw integers (no unit asserted).
Assumptions: frozen-prefix walk of week05_recovery_corroboration; all chains
included (B0 post-recovery rows are part of the counts, flagged by count).
Validation: synthetic test in test_week05_radio_status_context.py.
"""
import argparse
import json
import statistics
from pathlib import Path

from week05_recovery_corroboration import KEEP, audit_bytes, decode, walk

MAVLINK_PROTOCOLS = {1: 'MAVLink1', 2: 'MAVLink2'}  # LITERATURE: AP_SerialManager enum
CLOSE_PAIR_US = 100_000  # ASSUMED reporting threshold only


def _text(value):
    return value.decode('ascii', 'replace').rstrip('\x00') if isinstance(value, bytes) else str(value)


def context(data):
    walked = walk(data, keep=KEEP)
    firmware, protocols, rad = [], {}, []
    for r in walked['kept']:
        f = decode(data, walked['schemas'], r)
        if r[3] == 'MSG':
            text = _text(f['Message'])
            if ('Ardu' in text or 'ChibiOS' in text) and text not in firmware:
                firmware.append(text)
        elif r[3] == 'PARM':
            name = _text(f['Name'])
            if name.startswith('SERIAL') and name.endswith('_PROTOCOL'):
                protocols.setdefault(name, set()).add(int(f['Value']))
        elif r[3] == 'RAD':
            rad.append((f['TimeUS'], f['TxBuf'], walked['chains'][r[4]]['classification'], f))
    ports = {k: sorted(v) for k, v in sorted(protocols.items())}
    mav = sorted(k for k, v in ports.items() if any(p in MAVLINK_PROTOCOLS for p in v))
    out = dict(provenance='MEASURED log fields; DERIVED statistics; AI-authored diagnostic',
               firmwareMessages=firmware, serialProtocols=ports, mavlinkPorts=mav,
               radRecords=len(rad), radPostRecovery=sum(c != 'PRE_RECOVERY' for _, _, c, _ in rad),
               decoding='NOT_PERFORMED', approvedMeasurements=0, fittingAuthorized=False)
    if rad:
        tx = [t for _, t, _, _ in rad]
        gaps = [(b[0] - a[0]) / 1e6 for a, b in zip(rad, rad[1:])]
        out['txbuf'] = dict(min=min(tx), median=statistics.median(tx), max=max(tx),
                            below50=sum(t < 50 for t in tx), below20=sum(t < 20 for t in tx),
                            atLeast90=sum(t >= 90 for t in tx))
        out['interArrivalS'] = (dict(median=statistics.median(gaps), min=min(gaps), max=max(gaps))
                                if gaps else None)
        pairs = list(zip(rad, rad[1:]))
        close = [(a[3], b[3]) for a, b in pairs if b[0] - a[0] < CLOSE_PAIR_US]
        same = lambda a, b, keys: all(a[k] == b[k] for k in keys)
        out['nearPairs'] = dict(thresholdUS=CLOSE_PAIR_US, count=len(close),
                                countersEqual=sum(same(a, b, ('RxErrors', 'Fixed')) for a, b in close),
                                remoteFieldsEqual=sum(same(a, b, ('RemRSSI', 'RemNoise')) for a, b in close),
                                allFieldsEqual=sum(same(a, b, ('RSSI', 'RemRSSI', 'TxBuf', 'Noise', 'RemNoise',
                                                               'RxErrors', 'Fixed')) for a, b in close))
        out['consecutiveRemoteFieldsEqual'] = sum(same(a[3], b[3], ('RemRSSI', 'RemNoise')) for a, b in pairs)
        out['consecutivePairs'] = len(pairs)
        out['counterDecreases'] = sum(b[3]['RxErrors'] < a[3]['RxErrors'] or b[3]['Fixed'] < a[3]['Fixed']
                                      for a, b in pairs)
    return out


def run(path, label):
    data, meta = audit_bytes(path, label)
    return dict(context(data), **meta)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--raw', type=Path, required=True)
    parser.add_argument('--identity', choices=['B0', 'B1', 'S1'], required=True)
    args = parser.parse_args()
    print(json.dumps(run(args.raw, args.identity), indent=2))
