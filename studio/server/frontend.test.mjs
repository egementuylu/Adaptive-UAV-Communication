import { test } from "node:test";
import assert from "node:assert/strict";
import { enuToScene, sampleAt, advanceTime } from "../src/timeline.ts";
test("3D frame transform preserves East, Up, north sign and relative range", () => {
  assert.deepEqual(enuToScene([20, 30, 40]), [2, 4, -3]);
  assert.equal(
    Math.hypot(...enuToScene([20, 30, 40])) * 10,
    Math.hypot(20, 30, 40),
  );
});
test("timeline scrubbing selects actual samples without manufacturing singular geometry", () => {
  const rows = [
    { time_s: 0, losAz_deg: 270 },
    { time_s: 1, losAz_deg: null, keyhole: true },
    { time_s: 2, losAz_deg: 90 },
  ];
  assert.equal(sampleAt(rows, 0.9), rows[1]);
  assert.equal(sampleAt(rows, -1), rows[0]);
  assert.equal(sampleAt(rows, 4), rows[2]);
  assert.equal(sampleAt([], 1), undefined);
});
test("playback speed, pause and end clamp", () => {
  assert.equal(advanceTime(3, 0.5, 4, 20), 5);
  assert.equal(advanceTime(19, 2, 4, 20), 20);
  assert.equal(advanceTime(3, 0, 1, 20), 3);
});
