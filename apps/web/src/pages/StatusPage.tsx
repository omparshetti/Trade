import { useQuery } from "@tanstack/react-query";
import { fetchHealth, HealthRequestError, type HealthReport } from "../api/health";

function modeLabel(mode: string): string {
  if (mode === "demo") return "Demo";
  if (mode === "historical") return "Historical";
  if (mode === "live") return "Live";
  return mode;
}

function StatusValue({ value }: { value: string }) {
  const up = value === "up";
  return <span className={up ? "pill up" : "pill down"}>{up ? "Up" : value}</span>;
}

export function StatusPage() {
  const health = useQuery({
    queryKey: ["api-health"],
    queryFn: fetchHealth,
    refetchInterval: 15000,
    retry: 1,
  });

  const report: HealthReport | null = health.data
    ?? (health.error instanceof HealthRequestError ? health.error.report : null);
  const mode = report?.mode ?? null;

  return (
    <main className="page">
      <header className="header">
        <p className="eyebrow">Local equity research</p>
        <h1>Equity Desk</h1>
        {mode === "demo" ? <span className="badge">Demo</span> : null}
      </header>

      <section className="card" aria-live="polite">
        <h2>Service status</h2>
        {health.isPending ? <p>Checking the API…</p> : null}
        {health.isError && report === null ? (
          <p className="error">The API health check did not respond.</p>
        ) : null}
        {report ? (
          <dl className="facts">
            <div>
              <dt>API</dt>
              <dd><StatusValue value={report.status} /></dd>
            </div>
            <div>
              <dt>Database</dt>
              <dd><StatusValue value={report.database} /></dd>
            </div>
            <div>
              <dt>Mode</dt>
              <dd>{modeLabel(report.mode)}</dd>
            </div>
          </dl>
        ) : null}
      </section>
    </main>
  );
}
