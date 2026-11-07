// Copy local execution artifacts into the draft's reviewable snapshot.
import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import { studio, walk, relative } from "./catalog.mjs";
const runtime = path.join(studio, "runtime"),
  archive = path.join(studio, "validation/runs");
fs.mkdirSync(archive, { recursive: true });
for (const id of fs
  .readdirSync(runtime)
  .filter((id) => /^[a-f0-9-]{36}$/.test(id))) {
  const dir = path.join(runtime, id);
  const record = JSON.parse(
    fs.readFileSync(path.join(dir, "job.json"), "utf8"),
  );
  if (record.status === "RUNNING")
    throw new Error("Refusing to freeze running job");
  const dest = path.join(archive, id);
  if (fs.existsSync(dest)) continue;
  fs.mkdirSync(dest);
  for (const name of fs
    .readdirSync(dir)
    .filter((n) => !n.endsWith(".fig") && !n.endsWith(".mat")))
    fs.copyFileSync(path.join(dir, name), path.join(dest, name));
}
const exports = fs
  .readdirSync(runtime)
  .map((id) => path.join(runtime, id))
  .filter((d) => fs.existsSync(path.join(d, "job.json")))
  .map((d) => ({
    d,
    r: JSON.parse(fs.readFileSync(path.join(d, "job.json"), "utf8")),
  }))
  .filter(({ r }) => r.id === "export" && r.status === "SUCCEEDED")
  .sort((a, b) => b.r.startedAt.localeCompare(a.r.startedAt));
for (const f of fs
  .readdirSync(exports[0].d)
  .filter((f) => /^(overhead-|wgs84-).+\.(json|csv)$/.test(f)))
  fs.copyFileSync(
    path.join(exports[0].d, f),
    path.join(studio, "public/data", f),
  );
const hashes = Object.fromEntries(
  walk(path.join(studio, "validation"))
    .concat(walk(path.join(studio, "public/data")))
    .filter((p) => !p.endsWith("SHA256SUMS.json"))
    .map((p) => [
      relative(p),
      crypto.createHash("sha256").update(fs.readFileSync(p)).digest("hex"),
    ]),
);
fs.writeFileSync(
  path.join(studio, "validation/SHA256SUMS.json"),
  JSON.stringify(hashes, null, 2),
);
console.log(
  `Archived ${fs.readdirSync(archive).length} actual jobs; baseline export ${exports[0].r.runId}`,
);
