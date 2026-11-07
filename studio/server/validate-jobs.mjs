// Reproducible integration exercise against the actual loopback runner.
import fs from "node:fs";
import path from "node:path";
import { studio } from "./catalog.mjs";
const base = "http://127.0.0.1:4311";
const result = [];
for (const id of [
  "tests",
  "demo_week04_l0",
  "demo_shared_tracker_l1",
  "demo_cp_l1_002_overhead",
  "demo_cp_l1_002_phases_envelope",
  "demo_cp_l1_002_resolution_sensitivity",
  "runRefinedConvergence",
]) {
  const state = await (await fetch(base + "/api/state")).json();
  if (state.active) throw new Error("Another job is active");
  const start = await fetch(base + "/api/jobs", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "X-Studio-Token": state.token,
    },
    body: JSON.stringify({ id }),
  });
  if (start.status !== 202) throw new Error(await start.text());
  const job = await start.json();
  console.log(`START ${id}: ${job.runId}`);
  let finished;
  do {
    await new Promise((r) => setTimeout(r, 2000));
    const state = await (await fetch(base + "/api/state")).json();
    finished = state.runs.find((r) => r.runId === job.runId);
  } while (finished.status === "RUNNING");
  result.push(finished);
  console.log(`END ${id}: ${finished.status} exit=${finished.exitCode}`);
  fs.mkdirSync(path.join(studio, "validation"), { recursive: true });
  fs.writeFileSync(
    path.join(studio, "validation/job-summary.json"),
    JSON.stringify(result, null, 2),
  );
  if (finished.status !== "SUCCEEDED") process.exitCode = 1;
}
