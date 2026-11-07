import type { ReactNode } from "react";
import { parse } from "csv-parse/browser/esm/sync";
export type VisualizationPlugin = {
  id: string;
  accepts: (name: string, text: string) => boolean;
  render: (text: string) => ReactNode;
};
export const visualizationPlugins: VisualizationPlugin[] = [
  {
    id: "table",
    accepts: (name) => name.endsWith(".csv"),
    render: (text) => {
      const rows: Record<string, string>[] = parse(text, {
        columns: true,
        skip_empty_lines: true,
        bom: true,
        relax_column_count: true,
      });
      if (!rows.length) return <pre>Empty table</pre>;
      return (
        <div className="table-scroll">
          <table>
            <thead>
              <tr>
                {Object.keys(rows[0]).map((k) => (
                  <th key={k}>{k}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {rows.slice(0, 2500).map((r, i) => (
                <tr key={i}>
                  {Object.values(r).map((v, j) => (
                    <td key={j}>{v}</td>
                  ))}
                </tr>
              ))}
            </tbody>
          </table>
          {rows.length > 2500 && (
            <p>First 2500 rows shown; download for all {rows.length} rows.</p>
          )}
        </div>
      );
    },
  },
  {
    id: "scalar",
    accepts: (name, text) => name.endsWith(".json") && text.startsWith("{"),
    render: (text) => <pre>{JSON.stringify(JSON.parse(text), null, 2)}</pre>,
  },
  { id: "source", accepts: () => true, render: (text) => <pre>{text}</pre> },
];
/** Register new artifact renderers before the source fallback. React escapes all text. */
export function ArtifactView({ name, text }: { name: string; text: string }) {
  const plugin = visualizationPlugins.find((p) => p.accepts(name, text))!;
  try {
    return <>{plugin.render(text)}</>;
  } catch {
    return <pre>{text}</pre>;
  }
}
