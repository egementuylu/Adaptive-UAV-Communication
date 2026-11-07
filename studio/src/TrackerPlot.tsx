import {
  ResponsiveContainer,
  LineChart,
  Line,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  ReferenceLine,
} from "recharts";
import type { Series, Sample } from "./types";
export default function TrackerPlot({
  series,
  s,
}: {
  series: Series;
  s: Sample;
}) {
  return (
    <details className="tracker-plot">
      <summary>Angle time series · mount vs LOS [deg]</summary>
      <ResponsiveContainer width="100%" height={165}>
        <LineChart
          data={series.samples}
          margin={{ top: 15, left: -20, right: 15 }}
        >
          <CartesianGrid stroke="#203044" />
          <XAxis
            dataKey="time_s"
            type="number"
            domain={["dataMin", "dataMax"]}
            tick={{ fill: "#7890aa", fontSize: 9 }}
          />
          <YAxis tick={{ fill: "#7890aa", fontSize: 9 }} />
          <Tooltip
            contentStyle={{
              background: "#101e30",
              border: "1px solid #334155",
              fontSize: 10,
            }}
          />
          {[
            { key: "pan_deg", color: "#b89bf0" },
            { key: "losAz_deg", color: "#7699cf" },
            { key: "tilt_deg", color: "#6bdebd" },
            { key: "losEl_deg", color: "#d6b477" },
          ].map((v) => (
            <Line
              key={v.key}
              name={v.key}
              dataKey={v.key}
              stroke={v.color}
              dot={false}
              connectNulls={false}
              isAnimationActive={false}
            />
          ))}
          <ReferenceLine x={s.time_s} stroke="#e0eaff" strokeDasharray="3 3" />
        </LineChart>
      </ResponsiveContainer>
      <p>
        Azimuth is undefined at zenith. Discrete samples; no interpolation
        through singularities.
      </p>
    </details>
  );
}
