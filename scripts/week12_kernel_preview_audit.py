"""Independent audit of the W12-3 kernel-level preview pack (synthetic only).

Recomputes every row from config/week12_benchmark_design.json with the
Python reference in week12_benchmark_expectations.py (no MATLAB code reused)
and compares it with the CSVs written by exportWeek12KernelPreview.m.

Scope: kernel-level replay of the precommitted cases. NOT the W12-4 fixed
versus adaptive result, not hardware throughput, loss or QoE, not human review.

Usage:
  python scripts/week12_kernel_preview_audit.py FOLDER             audit an
      archived pack: rows, the existing manifest.json and the source identity
  python scripts/week12_kernel_preview_audit.py FOLDER --manifest  audit rows
      and source identity, then write FOLDER/manifest.json (only on PASS)

Source identity: sourceSHA must resolve to a commit object in this repository
and that commit's tree must equal sourceTree. A shallow clone that lacks the
commit fails closed; fetch it first (git fetch --depth=1 origin SHA).
"""
import csv
import hashlib
import json
import math
import pathlib
import re
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import week12_benchmark_expectations as ref  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[1]
SCHEMA = json.loads((ROOT / "config" / "week12_kernel_preview_schema.json").read_text(encoding="utf-8"))
SCOPE = "KERNEL_LEVEL_PREVIEW_NO_ADAPTER_NOT_W12_4"
KEYS = ("truth", "probes", "decisions")


def require(ok, message):
    if not ok:
        raise ValueError(message)


def expected():
    out = {key: [] for key in KEYS}
    for case in ref.CFG["cases"]:
        for key, rows in zip(KEYS, ref.case_rows(case)):
            out[key] += [dict(zip(SCHEMA[key], row)) for row in rows]
    return out


def equal(actual, wanted):
    """Strings exactly; numbers to 1e-10 relative / 1e-6 absolute; NaN only matches NaN."""
    if isinstance(wanted, str):
        return actual == wanted
    try:
        v = float(actual)
    except (ValueError, TypeError):
        return False
    if math.isnan(wanted):
        return math.isnan(v)
    return math.isfinite(v) and math.isclose(v, wanted, rel_tol=1e-10, abs_tol=1e-6)


def audit(folder):
    folder = pathlib.Path(folder)
    m = json.loads((folder / "experiment.json").read_text(encoding="utf-8"))
    require(m.get("schemaVersion") == 1 and m.get("designID") == "W12-KERNEL-PREVIEW-V1", "design")
    require(m.get("benchmarkDesignID") == ref.CFG["designID"] and m.get("scope") == SCOPE, "scope")
    for key in ("sourceSHA", "sourceTree"):
        require(isinstance(m.get(key), str) and re.fullmatch("[a-f0-9]{40}", m[key]), "identity")
    require(m.get("inputProvenance") == "ASSUMED" and m.get("outputProvenance") == "DERIVED"
            and m.get("hardwareApplicability") == "NOT_ESTABLISHED" and m.get("fittingAuthorized") is False
            and type(m.get("approvedMeasurements")) is int and m["approvedMeasurements"] == 0, "admission")
    want = expected()
    counts = {"truth": "truthRows", "probes": "probeRows", "decisions": "decisionRows"}
    for key in KEYS:
        require(m.get(counts[key]) == len(want[key]), "counts")
        with (folder / (key + ".csv")).open(encoding="utf-8-sig", newline="") as f:
            reader = csv.DictReader(f)
            require(reader.fieldnames == SCHEMA[key], key + " schema")
            actual = list(reader)
        require(len(actual) == len(want[key]), key + " rows")
        for i, (row, w) in enumerate(zip(actual, want[key])):
            for field in SCHEMA[key]:
                require(equal(row[field], w[field]), f"{key}[{i}].{field}")
    return dict(status="PASS", truthRows=len(want["truth"]), probeRows=len(want["probes"]),
                decisionRows=len(want["decisions"]), sourceSHA=m["sourceSHA"],
                scope="Kernel-level replay of precommitted synthetic cases; not W12-4, "
                      "not hardware throughput/loss/QoE or human review")


def verify_manifest(folder):
    """The stored manifest must list exactly the pack's files and every SHA-256 must match."""
    folder = pathlib.Path(folder)
    path = folder / "manifest.json"
    require(path.is_file(), "manifest missing")
    stored = json.loads(path.read_text(encoding="utf-8")).get("files")
    require(isinstance(stored, dict) and stored, "manifest format")
    present = sorted(p.name for p in folder.iterdir() if p.is_file() and p.name != "manifest.json")
    require(sorted(stored) == present, "manifest file set")
    for name in present:
        require(hashlib.sha256((folder / name).read_bytes()).hexdigest() == stored[name], "manifest hash " + name)
    return stored


def verify_identity(folder, repo=ROOT):
    """sourceSHA must be a commit in repo whose tree is sourceTree (fails closed if git cannot tell)."""
    m = json.loads((pathlib.Path(folder) / "experiment.json").read_text(encoding="utf-8"))
    sha, tree = m.get("sourceSHA"), m.get("sourceTree")
    for value in (sha, tree):
        require(isinstance(value, str) and re.fullmatch("[a-f0-9]{40}", value), "identity")

    def git(*args):
        r = subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True)
        return r.stdout.strip() if r.returncode == 0 else None

    require(git("cat-file", "-t", sha) == "commit", "sourceSHA is not a commit in this repository")
    require(git("rev-parse", sha + "^{tree}") == tree, "sourceTree does not match sourceSHA")
    return dict(sourceSHA=sha, sourceTree=tree)


def write_manifest(folder):
    """Pin every file by SHA-256 after converting CRLF to LF (content otherwise unchanged).

    The evidence folder is stored with '* text eol=lf', so hashes are taken on
    the LF bytes that a git checkout produces on every platform.
    """
    folder = pathlib.Path(folder)
    attributes = folder / ".gitattributes"
    if not attributes.exists():
        attributes.write_bytes(b"* text eol=lf\n")
    for p in folder.iterdir():
        if p.is_file() and p.name != "manifest.json":
            data = p.read_bytes()
            if b"\r\n" in data:
                p.write_bytes(data.replace(b"\r\n", b"\n"))
    files = sorted(p for p in folder.iterdir() if p.is_file() and p.name != "manifest.json")
    digest = {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in files}
    (folder / "manifest.json").write_text(json.dumps({"files": digest}, indent=2) + "\n", encoding="utf-8")
    return digest


if __name__ == "__main__":
    args = sys.argv[1:]
    require(len(args) in (1, 2) and (len(args) == 1 or args[1] == "--manifest"), "Usage: FOLDER [--manifest]")
    result = audit(args[0])
    verify_identity(args[0])
    result["identity"] = "COMMIT_TREE_MATCH"
    if len(args) == 2:
        result["manifest"] = write_manifest(args[0])
    else:
        verify_manifest(args[0])
        result["manifest"] = "VERIFIED"
    print(json.dumps(result, indent=2))
