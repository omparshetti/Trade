export type HealthReport = {
  status: string;
  database: string;
  mode: string;
};

export class HealthRequestError extends Error {
  readonly report: HealthReport | null;

  constructor(message: string, report: HealthReport | null) {
    super(message);
    this.name = "HealthRequestError";
    this.report = report;
  }
}

export async function fetchHealth(): Promise<HealthReport> {
  const response = await fetch("/api/v1/health");
  let report: HealthReport | null = null;
  try {
    report = (await response.json()) as HealthReport;
  } catch {
    report = null;
  }
  if (!response.ok || report === null) {
    throw new HealthRequestError("API health check failed", report);
  }
  return report;
}
