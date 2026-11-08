"""Synthetic tests for week05_recovery_corroboration (no raw flight data)."""
import hashlib
import struct
import tempfile
import unittest
from pathlib import Path
from week05_recovery_corroboration import BLOCK_BYTES, audit, corroborate, corroborated_record, identity

HEAD = b'\xa3\x95'
SCHEMAS = {  # tid: (name, encoding, columns) using ArduPilot field layouts
    129: (b'IMU', 'Q', 'TimeUS'),
    130: (b'GPS', 'QBBIHBcLLeffffB', 'TimeUS,I,Status,GMS,GWk,NSats,HDop,Lat,Lng,Alt,Spd,GCrs,VZ,Yaw,U'),
    131: (b'DSF', 'QIHIIII', 'TimeUS,Dp,Blk,Bytes,FMn,FMx,FAv'),
    132: (b'ARM', 'QBIBB', 'TimeUS,ArmState,ArmChecks,Forced,Method'),
    133: (b'EV', 'QB', 'TimeUS,Id'),
    134: (b'STAT', 'QBfBBBBBB', 'TimeUS,isFlying,isFlyProb,Armed,Safety,Crash,Still,Stage,Hit'),
    135: (b'RAD', 'QBBBBBHH', 'TimeUS,RSSI,RemRSSI,TxBuf,Noise,RemNoise,RxErrors,Fixed'),
}
PACK = dict(Q='Q', B='B', I='I', H='H', f='f', c='h', L='i', e='i')


def fmt(tid, name, enc, cols, schema_tid=None):
    size = 3 + struct.calcsize('<' + ''.join(PACK[c] for c in enc))
    return HEAD + b'\x80' + struct.pack('<BB4s16s64s', tid, size, name, enc.encode(), cols.encode())


def rec(tid, *values):
    enc = SCHEMAS[tid][1]
    return HEAD + bytes([tid]) + struct.pack('<' + ''.join(PACK[c] for c in enc), *values)


def build(seconds=6, arm_off_at=None, gnss_step_at=None, stat_armed_end=1):
    """Return bytes of a small consistent log: 50 IMU/s, 5 GPS/s, 1 DSF/s."""
    parts = [HEAD + b'\x80' + struct.pack('<BB4s16s64s', 128, 89, b'FMT', b'BBnNZ',
                                          b'Type,Length,Name,Format,Columns')]
    parts += [fmt(t, *SCHEMAS[t]) for t in SCHEMAS]
    t0 = 100_000_000
    parts += [rec(132, t0, 1, 1, 0, 2), rec(133, t0 + 4, 10)]
    dsf_slots = []
    armed = 1
    for k in range(seconds * 50):
        t = t0 + 1000 + k * 20_000
        parts.append(rec(129, t))
        if k % 10 == 0:
            gms = 1_000_000 + k * 20
            shift = 200_000 if gnss_step_at is not None and t >= gnss_step_at else 0
            parts.append(rec(130, t + shift, 0, 3, gms - 999_000 + 999_000, 2300, 10, 100, 0, 0, 0, 0.0, 0.0, 0.0, 0.0, 0))
            parts.append(rec(134, t + 5, 1, 1.0, armed if k < seconds * 50 - 10 else stat_armed_end, 0, 0, 0, 3, 0))
        if arm_off_at is not None and k == arm_off_at:
            armed = 0
            parts += [rec(132, t + 7, 0, 0, 0, 2), rec(133, t + 9, 11)]
        if k % 50 == 0:
            parts.append(rec(135, t + 3, 100, 100, 100, 50, 50, 1, 0))
            dsf_slots.append(len(parts)); parts.append(None)
    # Fill DSF.Bytes so that offset delta = Bytes + len(DSF), as observed in canonical files.
    offsets, pos = [], 0
    dsf_len = 3 + struct.calcsize('<QIHIIII')
    for p in parts:
        offsets.append(pos); pos += dsf_len if p is None else len(p)
    previous = None
    for i, slot in enumerate(dsf_slots):
        written = offsets[slot] if previous is None else offsets[slot] - offsets[previous] - dsf_len
        parts[slot] = rec(131, t0 + 2000 + i * 1_000_000, 0, 10, written, 0, 0, 0)
        previous = slot
    return b''.join(parts)


def corrupt(data, block):
    out = bytearray(data)
    start = block * BLOCK_BYTES
    out[start:start + BLOCK_BYTES] = bytes((i * 37 + 11) % 256 for i in range(BLOCK_BYTES))
    out[start + 100:start + 103] = HEAD + bytes([129])  # false header inside garbage
    return bytes(out)


