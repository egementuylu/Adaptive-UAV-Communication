import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { validateRequest, seriesSchema } from "./contract.mjs";
import { jobs, buildCatalog, studio, root, walk } from "./catalog.mjs";
test("runner rejects injection, prototype keys, unexpected fields and unbounded parameters", () => {
  for (const body of [
    { id: "tests');system('bad')" },
    { id: "__proto__" },
    { id: "tests", command: "delete" },
    { id: "export", miss_m: "5;exit" },
    { id: "export", miss_m: 21 },
    { id: "export", miss_m: NaN },
  ])
    assert.throws(() => validateRequest(body, jobs));
  assert.deepEqual(validateRequest({ id: "tests" }, jobs), {
    id: "tests",
    miss_m: 5,
  });
});
test("catalog discovers every current test file and distinguishes legacy and library", () => {
  const c = buildCatalog();
  assert.equal(
    c.modules.filter((m) => m.category === "test").length,
    walk(path.join(root, "tests")).filter((p) => p.endsWith(".m")).length,
  );
  assert.ok(
    c.modules
      .filter((m) => m.category === "test")
      .every((m) => m.job === "tests"),
  );
  assert.ok(
    c.modules.filter((m) => m.category === "legacy").every((m) => !m.job),
  );
  assert.ok(c.history.some((h) => h.passed === 55 && h.failed === 0));
});
test("actual MATLAB exports satisfy schema, monotonic times and independent link results", () => {
  const p = path.join(studio, "public/data");
  assert.ok(
    fs.existsSync(p),
    "Run MATLAB exporter and copy reviewed data first",
  );
  for (const f of fs.readdirSync(p).filter((f) => f.endsWith(".json"))) {
    const v = JSON.parse(fs.readFileSync(path.join(p, f)));
    const s = seriesSchema.parse(v);
    assert.ok(
      s.samples.some((r) => r.telemetry.pathLoss_dB !== r.video.pathLoss_dB),
    );
    assert.ok(
      s.samples.every(
        (r) => Math.abs(Math.hypot(...r.enu_m) - r.range_m) < 1e-6,
      ),
    );
    const bad = structuredClone(v);
    bad.samples[1].time_s = bad.samples[0].time_s;
    assert.equal(seriesSchema.safeParse(bad).success, false);
  }
});
