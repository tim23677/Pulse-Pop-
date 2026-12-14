// Edge Function entry point: POST /functions/v1/verify-purchase with the player's access token.
// No store verifier is wired yet: the function answers "not_configured" and grants nothing until the publisher
// adds one that uses the Google Play Developer API / App Store Server API with their own credentials.

import { type Env } from "../_shared/handler.ts";
import { handleVerifyPurchase } from "../_shared/purchase.ts";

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

Deno.serve((req: Request) => handleVerifyPurchase(req, { env, fetch, verifier: null }));
