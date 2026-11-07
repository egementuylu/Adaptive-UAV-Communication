import { z } from "zod";
const finite = z.number().finite();
const nullable = finite.nullable();
const link = z.object({
  attenuation_dB: nullable,
  pathLoss_dB: nullable,
  rxPower_dBm: nullable,
  gain_dBi: nullable,
  margin_dB: nullable,
});
export const seriesSchema = z
  .object({
    schemaVersion: z.literal(1),
    id: z.string(),
    sourceSHA: z.string().regex(/^[a-f0-9]{40}$/),
    matlabVersion: z.string(),
    algorithmVersion: z.string(),
    generatedAt: z.string(),
    provenance: z.literal("ASSUMED"),
    frame: z.enum(["WGS84_ECEF_ENU", "ASSUMED_LOCAL_ENU_STRAIGHT_LINE"]),
    videoStatus: z.literal("RF_MODEL_ONLY_NO_FRAMES"),
    controllerPolicy: z.string(),
    inputConfig: z.record(z.string(), z.unknown()),
    mechanics: z.record(z.string(), z.unknown()),
    phaseSpec: z.record(z.string(), z.unknown()),
    mechanicalEnvelope: z.record(z.string(), z.unknown()),
    samples: z
      .array(
        z.object({
          time_s: finite.nonnegative(),
          enu_m: z.tuple([finite, finite, finite]),
          wgs84_deg_m: z.tuple([finite, finite, finite]).optional(),
          ecef_m: z.tuple([finite, finite, finite]).optional(),
          losAz_deg: nullable,
          losEl_deg: nullable,
          range_m: finite.positive(),
          pan_deg: finite,
          tilt_deg: finite,
          keyhole: z.boolean(),
          geometryValid: z.boolean(),
          commandAge_s: nullable,
          phase: z.string(),
          telemetry: link,
          video: link,
        }),
      )
      .min(3)
      .max(100000),
  })
  .superRefine((s, ctx) => {
    if (s.samples.some((v, i) => i > 0 && v.time_s <= s.samples[i - 1].time_s))
      ctx.addIssue({ code: "custom", message: "Time must strictly increase" });
  });
export function validateRequest(body, jobs) {
  if (
    !body ||
    !Object.hasOwn(jobs, body.id) ||
    Object.keys(body).some((k) => !["id", "miss_m"].includes(k))
  )
    throw new Error("Unknown job or field");
  const miss = body.miss_m ?? 5;
  if (
    typeof miss !== "number" ||
    !Number.isFinite(miss) ||
    miss < 0 ||
    miss > 20
  )
    throw new Error("miss_m must be a finite number in [0,20]");
  return { id: body.id, miss_m: miss };
}
