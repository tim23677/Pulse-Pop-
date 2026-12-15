// HTTP logic of crash-report. Anonymous: no account, no token. Only the fields below are kept.

import { type Deps, readBody, reply, rpc } from "./handler.ts";

export const MAX_CRASH_BYTES = 16 * 1024;
const MAX_REPORTS = 20;

interface Report {
  readonly file: string;
  readonly line: number;
  readonly function: string;
  readonly message: string;
  readonly count: number;
}

const text = (v: unknown, max: number): v is string => typeof v === "string" && v.length <= max;
const whole = (v: unknown, min: number, max: number): v is number =>
  typeof v === "number" && Number.isInteger(v) && v >= min && v <= max;

function parseReport(v: unknown): Report | null {
  if (typeof v !== "object" || v === null) return null;
  const r = v as Record<string, unknown>;
  const { file, line, message, count } = r;
  const fn = r["function"];
  if (!text(file, 200) || !text(fn, 80) || !text(message, 200)) return null;
  if (!whole(line, 0, 1_000_000) || !whole(count, 1, 1_000_000)) return null;
  return { file, line, function: fn, message, count };
}

export async function handleCrashReport(req: Request, deps: Deps): Promise<Response> {
  if (req.method !== "POST") return reply(405, { error: "method_not_allowed" });
  try {
    const raw = await readBody(req, MAX_CRASH_BYTES);
    if (raw === null) return reply(413, { error: "too_large" });
    let body: Record<string, unknown>;
    try {
      body = (JSON.parse(raw) ?? {}) as Record<string, unknown>;
    } catch {
      return reply(400, { error: "invalid_json" });
    }
    const { version, platform, reports } = body;
    if (!text(version, 40) || !text(platform, 40) || !Array.isArray(reports)) return reply(400, { error: "invalid" });
    if (reports.length < 1 || reports.length > MAX_REPORTS) return reply(400, { error: "invalid" });
    const clean = reports.map(parseReport);
    if (clean.includes(null)) return reply(400, { error: "invalid" });
    const answer = await rpc(deps, "record_crash_reports", {
      p_version: version,
      p_platform: platform,
      p_reports: clean,
    });
    if (answer.status !== "recorded" && answer.status !== "full") throw new Error("Invalid crash response");
    return answer["status"] === "recorded" ? reply(200, { status: "recorded" }) : reply(429, { error: "full" });
  } catch {
    return reply(500, { error: "server_error" });
  }
}