class CorroborationTests(unittest.TestCase):
    def test_clean_log_no_envelope_and_never_approves(self):
        r = corroborate(build(arm_off_at=200))
        self.assertIsNone(r['envelope'])
        self.assertEqual(r['dsf']['residualHistogram'], {'0': 5})
        self.assertEqual(r['gnssClock']['stepsAboveReport'], [])
        events = r['arm']['armEvents']
        self.assertTrue(all(e['evCorroborated'] for e in events))
        self.assertIsNone(events[0]['statCorroborated'])  # no STAT precedes the first ARM
        self.assertTrue(events[1]['statCorroborated'])
        self.assertTrue(all(r['arm']['disarmEvidenceAfterLastArmOn'].values()))
        self.assertEqual(r['arm']['recordingEnd'], 'NOT_CLASSIFIED')
        for key, value in dict(taintCleared=False, approvedMask=False, approvedMeasurements=0,
                               fittingAuthorized=False, endpointStatus='BOUNDS_UNVERIFIED').items():
            self.assertEqual(r[key], value)

    def test_in_place_block_corruption_is_localised_and_accounted(self):
        data = build()
        r = corroborate(corrupt(data, 6))
        self.assertEqual(len(r['gaps']) >= 1, True)
        self.assertIn(6, r['lowCoverageBlocks'])
        self.assertTrue(r['islandsInsideLowCoverageBlocks'] in (True, None))
        self.assertEqual(r['dsf']['intervalSpanningEnvelope']['residualBytes'], 0)
        self.assertEqual(r['byteAccounting'], 'LOGGER_BYTE_COUNT_MATCHES_FILE_ACROSS_ENVELOPE')
        self.assertFalse(r['taintCleared'])
        self.assertEqual(r['endpointStatus'], 'BOUNDS_UNVERIFIED')

    def test_deleted_bytes_break_accounting(self):
        data = build()
        cut = 6 * BLOCK_BYTES
        r = corroborate(data[:cut] + data[cut + 200:])
        self.assertNotEqual(r['dsf']['intervalSpanningEnvelope']['residualBytes'], 0)
        self.assertEqual(r['byteAccounting'], 'BYTE_ACCOUNTING_NOT_ESTABLISHED')

    def test_arm_without_matching_event_is_not_corroborated(self):
        data = build(arm_off_at=200)
        disarm_event = rec(133, 100_000_000 + 1000 + 200 * 20_000 + 9, 11)
        self.assertEqual(data.count(disarm_event), 1)
        r = corroborate(data.replace(disarm_event, disarm_event[:-1] + bytes([12])))
        self.assertFalse(r['arm']['armEvents'][-1]['evCorroborated'])
        self.assertFalse(r['arm']['disarmEvidenceAfterLastArmOn']['ev'])

    def test_gnss_offset_step_is_reported(self):
        r = corroborate(build(gnss_step_at=103_000_000))
        self.assertEqual(len(r['gnssClock']['stepsAboveReport']), 1)
        self.assertEqual(r['gnssClock']['stepsAboveReport'][0]['stepUS'], 200_000)

    def test_open_arm_at_recording_end_is_described_not_closed(self):
        r = corroborate(build())
        self.assertEqual(r['arm']['disarmEvidenceAfterLastArmOn'], dict(arm=False, ev=False, stat=False))
        self.assertEqual(r['arm']['recordingEnd'], 'NO_DISARM_RECORDED_STAT_ARMED_AT_LAST_RECORD')
        self.assertEqual(r['endpointStatus'], 'BOUNDS_UNVERIFIED')

    def test_prefix_record_with_corrupt_clock_is_flagged(self):
        data = bytearray(build())
        tail_imu = data.rfind(HEAD + bytes([129]), 0, 6 * BLOCK_BYTES)
        data[tail_imu + 3 + 4:tail_imu + 3 + 8] = b'\x04\x08\x00\x10'  # high word only
        data = bytes(data[:tail_imu + 14]) + b'garbage!' + bytes(data[tail_imu + 14:])
        r = corroborate(data)
        flags = [t.get('flag') for t in r['context']['prefixTail']]
        self.assertIn('PREFIX_RECORD_CLOCK_EXCEEDS_EXACT_INTEGER', flags)

    def test_owner_1b_label_is_additive_and_fail_closed(self):
        r = corroborate(corrupt(build(), 6))
        c = r['postRecoveryCorroboration']
        self.assertEqual((c['status'], c['label']), ('CORROBORATED', 'CORROBORATED_POST_RECOVERY'))
        self.assertTrue(all(c['criteria'].values()))
        self.assertEqual(c['recordRule']['excludedByteRanges'], [[6 * BLOCK_BYTES, 7 * BLOCK_BYTES]])
        self.assertEqual((r['taintCleared'], c['taintCleared'], c['eligibility']), (False, False, 'NOT_EVALUATED'))
        self.assertTrue(any(ch['classification'] == 'POST_RECOVERY_UNVERIFIED' for ch in r['chains']))
        data = build()
        cut = corroborate(data[:6 * BLOCK_BYTES] + data[6 * BLOCK_BYTES + 200:])['postRecoveryCorroboration']
        self.assertEqual(cut['status'], 'NOT_CORROBORATED')
        self.assertFalse(cut['criteria']['byteAccountingResidualZeroAndNoDrops'])
        step = corroborate(corrupt(build(gnss_step_at=104_000_000), 6))['postRecoveryCorroboration']
        self.assertEqual((step['status'], step['criteria']['gnssNoOffsetStepAboveThreshold']),
                         ('NOT_CORROBORATED', False))
        clean = corroborate(build(arm_off_at=200))
        self.assertEqual(clean['postRecoveryCorroboration']['status'], 'NOT_APPLICABLE_NO_ENVELOPE')

    def test_owner_1b_record_rule(self):
        c = corroborate(corrupt(build(), 6))['postRecoveryCorroboration']
        post = dict(classification='POST_RECOVERY_UNVERIFIED', records=50)
        lo, hi = 6 * BLOCK_BYTES, 7 * BLOCK_BYTES
        self.assertTrue(corroborated_record(c, post, hi, hi + 20))
        self.assertFalse(corroborated_record(c, post, hi - 1, hi + 20))   # touches the excluded block
        self.assertFalse(corroborated_record(c, post, lo - 20, lo + 1))
        self.assertTrue(corroborated_record(c, post, lo - 20, lo))       # ends exactly at block start
        self.assertFalse(corroborated_record(c, dict(post, records=9), hi, hi + 20))  # short island
        self.assertFalse(corroborated_record(c, dict(post, classification='PRE_RECOVERY'), hi, hi + 20))
        self.assertFalse(corroborated_record(dict(c, status='NOT_CORROBORATED'), post, hi, hi + 20))

    def test_owner_2b_right_censoring_only_without_disarm(self):
        r = corroborate(build())
        self.assertEqual(r['finalArmInterval']['classification'], 'RIGHT_CENSORED_RECORDING_END')
        self.assertEqual((r['finalArmInterval']['policyBApproved'], r['finalArmInterval']['measurementAccepted']),
                         (False, False))
        self.assertEqual(r['endpointStatus'], 'BOUNDS_UNVERIFIED')
        self.assertIsNone(corroborate(build(arm_off_at=200))['finalArmInterval']['classification'])

    def test_identity_gate(self):
        data = build()
        with tempfile.TemporaryDirectory() as d:
            path = Path(d) / 'synthetic.bin'; path.write_bytes(data)
            digest = hashlib.sha256(data).hexdigest().upper()
            with self.assertRaisesRegex(ValueError, 'SIZE'):
                audit(path, 'B0', expected=(len(data) + 1, digest))
            with self.assertRaisesRegex(ValueError, 'HASH'):
                audit(path, 'B0', expected=(len(data), '0' * 64))
            r = audit(path, 'B0', expected=(len(data), digest))
            self.assertTrue(r['pr56BoundaryAgreement']['chainsEqual'])
            self.assertEqual(r['rawVerification'], 'PASS')
            self.assertFalse(r['fittingAuthorized'])

    def test_secondary_identity_comes_from_registry_not_readiness(self):
        size, digest = identity('S1')
        self.assertEqual((size, digest), (27664384, 'BD9D43A1EBC6EDA96D38F71D7D21C36DE01FE5E2269C3666B7070359D4594B5A'))
        import json
        config = json.loads((Path(__file__).resolve().parents[1] / 'config/week05_data_readiness.json').read_text())
        self.assertNotIn('00000141.BIN', [r['file'] for r in config['rawIdentities']])


if __name__ == '__main__':
    unittest.main()
