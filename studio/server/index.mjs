import express from "express";
import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import { spawn, execFileSync } from "node:child_process";
import {
  root,
  studio,
  buildCatalog,
  jobs,
  walk,
  relative,
  sha,
  csv,
} from "./catalog.mjs";
import { seriesSchema, validateRequest } from "./contract.mjs";
const app = express();
const port = Number(process.env.STUDIO_PORT || 4311);
let stopActive = () => {};
const token = crypto.randomBytes(32).toString("hex");
const runtime = process.env.STUDIO_RUNTIME || path.join(studio, "runtime");
fs.mkdirSync(runtime, { recursive: true });
const matlab = process.env.STUDIO_MATLAB || "E:\\matlab\\bin\\matlab.exe";
let active = null;
let catalog = buildCatalog();
const readJson = (p) => JSON.parse(fs.readFileSync(p, "utf8"));
const archive = path.join(studio, "validation/runs");
const jobDirs = () => [
  ...new Map(
    [archive, runtime]
      .filter((d) => fs.existsSync(d))
      .flatMap((d) =>
        fs
          .readdirSync(d)
          .filter((n) => /^[a-f0-9-]{36}$/.test(n))
          .map((n) => [n, path.join(d, n)]),
      ),
  ).values(),
];
function listRuns() {
  return jobDirs()
    .filter((p) => fs.existsSync(path.join(p, "job.json")))
    .map((p) => ({
      ...readJson(path.join(p, "job.json")),
      artifacts: fs
        .readdirSync(p)
        .map((f) => ({
          name: f,
          url: `/api/runs/${path.basename(p)}/files/${encodeURIComponent(f)}`,
        })),
    }))
    .sort((a, b) => b.startedAt.localeCompare(a.startedAt));
}
app.use((req, res, next) => {
  if (
    ![
      `127.0.0.1:${server.address().port}`,
      "localhost:4311",
      "127.0.0.1:5173",
      "localhost:5173",
    ].includes(req.headers.host)
  )
    return res.sendStatus(403);
  res.setHeader("X-Content-Type-Options", "nosniff");
  res.setHeader("Content-Security-Policy", "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; worker-src 'self' blob:; connect-src 'self'; object-src 'none'; frame-ancestors 'none'");
  res.setHeader("Cache-Control", "no-store");
  if (
    req.headers.origin &&
    ![
      `http://127.0.0.1:${server.address().port}`,
      "http://localhost:4311",
      "http://127.0.0.1:5173",
      "http://localhost:5173",
    ].includes(req.headers.origin)
  )
    return res.sendStatus(403);
  next();
});
app.use(express.json({ limit: "2kb" }));
app.get("/api/state", (_, res) =>
  res.json({
    catalog,
    runs: listRuns(),
    matlabAvailable: fs.existsSync(matlab),
    active,
    token,
  }),
);
app.get("/api/series", (_, res) => {
  const collected = new Map();
  const dirs = [
    path.join(studio, "public/data"),
    ...jobDirs().sort(
      (a, b) => fs.statSync(a).mtimeMs - fs.statSync(b).mtimeMs,
    ),
  ];
  for (const dir of dirs) {
    if (!fs.existsSync(dir)) continue;
    for (const f of fs
      .readdirSync(dir)
      .filter((f) => f.endsWith(".json") && f !== "job.json")) {
      try {
        const series = seriesSchema.parse(readJson(path.join(dir, f)));
        collected.set(series.id, series);
      } catch {
        /* Non-series artifacts are browsed separately. */
      }
    }
  }
  res.json([...collected.values()]);
});
app.get("/api/source", (req, res) => {
  const id = req.query.path;
  const allowed =
    catalog.modules.some((m) => m.id === id) ||
    [
      "PARAMETER_REGISTRY.csv",
      "SOURCE_REGISTRY.csv",
      "docs/weekly/WEEK04_REVIEW.md",
    ].includes(id);
  if (!allowed) return res.sendStatus(404);
  const p = path.join(root, id);
  if (fs.statSync(p).size > 4e6)
    return res
      .status(413)
      .send("Artifact too large; open the linked repository source.");
  const ext = path.extname(p);
  if ([".slx", ".mat", ".fig"].includes(ext))
    return res.download(p, undefined, { dotfiles: "allow" });
  if ([".png", ".jpg", ".jpeg", ".pdf"].includes(ext))
    return res.sendFile(p, { dotfiles: "allow" });
  res.type("text/plain").send(fs.readFileSync(p));
});
app.get("/api/runs/:run/files/:name", (req, res) => {
  if (
    !/^[a-f0-9-]{36}$/.test(req.params.run) ||
    path.basename(req.params.name) !== req.params.name
  )
    return res.sendStatus(404);
  const dir = jobDirs().find((p) => path.basename(p) === req.params.run);
  if (!dir) return res.sendStatus(404);
  const p = path.join(dir, req.params.name);
  if (!fs.existsSync(p)) return res.sendStatus(404);
  if ([".slx", ".mat", ".fig"].includes(path.extname(p)))
    return res.download(p, undefined, { dotfiles: "allow" });
  if ([".json", ".csv", ".txt", ".log"].includes(path.extname(p)))
    res.type("text/plain");
  res.sendFile(p, { dotfiles: "allow" });
});
app.get("/api/test-history", (_, res) =>
  res.json(
    listRuns()
      .filter((r) => r.id === "tests")
      .map((r) => ({
        ...r,
        rows: fs.existsSync(
          path.join(
            jobDirs().find((p) => path.basename(p) === r.runId),
            "test-results.csv",
          ),
        )
          ? csv(
              path.join(
                jobDirs().find((p) => path.basename(p) === r.runId),
                "test-results.csv",
              ),
            )
          : [],
      })),
  ),
);
app.post("/api/jobs", (req, res) => {
  if (req.headers["x-studio-token"] !== token) return res.sendStatus(403);
  if (active)
    return res.status(409).json({ error: "A MATLAB job is already running" });
  let request;
  try {
    request = validateRequest(req.body, jobs);
  } catch (e) {
    return res.status(400).json({ error: e.message });
  }
  if (!fs.existsSync(matlab))
    return res
      .status(503)
      .json({ error: "MATLAB executable unavailable; use verified exports" });
  const runId = crypto.randomUUID(),
    out = path.join(runtime, runId);
  fs.mkdirSync(out);
  const hashes = Object.fromEntries(
    walk(path.join(studio, "matlab"))
      .concat(
        walk(path.join(root, "src")),
        walk(path.join(root, "config")),
        walk(path.join(root, "tests")),
        walk(path.join(root, "experiments")),
      )
      .filter((p) => fs.statSync(p).isFile())
      .map((p) => [
        relative(p),
        crypto.createHash("sha256").update(fs.readFileSync(p)).digest("hex"),
      ]),
  );
  const record = {
    ...request,
    runId,
    sourceSHA: sha(),
    sourceTreeState: process.env.STUDIO_BUILD_SHA ? "PACKAGED_BUILD" : (execFileSync("git", ["-c", "safe.directory=" + root, "status", "--porcelain", "--untracked-files=no"], {cwd: root, encoding: "utf8"}).trim() ? "MODIFIED_TRACKED_TREE_SEE_HASHES" : "CLEAN_TRACKED_TREE"),
    startedAt: new Date().toISOString(),
    status: "RUNNING",
    timeout_ms: jobs[request.id].timeout,
    provenance: "ASSUMED",
    adapterAndInputSHA256: hashes,
  };
  const save = () =>
    fs.writeFileSync(
      path.join(out, "job.json"),
      JSON.stringify(record, null, 2),
    );
  save();
  active = runId;
  const child = spawn(
    matlab,
    [
      "-batch",
      "addpath(fullfile(getenv('STUDIO_REPO'),'studio','matlab')); studioJob",
    ],
    {
      cwd: root,
      windowsHide: true,
      shell: false,
      env: {
        ...process.env,
        STUDIO_REPO: root,
        STUDIO_OUT: out,
        STUDIO_JOB: request.id,
        STUDIO_SOURCE_SHA: record.sourceSHA,
        STUDIO_MISS: String(request.miss_m),
      },
    },
  );
  record.childPID = child.pid ?? null;
  save();
  const log = fs.createWriteStream(path.join(out, "process.log"));
  let bytes = 0;
  const consume = (b) => {
    bytes += b.length;
    if (bytes < 5e6) log.write(b);
  };
  child.stdout.on("data", consume);
  child.stderr.on("data", consume);
  const kill = () => {
    if (process.platform === "win32" && child.pid) {
      try {
        execFileSync("taskkill", ["/PID", String(child.pid), "/T", "/F"], {
          windowsHide: true,
        });
      } catch {
        /* Already stopped. */
      }
    } else child.kill("SIGKILL");
  };
  stopActive = () => {
    if (record.status !== "RUNNING") return;
    clearTimeout(timer);
    record.status = "CANCELLED";
    record.finishedAt = new Date().toISOString();
    save();
    kill();
  };
  const timer = setTimeout(() => {
    record.status = "TIMED_OUT";
    record.finishedAt = new Date().toISOString();
    save();
    kill();
  }, jobs[request.id].timeout);
  child.on("error", (err) => {
    record.error = err.message;
    record.status = "FAILED";
  });
  child.on("close", (code) => {
    clearTimeout(timer);
    log.end();
    record.exitCode = code;
    record.finishedAt = new Date().toISOString();
    if (record.status === "RUNNING")
      record.status = code === 0 ? "SUCCEEDED" : "FAILED";
    save();
    active = null;
    stopActive = () => {};
    catalog = buildCatalog();
  });
  res.status(202).json(record);
});
app.use(express.static(path.join(studio, "dist")));
app.get("/{*splat}", (_, res) => {
  const file = path.join(studio, "dist/index.html");
  if (fs.existsSync(file)) res.sendFile(file);
  else
    res
      .status(404)
      .send("Build the Studio frontend or open the Vite dev server.");
});
app.use((err, req, res, next) => {
  void req;
  void next;
  res.status(400).json({ error: err.message });
});
export const server = app.listen(port, "127.0.0.1", () =>
  server.address() && console.log(
    `Digital Twin Studio: http://127.0.0.1:${server.address().port} · MATLAB ${fs.existsSync(matlab) ? "available" : "unavailable"}`,
  ),
);

export function shutdown() { stopActive(); server.close(); }
process.on("SIGTERM", shutdown);
process.on("SIGINT", shutdown);
