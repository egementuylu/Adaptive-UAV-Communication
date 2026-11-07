export type Link = {
  attenuation_dB: number | null;
  pathLoss_dB: number | null;
  rxPower_dBm: number | null;
  gain_dBi: number | null;
  margin_dB: number | null;
};
export type Sample = {
  time_s: number;
  enu_m: [number, number, number];
  losAz_deg: number | null;
  losEl_deg: number | null;
  range_m: number;
  pan_deg: number;
  tilt_deg: number;
  keyhole: boolean;
  geometryValid: boolean;
  commandAge_s: number | null;
  phase: string;
  telemetry: Link;
  video: Link;
};
export type Series = {
  schemaVersion: 1;
  id: string;
  sourceSHA: string;
  matlabVersion: string;
  algorithmVersion: string;
  generatedAt: string;
  provenance: string;
  frame: string;
  videoStatus: string;
  controllerPolicy: string;
  inputConfig: Record<string, unknown>;
  mechanics: Record<string, unknown>;
  mechanicalEnvelope: Record<string, unknown>;
  phaseSpec: Record<string, unknown>;
  samples: Sample[];
};
export type Module = {
  id: string;
  name: string;
  category: string;
  signature: string | null;
  description: string;
  job: string | null;
  visualization: string;
  status: string;
  dependencies: string | null;
  testNames: string[];
};
export type Run = {
  id: string;
  runId: string;
  sourceSHA: string;
  status: string;
  startedAt: string;
  finishedAt?: string;
  exitCode?: number;
  error?: string;
  artifacts: { name: string; url: string }[];
};
export type History = {
  id: string;
  sourceSHA: string | null;
  metadata: Record<string, unknown>;
  passed: number;
  failed: number;
  rows: Record<string, string>[];
  provenance: string;
};
export type State = {
  catalog: {
    sourceSHA: string;
    modules: Module[];
    history: History[];
    jobs: Record<string, { label: string; kind: string; timeout: number }>;
    gaps: string[];
  };
  runs: Run[];
  active: string | null;
  token: string;
  matlabAvailable: boolean;
};
