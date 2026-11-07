import type { Sample } from "./types.ts";
/** Scene coordinates: ENU metres -> Three.js East, Up, South at 1:10. */
export function enuToScene(
  p: [number, number, number],
): [number, number, number] {
  return [p[0] / 10, p[2] / 10, -p[1] / 10];
}
/** Discrete replay: use an actual sample; do not interpolate through singularities. */
export function sampleAt(samples: Sample[], time: number): Sample | undefined {
  return samples.reduce<Sample | undefined>(
    (best, r) =>
      !best || Math.abs(r.time_s - time) < Math.abs(best.time_s - time)
        ? r
        : best,
    undefined,
  );
}
export function advanceTime(
  time: number,
  elapsed: number,
  speed: number,
  duration: number,
) {
  return Math.min(duration, Math.max(0, time + Math.max(0, elapsed) * speed));
}
