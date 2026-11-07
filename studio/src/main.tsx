import { useState, useEffect, useMemo } from "react";
import { createRoot } from "react-dom/client";
import {
  AreaChart,
  Area,
  Line,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  ResponsiveContainer,
  ReferenceLine,
} from "recharts";
import {
  Activity,
  Box,
  FlaskConical,
  TestTube2,
  FolderOpen,
  Play,
  Pause,
  SkipBack,
  ChevronRight,
  Radio,
  Video,
  GitBranch,
  ScanLine,
  ExternalLink,
  RefreshCw,
  CheckCircle2,
  AlertTriangle,
  Layers,
  Search,
  Clock,
  Download,
} from "lucide-react";
import { ArtifactView } from "./visualizations";
import { sampleAt, advanceTime } from "./timeline";
import { lazy, Suspense } from "react";
const Scene = lazy(() => import("./Scene"));
import type { State, Series, Sample, Module, Link as RFLink } from "./types";
import TrackerPlot from "./TrackerPlot";
import "./style.css";
import VideoFrames from "./VideoFrames";
const num = (n: number | null | undefined, d = 1) =>
  n == null ? "Unavailable" : n.toFixed(d);
const source = (id: string) => `/api/source?path=${encodeURIComponent(id)}`;
const title = (id: string) =>
  ({
    "overhead-0": "Zenith crossing · 0 m miss",
    "overhead-5": "Near overhead",
    "overhead-20": "Offset pass · 20 m miss",
    "wgs84-tracker": "WGS84 shared tracker",
  })[id] || id;
