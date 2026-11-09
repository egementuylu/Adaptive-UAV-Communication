"""Resolve complete v2 export design; legacy v1 is an immutable snapshot."""
import json
import math
import subprocess
from pathlib import Path
from week06_export_audit import require


def legacy(comparison=False):
    # Only historical schema-v1 evidence lacked a serialized design. These
    # constants describe that specific archive, never override a v2 design.
    return dict(referenceDistance_m=10, frequencies_Hz=[900e6,5735e6],
                linkIds=['telemetry900','video5735'],partitionCounts=[16,4,24,4],
                seeds=list(range(101,121) if comparison else range(1,21)),
                cases=['clean','iid-noise','correlated-noise','intercept-offset',
                       'narrow-calibration','holdout-shift','calibration-outlier'],
                designId='week06-model-comparison-v1' if comparison else 'week06-robustness-v1')


def verify_committed_design(metadata, design, comparison):
    sha=metadata.get('testedSourceSHA','')
    import re
    require(re.fullmatch('[0-9a-f]{40}',sha) is not None,'source SHA required for config verification')
    root=Path(__file__).resolve().parents[1]
    raw=subprocess.check_output(['git','-c',f'safe.directory={root}','show',
        sha+':config/week06_robustness_design.json'],cwd=root)
    expected=json.loads(raw)
    # Historical v2 exports used config schema 1 with the expanded fields.
    require(expected.get('schemaVersion') in [1,2],'unsupported config schema')
    if comparison:
        expected['seeds']=expected['comparisonSeeds']
        expected['designId']=expected['comparisonDesignId']
    require(design==expected,'export design differs from committed source config')


def load(directory, comparison=False, verify_source=True):
    m=json.loads((Path(directory)/'experiment.json').read_text())
    if m['schemaVersion']==1:
        d=legacy(comparison)
        require(m['designRef']==d['designId'],'unsupported legacy design')
        return d
    require(m['schemaVersion']==2 and 'design' in m,'serialized design required')
    d=m['design']; require(m['designRef']==d['designId'],'design identity')
    indices(d)
    require(len(d['linkIds'])==len(d['frequencies_Hz']),'frequency mapping')
    require(math.isfinite(d['referenceDistance_m']) and d['referenceDistance_m']>0,'reference')
    if verify_source: verify_committed_design(m,d,comparison)
    return d


def indices(d):
    counts=d['partitionCounts']; require(len(counts)==4,'partition counts')
    require(all(type(n) is int and n>=0 for n in counts) and counts[0]>=3 and counts[2]>0,'partitions')
    n=sum(counts); c=counts[0]; start=c+counts[1]
    return n,list(range(c)),list(range(start,start+counts[2]))


def labels(d):
    return [(role,block) for count,role,block in zip(d['partitionCounts'],
            ['CALIBRATION','GUARD','HOLDOUT','EXCLUDED'],['cal','guard','hold','excluded']) for _ in range(count)]
