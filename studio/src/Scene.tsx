import { Component, Suspense, useMemo } from "react";
import type { ReactNode } from "react";
import { Canvas } from "@react-three/fiber";
import { OrbitControls, Grid, Line, Html } from "@react-three/drei";
import type { Series, Sample } from "./types";
import { enuToScene } from "./timeline";
const rad = (v: number) => (v * Math.PI) / 180;
class Boundary extends Component<{ children: ReactNode }, { error: boolean }> {
  state = { error: false };
  static getDerivedStateFromError() {
    return { error: true };
  }
  render() {
    return this.state.error ? (
      <div className="empty">
        3D renderer unavailable. Enable WebGL; exported results remain
        accessible.
      </div>
    ) : (
      this.props.children
    );
  }
}
function Aircraft({
  at,
  heading,
}: {
  at: [number, number, number];
  heading: number;
}) {
  return (
    <group position={at} rotation={[0, heading, 0]} scale={1.5}>
      <mesh rotation={[Math.PI / 2, 0, 0]}>
        <capsuleGeometry args={[0.14, 1.55, 5, 12]} />
        <meshStandardMaterial color="#dbeafe" metalness={0.6} roughness={0.3} />
      </mesh>
      <mesh position={[0, 0, 0.05]} rotation={[0, 0, 0.04]}>
        <boxGeometry args={[3.4, 0.065, 0.55]} />
        <meshStandardMaterial color="#72e2d4" />
      </mesh>
      <mesh position={[0, 0.1, 0.85]}>
        <boxGeometry args={[1.1, 0.05, 0.3]} />
        <meshStandardMaterial color="#cedbea" />
      </mesh>
      <mesh position={[0, 0.23, 0.82]}>
        <boxGeometry args={[0.06, 0.45, 0.35]} />
        <meshStandardMaterial color="#54b5ff" />
      </mesh>
      <Html position={[0, 1, 0]} center>
        <span className="scene-label">UAV · ENU replay</span>
      </Html>
    </group>
  );
}
function World({
  series,
  s,
  view,
  showLOS,
}: {
  series: Series;
  s: Sample;
  view: string;
  showLOS: boolean;
}) {
  const track = useMemo(
    () => series.samples.map((r) => enuToScene(r.enu_m)),
    [series],
  );
  const at = enuToScene(s.enu_m);
  const span = Math.max(12, ...track.flatMap((v) => v.map(Math.abs)));
  const pan = rad(s.pan_deg),
    tilt = rad(s.tilt_deg);
  const pointing: [number, number, number] = [
    Math.sin(pan) * Math.cos(tilt) * span * 0.55,
    Math.sin(tilt) * span * 0.55,
    -Math.cos(pan) * Math.cos(tilt) * span * 0.55,
  ];
  const i = series.samples.indexOf(s),
    prev = track[Math.max(0, i - 1)],
    next = track[Math.min(track.length - 1, i + 1)];
  const heading = Math.atan2(-(next[0] - prev[0]), -(next[2] - prev[2]));
  const cam: [number, number, number] =
    view === "top"
      ? [0, span * 1.8, 0.01]
      : view === "station"
        ? [0, 2, span * 0.15]
        : [span * 1.15, span * 0.85, span * 1.15];
  return (
    <Canvas
      key={view + series.id}
      camera={{ position: cam, fov: 48, near: 0.1, far: 10000 }}
      dpr={[1, 1.7]}
    >
      <color attach="background" args={["#09121f"]} />
      <fog attach="fog" args={["#09121f", span * 2, span * 6]} />
      <ambientLight intensity={1.4} />
      <directionalLight position={[10, 40, 15]} intensity={2.5} />
      <Grid
        args={[span * 5, span * 5]}
        cellSize={span / 12}
        sectionSize={span / 3}
        cellColor="#1d3545"
        sectionColor="#315266"
        fadeDistance={span * 5}
        position={[0, -0.1, 0]}
        infiniteGrid
      />
      <Line
        points={track}
        color="#48c8b7"
        lineWidth={1.7}
        transparent
        opacity={0.55}
      />
      <Line
        points={[
          [0, 0, 0],
          [span * 0.35, 0, 0],
        ]}
        color="#ed8897"
      />
      <Line
        points={[
          [0, 0, 0],
          [0, 0, -span * 0.35],
        ]}
        color="#79b7fa"
      />
      <Html position={[span * 0.35, 0, 0]}>
        <span className="axis">E</span>
      </Html>
      <Html position={[0, 0, -span * 0.35]}>
        <span className="axis">N</span>
      </Html>
      <mesh position={[0, 0.3, 0]}>
        <cylinderGeometry args={[0.6, 0.8, 0.6, 16]} />
        <meshStandardMaterial color="#506579" metalness={0.6} />
      </mesh>
      <mesh position={[0, 1, 0]}>
        <cylinderGeometry args={[0.08, 0.1, 1.4, 10]} />
        <meshStandardMaterial color="#b8c3cc" />
      </mesh>
      <group position={[0, 1.6, 0]} rotation={[0, -pan, 0]}>
        <group rotation={[tilt, 0, 0]}>
          <mesh position={[-0.3, 0, -0.3]}>
            <boxGeometry args={[0.4, 0.7, 0.1]} />
            <meshStandardMaterial color="#a0b9cc" />
          </mesh>
          <mesh position={[0.35, 0, -0.3]} rotation={[Math.PI / 2, 0, 0]}>
            <cylinderGeometry args={[0.43, 0.22, 0.12, 16]} />
            <meshStandardMaterial color="#c2ece3" />
          </mesh>
          <mesh position={[0, 0, -0.6]}>
            <boxGeometry args={[1, 0.04, 0.04]} />
            <meshStandardMaterial color="#52c6ec" />
          </mesh>
        </group>
      </group>
      <Html position={[0, -1, 0]} center>
        <span className="scene-label muted">GCS / COMMON MOUNT</span>
      </Html>
      {showLOS && (
        <>
          <Line
            points={[[0, 0, 0], at]}
            color={s.keyhole ? "#ffb968" : "#58baff"}
            lineWidth={1.5}
            dashed
            dashSize={0.4}
            gapSize={0.25}
          />
          <Line points={[[0, 0, 0], pointing]} color="#bc9aff" lineWidth={2} />
        </>
      )}
      <Aircraft at={at} heading={heading} />
      <OrbitControls
        makeDefault
        target={[0, span * 0.22, 0]}
        maxPolarAngle={Math.PI * 0.49}
        minDistance={2}
        maxDistance={span * 5}
      />
    </Canvas>
  );
}
export default function Scene(props: {
  series: Series;
  s: Sample;
  view: string;
  showLOS: boolean;
}) {
  return (
    <Boundary>
      <Suspense fallback={<div className="empty">Preparing 3D renderer…</div>}>
        <World {...props} />
      </Suspense>
    </Boundary>
  );
}
