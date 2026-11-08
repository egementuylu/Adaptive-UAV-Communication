"""Optional independent library reparse of canonical raw bytes; no approval.

Requires the Week 3 environment (pymavlink==2.4.50, numpy). Uses only decode,
never Week 3's last-RAD-bounded armed_segments helper or physical conversions.
"""
import argparse
import hashlib
import importlib.metadata
import json
from pathlib import Path
from week05_recovery_confidence import audit, inspect, SELECT
from week03_dataflash_qa import decode


def crosscheck(path, identity):
    canonical = audit(path, identity)  # mandatory canonical size and SHA gate
    digest, records, diagnostics = decode(path)
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest().upper() != canonical['sha256'] or digest != canonical['sha256']:
        raise ValueError('IDENTITY_CHANGED_DURING_CROSSCHECK')
    frozen = inspect(data)['selectedRecords']
    ours = {(r['type'],r['end'],r.get('TimeUSExact')) for r in frozen}
    library = {(name,r['off'],str(r['TimeUS']) if r.get('TimeUS') is not None else None)
               for name,rows in records.items() if name in SELECT for r in rows}
    return dict(pymavlinkVersion=importlib.metadata.version('pymavlink'),
                sha256=digest, agreement=len(ours & library),
                frozenOnly=len(ours-library), libraryOnly=len(library-ours),
                badHeaderDiagnostics=len(diagnostics),
                differenceExamples=[list(k) for k in sorted(ours ^ library)[:20]],
                comparison='type/end-offset/exact-TimeUS; library does not prove candidate start',
                endpointStatus='BOUNDS_UNVERIFIED', approvedMask=False,
                fittingAuthorized=False, independentHumanReview='PENDING')


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--raw',type=Path,required=True)
    p.add_argument('--identity',choices=['B0','B1'],required=True)
    a=p.parse_args()
    print(json.dumps(crosscheck(a.raw,a.identity),indent=2))