const pluginKinds = [
  "time-series",
  "scalar",
  "table",
  "video",
  "test-suite",
  "artifact",
  "source",
];
function Chart({
  series,
  s,
  link,
  compare,
  metric,
}: {
  series: Series;
  s: Sample;
  link: "telemetry" | "video";
  compare?: Series;
  metric: keyof RFLink;
}) {
  const data = useMemo(
    () =>
      series.samples.map((r) => ({
        time: r.time_s,
        attenuation: r[link][metric],
        comparison: compare?.samples.reduce(
          (best, v) =>
            Math.abs(v.time_s - r.time_s) < Math.abs(best.time_s - r.time_s)
              ? v
              : best,
          compare.samples[0],
        )[link][metric],
      })),
    [series, link, compare, metric],
  );
  return (
    <ResponsiveContainer width="100%" height={105}>
      <AreaChart
        data={data}
        margin={{ top: 8, right: 8, left: -30, bottom: 0 }}
      >
        <defs>
          <linearGradient id={link} x1="0" y1="0" x2="0" y2="1">
            <stop
              offset="0%"
              stopColor={link === "video" ? "#ac8bfa" : "#3ad9ba"}
              stopOpacity={0.3}
            />
            <stop offset="100%" stopColor="#102132" stopOpacity={0} />
          </linearGradient>
        </defs>
        <CartesianGrid stroke="#203044" vertical={false} />
        <XAxis
          dataKey="time"
          type="number"
          domain={["dataMin", "dataMax"]}
          tick={{ fill: "#72849a", fontSize: 10 }}
          tickLine={false}
          axisLine={false}
        />
        <YAxis
          tick={{ fill: "#72849a", fontSize: 10 }}
          tickLine={false}
          axisLine={false}
        />
        <Tooltip
          contentStyle={{
            background: "#0e1b2d",
            border: "1px solid #334155",
            fontSize: 11,
          }}
          labelFormatter={(v) => `${v} s`}
        />
        <Area
          type="linear"
          dataKey="attenuation"
          stroke={link === "video" ? "#ac8bfa" : "#3ad9ba"}
          fill={`url(#${link})`}
          isAnimationActive={false}
        />
        {compare && (
          <Line
            dataKey="comparison"
            stroke="#eec57a"
            dot={false}
            isAnimationActive={false}
          />
        )}
        <ReferenceLine x={s.time_s} stroke="#d5e8ff" strokeDasharray="3 3" />
      </AreaChart>
    </ResponsiveContainer>
  );
}
function RFPanel({
  link,
  values,
  series,
  s,
  compare,
}: {
  link: "telemetry" | "video";
  values: RFLink;
  series: Series;
  s: Sample;
  compare?: Series;
}) {
  const vid = link === "video";
  const [metric, setMetric] = useState<keyof RFLink>("attenuation_dB");
  return (
    <section className={`panel rf ${vid ? "purple" : "mint"}`}>
      <div className="panel-title">
        <span>
          {vid ? <Video size={15} /> : <Radio size={15} />}{" "}
          {vid ? "VIDEO LINK" : "TELEMETRY LINK"}
        </span>
        <span className="pill">{vid ? "5.735 GHz" : "900 MHz"}</span>
      </div>
      <div className="rf-value">
        {num(values.attenuation_dB, 2)} <small>dB</small>
        <span>pointing attenuation</span>
      </div>
      <select
        className="chart-metric"
        aria-label={`${link} chart metric`}
        value={metric}
        onChange={(e) => setMetric(e.target.value as keyof RFLink)}
      >
        {(
          ["attenuation_dB", "rxPower_dBm", "pathLoss_dB", "gain_dBi"] as const
        ).map((k) => (
          <option key={k} value={k}>
            {k}
          </option>
        ))}
      </select>
      <Chart {...{ series, s, link, compare, metric }} />
      <div className="metric-grid">
        <Metric
          label="Received power"
          value={`${num(values.rxPower_dBm, 2)} dBm`}
        />
        <Metric
          label="Free-space loss"
          value={`${num(values.pathLoss_dB, 2)} dB`}
        />
        <Metric label="Receive gain" value={`${num(values.gain_dBi, 2)} dBi`} />
        <Metric
          label="Link margin"
          value={
            values.margin_dB === null
              ? "Threshold unknown"
              : `${num(values.margin_dB)} dB`
          }
        />
      </div>
      {vid && (
        <div className="model-only">
          <Video size={14} /> RF MODEL ONLY · No frame source
        </div>
      )}
    </section>
  );
}
function Metric({ label, value }: { label: string; value: string }) {
  return (
    <div className="metric">
      <span>{label}</span>
      <strong>{value}</strong>
    </div>
  );
}
function App() {
  const [state, setState] = useState<State | null>(null),
    [series, setSeries] = useState<Series[]>([]),
    [selected, setSelected] = useState("overhead-5"),
    [tab, setTab] = useState("Flight studio"),
    [time, setTime] = useState(0),
    [playing, setPlaying] = useState(false),
    [speed, setSpeed] = useState(1),
    [view, setView] = useState("orbit"),
    [showLOS, setLOS] = useState(true),
    [error, setError] = useState(""),
    [query, setQuery] = useState(""),
    [category, setCategory] = useState("all"),
    [module, setModule] = useState<Module | null>(null),
    [media, setMedia] = useState<string | null>(null),
    [artifact, setArtifact] = useState<{ name: string; text: string } | null>(
      null,
    ),
    [compareId, setCompareId] = useState(""),
    [miss, setMiss] = useState(5),
    [testHistory, setTestHistory] = useState<
      {
        runId: string;
        status: string;
        sourceSHA: string;
        rows: Record<string, string>[];
      }[]
    >([]);
  async function refresh() {
    try {
      const [a, b, c] = await Promise.all([
        fetch("/api/state"),
        fetch("/api/series"),
        fetch("/api/test-history"),
      ]);
      if (!a.ok || !b.ok || !c.ok)
        throw new Error("Studio service unavailable");
      setState(await a.json());
      setSeries(await b.json());
      setTestHistory(await c.json());
    } catch (e) {
      setError(String(e));
    }
  }
  useEffect(() => {
    window.scrollTo(0, 0);
  }, [tab]);
  useEffect(() => {
    void refresh();
    const id = setInterval(() => void refresh(), 4000);
    return () => clearInterval(id);
  }, []);
  const current = series.find((r) => r.id === selected) || series[0],
    compare = series.find((r) => r.id === compareId);
  const duration = current?.samples.at(-1)?.time_s || 0;
  useEffect(() => {
    if (playing && duration > 0 && time >= duration) setPlaying(false);
  }, [playing, time, duration]);
  useEffect(() => {
    if (!playing) return;
    let last = performance.now();
    const id = setInterval(() => {
      const now = performance.now(),
        dt = (now - last) / 1000;
      last = now;
      setTime((t) => advanceTime(t, dt, speed, duration));
    }, 30);
    return () => clearInterval(id);
  }, [playing, speed, duration]);
  const s = current ? sampleAt(current.samples, time) : undefined;
  async function run(id: string) {
    if (!state) return;
    setError("");
    try {
      const r = await fetch("/api/jobs", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "X-Studio-Token": state.token,
        },
        body: JSON.stringify({ id, miss_m: miss }),
      });
      if (!r.ok) throw new Error((await r.json()).error);
      await refresh();
    } catch (e) {
      setError(String(e));
    }
  }
  async function open(name: string, url: string) {
    try {
      const r = await fetch(url);
      if (!r.ok) throw new Error(`Artifact unavailable (${r.status})`);
      setArtifact({ name, text: await r.text() });
    } catch (e) {
      setError(String(e));
    }
  }
  const visible =
    state?.catalog.modules.filter(
      (m) =>
        (category === "all" || m.category === category) &&
        `${m.id} ${m.description} ${m.testNames.join(" ")}`
          .toLowerCase()
          .includes(query.toLowerCase()),
    ) || [];
  const historical = state?.catalog.history.find(
    (h) => h.passed === 55 && h.failed === 0,
  );
  const latestTests = testHistory[0];
  return (
    <div className="app">
      <aside className="sidebar">
        <div className="brand">
          <div className="brand-mark">
            <ScanLine size={23} />
          </div>
          <div>
            ADAPTIVE UAV<small>DIGITAL TWIN STUDIO</small>
          </div>
        </div>
        <div className="workspace-label">
          ENGINEERING WORKSPACE <span>01</span>
        </div>
        <nav>
          {[
            { name: "Flight studio", icon: Box },
            { name: "Experiment lab", icon: FlaskConical },
            { name: "Test explorer", icon: TestTube2 },
            { name: "Evidence library", icon: FolderOpen },
            { name: "Run history", icon: Clock },
            { name: "Architecture", icon: Layers },
          ].map(({ name, icon: Icon }) => (
            <button
              key={name}
              className={tab === name ? "active" : ""}
              onClick={() => {
                setTab(name);
                setModule(null);
                setCategory(
                  name === "Test explorer"
                    ? "test"
                    : name === "Experiment lab"
                      ? "experiment"
                      : name === "Evidence library"
                        ? "evidence"
                        : "all",
                );
                setQuery("");
              }}
            >
              <Icon size={17} />
              {name}
              {name === "Test explorer" && (
                <span>
                  {state?.catalog.modules.filter((m) => m.category === "test")
                    .length || "–"}
                </span>
              )}
            </button>
          ))}
        </nav>
        <div className="sidebar-section">
          <p>MODULE OUTPUT TYPES</p>
          {pluginKinds.map((k, i) => (
            <div className="plugin" key={k}>
              <span className={`dot dot${i % 3}`} />
              {k}
            </div>
          ))}
        </div>
        <div className="sidebar-bottom">
          <div className="pill amber">CP-L1-002 · OPEN</div>
          <p>
            Physical controller policy
            <br />
            awaiting validation
          </p>
          <div className="branch">
            <GitBranch size={13} /> feature/windows-desktop-studio
          </div>
        </div>
      </aside>
      <main>
        <header>
          <div className="breadcrumbs">
            Workspace <ChevronRight size={12} /> Adaptive UAV Communication{" "}
            <ChevronRight size={12} />
            <b>{tab}</b>
          </div>
          <div className="header-status">
            <span className="dot" />
            {state?.active
              ? "MATLAB job running"
              : state
                ? "Local workspace connected"
                : "Connecting…"}
            <span className="pill">MVP / DRAFT</span>
          </div>
        </header>
        <div className="page-title">
          <div>
            <div className="eyebrow">SIMULATION & VERIFICATION PLATFORM</div>
            <h1>{tab}</h1>
            <p>
              {tab === "Flight studio"
                ? "Recorded MATLAB trajectories · independent telemetry and video RF models"
                : "Discover, run and inspect the project’s actual engineering work."}
            </p>
          </div>
          <button className="subtle" onClick={() => void refresh()}>
            <RefreshCw size={14} />
            Refresh
          </button>
        </div>
        {error && (
          <div role="alert" className="error">
            <AlertTriangle size={16} />
            {error}
            <button onClick={() => setError("")}>Dismiss</button>
          </div>
        )}
        {tab === "Flight studio" && (
          <>
            <div className="scenario-bar">
              <div>
                <span className="field-label">SCENARIO</span>
                <select
                  aria-label="Scenario"
                  value={current?.id || ""}
                  onChange={(e) => {
                    setSelected(e.target.value);
                    setTime(0);
                    setPlaying(false);
                  }}
                >
                  {series.map((v) => (
                    <option key={v.id} value={v.id}>
                      {title(v.id)}
                      {v.id === "overhead-5"
                        ? ` · ${String(v.inputConfig.selectedMiss_m)} m miss`
                        : ""}
                    </option>
                  ))}
                </select>
              </div>
              <div>
                <span className="field-label">COMPARE ATTENUATION</span>
                <select
                  aria-label="Compare scenario"
                  value={compareId}
                  onChange={(e) => setCompareId(e.target.value)}
                >
                  <option value="">No comparison</option>
                  {series
                    .filter((r) => r.id !== current?.id)
                    .map((v) => (
                      <option key={v.id} value={v.id}>
                        {title(v.id)}
                        {v.id === "overhead-5"
                          ? ` · ${String(v.inputConfig.selectedMiss_m)} m miss`
                          : ""}
                      </option>
                    ))}
                </select>
              </div>
              <span className="pill amber">ASSUMED / SYNTHETIC</span>
              <span className="scenario-note">Recorded MATLAB replay</span>
            </div>
            {current && s ? (
              <>
                <div className="flight-layout">
                  <div className="left-column">
                    <section className="panel viewport">
                      <div className="viewport-head">
                        <span>
                          <Box size={15} /> LOCAL ENU WORLD{" "}
                          <small>1 scene unit = 10 m</small>
                        </span>
                        <div>
                          {["orbit", "top", "station"].map((v) => (
                            <button
                              key={v}
                              className={view === v ? "selected" : ""}
                              onClick={() => setView(v)}
                            >
                              {v}
                            </button>
                          ))}
                        </div>
                      </div>
                      <div className="canvas">
                        <Suspense
                          fallback={
                            <div className="empty">Loading 3D scene…</div>
                          }
                        >
                          <Scene
                            series={current}
                            s={s}
                            view={view}
                            showLOS={showLOS}
                          />
                        </Suspense>
                        <div className="scene-badges">
                          <span className="pill">
                            {current.frame === "WGS84_ECEF_ENU"
                              ? "WGS84 → ECEF → ENU"
                              : "LOCAL ENU · ASSUMED"}
                          </span>
                          <span className={`pill ${s.keyhole ? "amber" : ""}`}>
                            {s.keyhole
                              ? "KEYHOLE · PAN HOLD"
                              : s.geometryValid
                                ? "GEOMETRY VALID"
                                : "GEOMETRY INVALID"}
                          </span>
                        </div>
                        <div className="scene-legend">
                          <span style={{ color: "#48c8b7" }}>
                            ━ Flight path
                          </span>
                          <span style={{ color: "#58baff" }}>┄ LOS</span>
                          <span style={{ color: "#bc9aff" }}>
                            ━ Mount direction
                          </span>
                          <label>
                            <input
                              type="checkbox"
                              checked={showLOS}
                              onChange={(e) => setLOS(e.target.checked)}
                            />{" "}
                            Vectors
                          </label>
                        </div>
                        <div className="scene-coords">
                          E {num(s.enu_m[0])} m<br />N {num(s.enu_m[1])} m<br />
                          U {num(s.enu_m[2])} m
                        </div>
                        <div className="scene-help">
                          Drag to orbit · Scroll to zoom · Right drag to pan
                        </div>
                      </div>
                      <div className="timeline">
                        <div className="playback">
                          <button
                            aria-label="Restart"
                            onClick={() => {
                              setTime(0);
                              setPlaying(false);
                            }}
                          >
                            <SkipBack size={15} />
                          </button>
                          <button
                            aria-label={playing ? "Pause" : "Play"}
                            className="play-button"
                            onClick={() => {
                              if (time >= duration) setTime(0);
                              setPlaying(!playing);
                            }}
                          >
                            {playing ? <Pause size={16} /> : <Play size={16} />}
                          </button>
                          <strong>
                            {num(s.time_s, 2)} <span>/ {num(duration)} s</span>
                          </strong>
                          <select
                            aria-label="Playback speed"
                            value={speed}
                            onChange={(e) => setSpeed(Number(e.target.value))}
                          >
                            {[0.25, 0.5, 1, 2, 4].map((v) => (
                              <option key={v} value={v}>
                                {v}×
                              </option>
                            ))}
                          </select>
                          <span className="phase">{s.phase.toUpperCase()}</span>
                        </div>
                        <input
                          aria-label="Simulation time"
                          type="range"
                          min={0}
                          max={duration}
                          step={0.02}
                          value={time}
                          onChange={(e) => {
                            setTime(Number(e.target.value));
                            setPlaying(false);
                          }}
                        />
                        <div className="phase-track">
                          {current.id.startsWith("overhead") ? (
                            <>
                              <span>ACQUISITION · 0–4 s</span>
                              <span>APPROACH · 4–8 s</span>
                              <span>OVERHEAD · 8–12 s</span>
                              <span>EXIT · 12–20 s</span>
                            </>
                          ) : (
                            <span>WGS84 TRACKING · 0–20 s</span>
                          )}
                        </div>
                      </div>
                    </section>
                    <div className="below-scene">
                      <section className="panel tracker">
                        <div className="panel-title">
                          <span>
                            <Activity size={15} /> TRACKER & LINE OF SIGHT
                          </span>
                          <span className="pill">SLEW</span>
                        </div>
                        <div className="tracker-stats">
                          <Metric
                            label="Mount pan"
                            value={`${num(s.pan_deg)}°`}
                          />
                          <Metric
                            label="Mount tilt"
                            value={`${num(s.tilt_deg)}°`}
                          />
                          <Metric
                            label="LOS azimuth"
                            value={
                              s.losAz_deg === null
                                ? "Undefined at zenith"
                                : `${num(s.losAz_deg)}°`
                            }
                          />
                          <Metric
                            label="LOS elevation"
                            value={`${num(s.losEl_deg)}°`}
                          />
                          <Metric
                            label="Slant range"
                            value={`${num(s.range_m)} m`}
                          />
                          <Metric
                            label="Command age"
                            value={
                              s.commandAge_s === null
                                ? "No command yet"
                                : `${num(s.commandAge_s, 2)} s`
                            }
                          />
                        </div>
                        <TrackerPlot series={current} s={s} />
                        <div className="mechanical">
                          <AlertTriangle size={15} />
                          <span>
                            Run-wide sampled mechanical estimate ·{" "}
                            {Object.entries(current.mechanics)
                              .filter(
                                ([k, v]) => /Violated$/.test(k) && v === true,
                              )
                              .map(([k]) => k.replace(/([A-Z])/g, " $1"))
                              .join(", ") ||
                              "No sampled envelope violation flagged"}
                            <small>
                              Cable twist unobservable · Acceleration unbounded
                              in model · Policy OPEN
                            </small>
                          </span>
                          <button
                            onClick={() =>
                              setArtifact({
                                name: "Mechanical estimate & assumptions",
                                text: JSON.stringify(
                                  {
                                    mechanics: current.mechanics,
                                    envelope: current.mechanicalEnvelope,
                                  },
                                  null,
                                  2,
                                ),
                              })
                            }
                          >
                            Inspect
                          </button>
                        </div>
                      </section>
                    </div>
                  </div>
                  <div className="right-column">
                    <RFPanel
                      link="telemetry"
                      values={s.telemetry}
                      series={current}
                      s={s}
                      compare={compare}
                    />
                    <RFPanel
                      link="video"
                      values={s.video}
                      series={current}
                      s={s}
                      compare={compare}
                    />
                    <section className="panel provenance">
                      <div className="panel-title">
                        <span>
                          <GitBranch size={14} /> PROVENANCE
                        </span>
                        <CheckCircle2 size={14} />
                      </div>
                      <Metric
                        label="Tested model source"
                        value={current.sourceSHA.slice(0, 12)}
                      />
                      <Metric label="MATLAB" value={current.matlabVersion} />
                      <Metric label="Export" value={current.generatedAt} />
                      <button
                        onClick={() =>
                          setArtifact({
                            name: "Scenario contract / provenance",
                            text: JSON.stringify(current, null, 2),
                          })
                        }
                      >
                        Open inputs & full export <ExternalLink size={12} />
                      </button>
                    </section>
                  </div>
                </div>
                <div className="panel run-controls">
                  <div>
                    <span className="field-label">NEW MATLAB EXPORT</span>
                    <p>
                      Changes apply to the near-overhead scenario. Fixed
                      manifest speed, altitude and timing.
                    </p>
                  </div>
                  <label>
                    Lateral miss{" "}
                    <input
                      aria-label="Lateral miss metres"
                      type="number"
                      min={0}
                      max={20}
                      value={miss}
                      onChange={(e) => setMiss(Number(e.target.value))}
                    />{" "}
                    m
                  </label>
                  <button
                    className="primary"
                    disabled={
                      !!state?.active ||
                      !state?.matlabAvailable ||
                      !Number.isFinite(miss) ||
                      miss < 0 ||
                      miss > 20
                    }
                    onClick={() => void run("export")}
                  >
                    <Play size={13} />
                    Run & export
                  </button>
                </div>
              </>
            ) : (
              <div className="panel empty">
                {state
                  ? "No verified time series available. Run the MATLAB exporter."
                  : "Connecting to local Studio service…"}
                <button
                  disabled={!state?.matlabAvailable || !!state?.active}
                  onClick={() => void run("export")}
                >
                  Generate MATLAB series
                </button>
              </div>
            )}
          </>
        )}
        {tab === "Test explorer" && (
          <div className="summary-cards">
            <div className="panel">
              <span>HISTORICAL REPOSITORY EVIDENCE</span>
              <strong>
                {historical
                  ? `${historical.passed} / ${historical.passed + historical.failed}`
                  : "Unavailable"}{" "}
                <small>PASS</small>
              </strong>
              <a href={source(historical?.id || "")} target="_blank">
                Open original CSV <ExternalLink size={12} />
              </a>
              <p>
                Tested SHA{" "}
                {historical?.sourceSHA?.slice(0, 12) || "See linked metadata"} ·
                not a fresh run
              </p>
            </div>
            <div className="panel">
              <span>THIS STUDIO · LATEST MATLAB RUN</span>
              <strong>
                {latestTests
                  ? `${latestTests.rows.filter((r) => r.Passed === "1").length} / ${latestTests.rows.length}`
                  : "Not run"}{" "}
                <small>{latestTests?.status || "NO RESULT"}</small>
              </strong>
              <p>
                {latestTests
                  ? `SHA ${latestTests.sourceSHA.slice(0, 12)}`
                  : "Actual results appear after execution."}
              </p>
              <button
                className="primary"
                disabled={!!state?.active || !state?.matlabAvailable}
                onClick={() => void run("tests")}
              >
                <Play size={13} />
                Run full suite
              </button>
            </div>
            <div className="panel">
              <span>DISCOVERY</span>
              <strong>
                {state?.catalog.modules.filter((m) => m.category === "test")
                  .length || 0}{" "}
                <small>test files</small>
              </strong>
              <p>
                MATLAB TestSuite discovery is authoritative at run time. Error
                diagnostics are retained in job logs.
              </p>
            </div>
          </div>
        )}
        {["Experiment lab", "Test explorer", "Evidence library"].includes(
          tab,
        ) && (
          <div className="explorer-layout">
            <section className="panel explorer">
              <div className="explorer-toolbar">
                <div className="search">
                  <Search size={14} />
                  <input
                    aria-label="Search inventory"
                    placeholder="Find a module, test or evidence…"
                    value={query}
                    onChange={(e) => setQuery(e.target.value)}
                  />
                </div>
                <select
                  aria-label="Inventory category"
                  value={category}
                  onChange={(e) => setCategory(e.target.value)}
                >
                  {[
                    "all",
                    "experiment",
                    "function",
                    "test",
                    "config",
                    "evidence",
                    "legacy",
                    "support",
                  ].map((k) => (
                    <option key={k} value={k}>
                      {k}
                    </option>
                  ))}
                </select>
                <span>{visible.length} entries</span>
              </div>
              <div className="module-list">
                {visible.map((m) => (
                  <button
                    className={
                      module?.id === m.id ? "module-row chosen" : "module-row"
                    }
                    key={m.id}
                    onClick={() => setModule(m)}
                  >
                    <span className="module-icon">
                      {m.category === "test" ? (
                        <TestTube2 size={17} />
                      ) : m.category === "experiment" ? (
                        <FlaskConical size={17} />
                      ) : (
                        <FolderOpen size={17} />
                      )}
                    </span>
                    <span>
                      <strong>{m.name}</strong>
                      <small>{m.id}</small>
                    </span>
                    <span className={`pill ${m.job ? "mint" : ""}`}>
                      {m.job
                        ? "RUNNABLE"
                        : m.category === "legacy"
                          ? "LEGACY"
                          : "SOURCE"}
                    </span>
                    <ChevronRight size={14} />
                  </button>
                ))}
              </div>
            </section>
            <section className="panel module-detail">
              {module ? (
                <>
                  <div className="eyebrow">
                    {module.category.toUpperCase()} / {module.visualization}
                  </div>
                  <h2>{module.name}</h2>
                  <code>{module.signature || module.id}</code>
                  <p className="module-description">
                    {module.description ||
                      "Repository artifact. Open the source to inspect its contents and provenance."}
                  </p>
                  <div className="detail-meta">
                    <Metric label="Execution" value={module.status} />
                    <Metric label="Provenance" value="See source / manifest" />
                    <Metric
                      label="Model SHA"
                      value={state?.catalog.sourceSHA.slice(0, 12) || ""}
                    />
                  </div>
                  {module.dependencies && (
                    <div className="warning">{module.dependencies}</div>
                  )}
                  {module.testNames.length > 0 && (
                    <div className="test-names">
                      <p>
                        {latestTests
                          ? "Latest Studio execution"
                          : "Historical repository evidence"}{" "}
                        · exact test name match
                      </p>
                      {module.testNames.map((name) => {
                        const result = (
                          latestTests?.rows || historical?.rows
                        )?.find((r) => r.Name === `${module.name}/${name}`);
                        return (
                          <div key={name}>
                            <span
                              className={`pill ${result?.Passed === "1" ? "mint" : ""}`}
                            >
                              {result
                                ? result.Passed === "1"
                                  ? "PASS"
                                  : "FAIL"
                                : "NOT RUN"}
                            </span>
                            <span>{name}</span>
                          </div>
                        );
                      })}
                    </div>
                  )}
                  <div className="actions">
                    {/\.(slx|fig|mat)$/.test(module.id) ? (
                      <a href={source(module.id)} download>
                        Download binary model
                      </a>
                    ) : (
                      <button
                        onClick={() => void open(module.id, source(module.id))}
                      >
                        <FolderOpen size={14} />
                        Open source / artifact
                      </button>
                    )}
                    <a
                      href={`https://github.com/egementuylu/Adaptive-UAV-Communication/blob/${state?.catalog.sourceSHA}/${module.id}`}
                      target="_blank"
                      rel="noreferrer"
                    >
                      GitHub <ExternalLink size={12} />
                    </a>
                    {module.job && (
                      <button
                        className="primary"
                        disabled={!!state?.active || !state?.matlabAvailable}
                        onClick={() => void run(module.job!)}
                      >
                        <Play size={13} />
                        {module.job === "tests"
                          ? "Run test suite"
                          : "Run module"}
                      </button>
                    )}
                  </div>
                  <small>
                    Runs use fixed reviewed wrappers. Full inputs, outputs, logs
                    and plots appear below.
                  </small>
                </>
              ) : (
                <div className="empty">
                  <Layers size={30} />
                  Select an entry to inspect its inputs, source and execution
                  adapter.
                </div>
              )}
            </section>
          </div>
        )}
        {tab === "Architecture" && (
          <div className="panel architecture">
            <div className="eyebrow">VERSIONED DATA CONTRACT · v1</div>
            <h2>Scientific models stay in MATLAB.</h2>
            <p>
              The Studio discovers source modules and delegates execution to
              bounded adapters. The viewer consumes validated ENU / two-link
              time series, never aggregate CSV geometry.
            </p>
            <div className="pipeline">
              {[
                "Repository inventory",
                "Allowlisted MATLAB job",
                "JSON / CSV / plots / logs",
                "Schema validation",
                "3D + visualization plugins",
              ].map((v) => (
                <div key={v}>
                  <Layers size={20} />
                  {v}
                </div>
              ))}
            </div>
            <h3>Visualization extension types</h3>
            <div className="plugin-tags">
              {pluginKinds.map((k) => (
                <span className="pill" key={k}>
                  {k}
                </span>
              ))}
            </div>
            <h3>Coverage and extension gaps</h3>
            {state?.catalog.gaps.map((g) => (
              <p key={g} className="gap">
                <AlertTriangle size={15} />
                {g}
              </p>
            ))}
            <p>
              New algorithms require a registered runner and a visualization
              adapter; registration never grants arbitrary MATLAB execution.
            </p>
          </div>
        )}
        {state && tab === "Run history" && (
          <section className="panel jobs">
            <div className="panel-title">
              <span>
                <Clock size={15} /> EXECUTION & ARTIFACT HISTORY
              </span>
              <span>{state.runs.length} local jobs</span>
              <button disabled={!!state.active || !state.matlabAvailable} onClick={() => void run("videoFrames")}>Generate synthetic JPEG frames</button>
            </div>
            {state.runs.length === 0 ? (
              <p>
                No local jobs yet. Historical evidence is available in the
                library.
              </p>
            ) : (
              state.runs.map((r) => (
                <div key={r.runId} className="job-row">
                  <div>
                    <span
                      className={`pill ${r.status === "SUCCEEDED" ? "mint" : r.status === "RUNNING" ? "" : "amber"}`}
                    >
                      {r.status}
                    </span>
                    <strong>{state.catalog.jobs[r.id]?.label || r.id}</strong>
                    <small>
                      {r.startedAt} · {r.sourceSHA.slice(0, 12)} · exit{" "}
                      {r.exitCode ?? "pending"}
                    </small>
                    {r.error && <p className="warning">{r.error}</p>}
                  </div>
                  <VideoFrames files={r.artifacts} />
                  <div className="artifacts">
                    {r.artifacts.filter((a) => !/^frame-[0-9]{3}\.jpg$/.test(a.name)).map((a) =>
                      /\.(png|jpg|jpeg|pdf|fig|mat|slx)$/.test(a.name) ? (
                        <button key={a.name} onClick={() => setMedia(a.url)}>{a.name}</button>
                      ) : (
                        <button
                          key={a.name}
                          onClick={() => void open(a.name, a.url)}
                        >
                          {a.name}
                        </button>
                      ),
                    )}
                  </div>
                </div>
              ))
            )}
          </section>
        )}
        <footer>
          <span>
            <span className="dot" /> {state?.catalog.modules.length || "–"}{" "}
            repository entries indexed ·{" "}
            {state?.catalog.sourceSHA.slice(0, 12) || "loading"}
          </span>
          <span>ASSUMED models · CP-L1-002 OPEN · no physical actuation</span>
        </footer>
      </main>
      {media && (<div className="modal-backdrop" onClick={() => setMedia(null)}><div className="artifact-modal" onClick={e => e.stopPropagation()}><button onClick={() => setMedia(null)}>Close image</button><img src={media} alt="Generated MATLAB artifact" style={{maxWidth:"100%",maxHeight:"80vh",objectFit:"contain"}} /></div></div>)}
      {artifact && (
        <div className="modal-backdrop" onClick={() => setArtifact(null)}>
          <section
            className="artifact-modal"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="panel-title">
              <span>
                <FolderOpen size={16} />
                {artifact.name}
              </span>
              <div>
                <a
                  download={artifact.name.split("/").at(-1)}
                  href={
                    "data:text/plain;charset=utf-8," +
                    encodeURIComponent(artifact.text)
                  }
                >
                  <Download size={14} />
                  Download
                </a>
                <button
                  aria-label="Close artifact"
                  onClick={() => setArtifact(null)}
                >
                  Close ×
                </button>
              </div>
            </div>
            <Artifact text={artifact.text} name={artifact.name} />
          </section>
        </div>
      )}
    </div>
  );
}
function Artifact(props: { text: string; name: string }) {
  return <ArtifactView {...props} />;
}
createRoot(document.getElementById("root")!).render(<App />);
