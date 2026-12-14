// Edge Function entry point: POST /functions/v1/crash-report, without an account (deploy with --no-verify-jwt).
// SUPABASE_URL and SUPABASE_SECRET_KEYS are provided by the platform to every function; no key is in this
// repository and nothing has to be configured by hand for the defaults.

import { handleCrashReport } from "../_shared/crash.ts";
import { type Env } from "../_shared/handler.ts";

declare const Deno: {
  readonly env: { get(name: string): string | undefined };
  serve(handler: (req: Request) => Promise<Response>): unknown;
};

function readEnv(): Env {
  const url = Deno.env.get("SUPABASE_URL");
  // A JSON object of named secret keys, see https://supabase.com/docs/guides/functions/secrets
  const secretKey = (JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}") as Record<string, string>)["default"];
  if (!url || !secretKey) throw new Error("SUPABASE_URL or SUPABASE_SECRET_KEYS is missing");
  return { url, secretKey };
}

const env = readEnv();

Deno.serve((req: Request) => handleCrashReport(req, { env, fetch }));
