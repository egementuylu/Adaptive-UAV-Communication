import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { execFileSync } from "node:child_process";
import { parse } from "csv-parse/sync";
export const root = process.env.STUDIO_REPO || path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  "../..",
);
export const studio = path.join(root, "studio");
export const sha = () => process.env.STUDIO_BUILD_SHA ||
  execFileSync("git", ["-c", "safe.directory=" + root, "rev-parse", "HEAD"], {
    cwd: root,
    encoding: "utf8",
  }).trim();
export function walk(dir) {
  if (!fs.existsSync(dir)) return [];
  return fs
    .readdirSync(dir, { withFileTypes: true })
    .flatMap((e) =>
      e.isDirectory() ? walk(path.join(dir, e.name)) : [path.join(dir, e.name)],
    );
}
export const relative = (p) => path.relative(root, p).replaceAll("\\", "/");
export const jobs = {
  videoFrames: { label: "Synthetic video / JPEG round-trip (isolated)", kind: "video", timeout: 180000 },
  export: {
    label: "Export verified flight series",
    kind: "time-series",
    timeout: 180000,
  },
  tests: {
    label: "All MATLAB unit / integration tests",
    kind: "test-suite",
    timeout: 480000,
  },
  demo_week04_l0: {
    label: "L0 two-link RF baseline",
    kind: "scalar",
    timeout: 180000,
  },
  demo_shared_tracker_l1: {
    label: "WGS84 shared tracker",
    kind: "time-series",
    timeout: 180000,
  },
  demo_cp_l1_002_overhead: {
    label: "Overhead diagnostics · 24 cases",
    kind: "table",
    timeout: 240000,
  },
  demo_cp_l1_002_phases_envelope: {
    label: "Phase / mechanical envelope",
    kind: "table",
    timeout: 300000,
  },
  demo_cp_l1_002_resolution_sensitivity: {
    label: "Resolution sensitivity · 96 cases",
    kind: "table",
    timeout: 480000,
  },
  runRefinedConvergence: {
    label: "S1 refined convergence",
    kind: "table",
    timeout: 600000,
  },
};
export function csv(file) {
  return parse(fs.readFileSync(file, "utf8"), {
    columns: true,
    skip_empty_lines: true,
    bom: true,
    relax_column_count: true,
  });
}
export function buildCatalog() {
  const sourceSHA = sha();
  const files = [
    "src",
    "experiments",
    "tests",
    "config",
    "scripts",
    "evidence",
    "docs/weekly/evidence",
    "legacy",
    "simulink",
  ]
    .flatMap((d) => walk(path.join(root, d)))
    .filter((p) => !p.endsWith(".gitkeep"));
  const modules = files.map((p) => {
    const id = relative(p),
      ext = path.extname(p),
      text = [".m", ".py", ".ps1", ".json", ".md"].includes(ext)
        ? fs.readFileSync(p, "utf8")
        : "";
    const name = path.basename(p, ext),
      job = Object.hasOwn(jobs, name)
        ? name
        : id.startsWith("tests/") && ext === ".m"
          ? "tests"
          : null;
    const category = id.startsWith("legacy/")
      ? "legacy"
      : id.startsWith("src/")
        ? "function"
        : id.startsWith("tests/")
          ? "test"
          : id.startsWith("experiments/")
            ? "experiment"
            : id.startsWith("config/")
              ? "config"
              : id.includes("evidence/")
                ? "evidence"
                : "support";
    return {
      id,
      name,
      category,
      bytes: fs.statSync(p).size,
      signature: text.split(/\r?\n/).find((l) => /^function/.test(l)) || null,
      description: text
        .split(/\r?\n/)
        .filter((l) => l.startsWith("%"))
        .slice(0, 7)
        .join("\n")
        .replaceAll("%", "")
        .trim(),
      job,
      visualization: job
        ? jobs[job].kind
        : category === "evidence"
          ? "artifact"
          : category === "function"
            ? "source"
            : "unadapted",
      status: job
        ? "RUNNABLE"
        : category === "legacy"
          ? "LEGACY_DEPENDENCIES_UNVERIFIED"
          : category === "function"
            ? "LIBRARY_VIA_CALLERS"
            : "BROWSE_ONLY",
      dependencies:
        category === "legacy"
          ? "External video inputs / toolboxes / hard-coded paths; isolated from approved runner"
          : null,
      testNames:
        category === "test"
          ? [...text.matchAll(/^function\s+(test\w+)\s*\(/gm)].map((m) => m[1])
          : [],
    };
  });
  const history = modules
    .filter((m) => m.id.endsWith("test-results.csv"))
    .map((m) => {
      const rows = csv(path.join(root, m.id));
      const base = path.dirname(path.join(root, m.id));
      let execution = {};
      if (fs.existsSync(path.join(base, "execution.json")))
        execution = JSON.parse(
          fs.readFileSync(path.join(base, "execution.json"), "utf8"),
        );
      return {
        id: m.id,
        sourceSHA: execution.sourceSHA || null,
        metadata: execution,
        passed: rows.filter((r) => r.Passed === "1" || r.Passed === "true")
          .length,
        failed: rows.filter((r) => r.Failed === "1" || r.Failed === "true")
          .length,
        rows,
        provenance: "HISTORICAL_REPOSITORY_EVIDENCE",
      };
    });
  return {
    schemaVersion: 1,
    sourceSHA,
    generatedAt: new Date().toISOString(),
    modules,
    history,
    jobs,
    gaps: [
      "Synthetic JPEG frames are available in Run history. RF-coupled frame loss, live camera and SSIM are not implemented; original legacy scripts remain isolated.",
      "Three.js replays recorded trajectories; no aerodynamic / 6DOF simulator. Kalman, fusion, LQE and adaptive video remain extension slots.",
      "Physical hard stops, cable twist, acceleration and controller policy remain unverified. CP-L1-002 OPEN.",
      "Library functions execute through callers/tests; validation scripts requiring a clean tree remain browse-only.",
    ],
  };
}
if (process.argv[1] === fileURLToPath(import.meta.url)) {
  fs.mkdirSync(path.join(studio, "public"), { recursive: true });
  const c = buildCatalog();
  fs.writeFileSync(
    path.join(studio, "public/catalog.json"),
    JSON.stringify(c, null, 2),
  );
  console.log(
    JSON.stringify(
      {
        sourceSHA: c.sourceSHA,
        files: c.modules.length,
        counts: Object.fromEntries(
          [...new Set(c.modules.map((m) => m.category))].map((k) => [
            k,
            c.modules.filter((m) => m.category === k).length,
          ]),
        ),
        history: c.history.map((h) => ({
          id: h.id,
          passed: h.passed,
          failed: h.failed,
        })),
      },
      null,
      2,
    ),
  );
}
