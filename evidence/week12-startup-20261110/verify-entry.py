from pathlib import Path
import subprocess,json,hashlib,csv,sys
r=Path(__file__).resolve().parents[2]
def blob(ref,p):return subprocess.check_output(['git','show',ref+':'+p],cwd=r)
def digest(b):return hashlib.sha256(b).hexdigest()
out={'auditedMain':'4e3945a376ede479e02dc4b3c96f1c27c5de3176','scope':'Read/hash/replay audit; not new physical measurements or human review'}
e=json.loads(blob('HEAD','evidence/week11-claude-remediation-20261110/execution.json'))
for p,h in e['sourceGitBlobSHA256'].items():
    assert digest(blob(e['sourceSHA'],p))==h,p
    assert blob(out['auditedMain'],p)==blob(e['sourceSHA'],p),p
out['unchangedWeek11ScientificFiles']=len(e['sourceGitBlobSHA256'])
count=0
for folder in ['week10-claude-remediation-20261110','week10-continuity-20261110','week10-lqe-20261110','week11-capacity-queue-20261110','week11-claude-remediation-20261110','week11-h264-timing-20261110','week11-physical-inputs-20261110','week11-startup-20261110']:
    prefix='evidence/'+folder+'/'
    m=json.loads(blob('HEAD',prefix+'manifest.json'))
    for p,h in m['files'].items():assert digest(blob('HEAD',prefix+p))==h,p
    count+=len(m['files'])
out['verifiedHistoricalEvidenceFiles']=count
rows=list(csv.DictReader(blob('HEAD','evidence/week11-claude-remediation-20261110/test-results.csv').decode().splitlines()))
assert len(rows)==203 and all(x['Passed']=='1' and x['Failed']=='0' and x['Incomplete']=='0' for x in rows)
out['verifiedArchivedMatlabRows']=len(rows)
out['replay']=json.loads(subprocess.check_output([sys.executable,'-B','scripts/week11_capacity_audit.py','evidence/week11-capacity-queue-20261110'],cwd=r,text=True))
(r/'evidence/week12-startup-20261110/entry-audit.json').write_text(json.dumps(out,indent=2)+'\n')
print(json.dumps(out,indent=2))
