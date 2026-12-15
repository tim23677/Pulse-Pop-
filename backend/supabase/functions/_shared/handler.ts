import { upstream } from "./http.ts";
// HTTP logic of submit-score, separated from Deno so that it can be tested with a fake fetch.

import { MAX_LOG_ENTRIES, parseSubmission, runHash, verifyRun } from "./verify.ts";

export const MAX_BODY_BYTES = 32 * 1024;

export interface Env {
  readonly url: string;
  /** Server-side secret key; bypasses row level security. Never sent to a client, never logged. */
  readonly secretKey: string;
}

export interface Deps {
  readonly env: Env;
  readonly fetch: typeof fetch;
}

const STATUS: Readonly<Record<string, number>> = {
  recorded: 200,
  not_improved: 200,
  duplicate_run: 409,
  already_submitted: 409,
  wrong_day: 422,
  unknown_seed: 422,
};

export function reply(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json", "Cache-Control": "no-store" },
  });
}

/** Reads at most `limit` bytes; null if the body is larger. */
export async function readBody(req: Request, limit: number): Promise<string | null> {
  if (req.body === null) return "";
  const reader = req.body.getReader();
  const buffer = new Uint8Array(limit);
  let size = 0;
  try {
    for (;;) {
      const { done, value } = await reader.read();
      if (done) break;
      if (size + value.byteLength > limit) {
        void reader.cancel().catch(() => {});
        return null;
      }
      buffer.set(value, size);
      size += value.byteLength;
    }
  } finally {
    reader.releaseLock();
  }
  return new TextDecoder().decode(buffer.subarray(0, size));
}

/** Asks Supabase Auth who owns the token. Returns null unless it is a valid signed-in user. */
export async function userId(deps: Deps, req: Request): Promise<string | null> {
  const match = /^Bearer ([A-Za-z0-9._~+/=-]{1,4096})$/.exec(req.headers.get("Authorization") ?? "");
  if (match === null) return null;
  const res = await upstream(deps.fetch, `${deps.env.url}/auth/v1/user`, {
    headers: { apikey: deps.env.secretKey, Authorization: `Bearer ${match[1]}` },
  });
  if (res.status === 401 || res.status === 403) return null;
  if (!res.ok) throw new Error(`auth service answered ${res.status}`);
  const user = (await res.json()) as { id?: unknown };
  return typeof user.id === "string" ? user.id : null;
}

export async function rpc(deps: Deps, name: string, args: Record<string, unknown>): Promise<Record<string, unknown>> {
  const res = await upstream(deps.fetch, `${deps.env.url}/rest/v1/rpc/${name}`, {
    method: "POST",
    headers: { apikey: deps.env.secretKey, "Content-Type": "application/json" },
    body: JSON.stringify(args),
  });
  if (!res.ok) throw new Error(`database function ${name} answered ${res.status}`);
  const payload: unknown = await res.json();
  if (!payload || typeof payload !== "object" || Array.isArray(payload)) throw new Error("Invalid RPC response");
  return payload as Record<string, unknown>;
}

async function submit(req: Request, deps: Deps): Promise<Response> {
  const uid = await userId(deps, req);
  if (uid === null) return reply(401, { error: "not_authenticated" });

  // Counted before the body is looked at, so rejected and oversized attempts are limited too.
  const attempt = await rpc(deps, "register_score_attempt", { p_user: uid });
  if (typeof attempt.allowed !== "boolean") throw new Error("Invalid rate limit response");
  if (!attempt.allowed) return reply(429, { error: "rate_limited" });
  const now = attempt.server_epoch;
  if (typeof now !== "number" || !Number.isSafeInteger(now) || now < 0) throw new Error("database did not return the server time");

  const text = await readBody(req, MAX_BODY_BYTES);
  if (text === null) return reply(413, { error: "log_too_large", max_entries: MAX_LOG_ENTRIES });
  let body: unknown;
  try {
    body = JSON.parse(text);
  } catch {
    return reply(400, { error: "bad_request" });
  }
  const parsed = parseSubmission(body);
  if (!parsed.ok) return reply(400, { error: parsed.error, at: parsed.at });
  const result = verifyRun(parsed.submission, now);
  if (!result.ok) return reply(422, { error: result.error, at: result.at });
  const run = result.run;

  const saved = await rpc(deps, "record_ranked_score", {
    p_user: uid,
    p_run_nonce: parsed.submission.runNonce,
    p_run_hash: await runHash(run),
    p_mode: run.mode,
    p_day: run.day,
    p_score: run.score,
    p_pulses: run.pulses,
    p_tap_log: parsed.submission.tapLog,
    p_rules_version: parsed.submission.rulesVersion,
    p_seed: parsed.submission.seed,
  });
  const status = saved.status;
  if (typeof status !== "string" || !Object.hasOwn(STATUS, status)) throw new Error("unknown database status");
  const code = STATUS[status];
  if (code !== 200) return reply(code, { error: status });
  return reply(200, {
    status,
    score: run.score,
    verified: run.verified,
    ...(run.verified ? {} : { reason: "clock_unverifiable" }),
  });
}

export async function handleSubmitScore(req: Request, deps: Deps): Promise<Response> {
  if (req.method !== "POST") return reply(405, { error: "method_not_allowed" });
  try {
    return await submit(req, deps);
  } catch {
    // Network and parsing exceptions may include receipts, URLs or response fragments.
    console.error("handler request failed");
    return reply(500, { error: "server_error" });
  }
}
