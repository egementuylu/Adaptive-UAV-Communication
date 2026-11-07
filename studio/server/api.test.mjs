import { test } from "node:test";
import assert from "node:assert/strict";
const base = process.env.STUDIO_TEST_URL || "http://127.0.0.1:4311";
// Explicit integration opt-in: start Studio then STUDIO_API_TEST=1 npm test.
test(
  "loopback API rejects cross-origin, missing token, traversal and command injection",
  { skip: !process.env.STUDIO_API_TEST },
  async () => {
    const state = await (await fetch(base + "/api/state")).json();
    assert.equal(
      (
        await fetch(base + "/api/state", {
          headers: { Origin: "https://untrusted.example" },
        })
      ).status,
      403,
    );
    assert.equal(
      (await fetch(base + "/api/source?path=../../package.json")).status,
      404,
    );
    assert.equal(
      (
        await fetch(base + "/api/jobs", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: '{"id":"tests"}',
        })
      ).status,
      403,
    );
    // Injection validation is separately tested without requiring idle MATLAB.
    assert.equal(
      (await fetch(base + "/api/runs/not-a-run/files/job.json")).status,
      404,
    );
    assert.ok(state.catalog.modules.length >= 142);
    const series = await (await fetch(base + "/api/series")).json();
    assert.ok(series.length >= 4);
    const artifact = state.runs
      .flatMap((r) => r.artifacts)
      .find((a) => a.name === "test-results.csv");
    assert.ok(artifact);
    const response = await fetch(base + artifact.url);
    assert.equal(response.status, 200);
    assert.match(await response.text(), /Name,Passed,Failed/);
    assert.equal(
      (await fetch(base + "/api/source?path=experiments%2Fdemo_week04_l0.m"))
        .status,
      200,
    );
  },
);
