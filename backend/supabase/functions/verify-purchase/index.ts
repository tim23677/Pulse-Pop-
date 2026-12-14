// Edge Function entry point: POST /functions/v1/verify-purchase with the player's access token.
// The store checks are switched on by setting the publisher's credentials as function secrets (see
// docs/BACKEND_SETUP.md). Without them the function answers "not_configured" and grants nothing.

import { type Env } from "../_shared/handler.ts";
import { handleVerifyPurchase } from "../_shared/purchase.ts";
import { createStoreVerifier, type StoreConfig } from "../_shared/stores.ts";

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

function readStores(): StoreConfig {
  const get = (name: string): string => Deno.env.get(name) ?? "";
  const serviceAccount = get("GOOGLE_PLAY_SERVICE_ACCOUNT");
  const packageName = get("GOOGLE_PLAY_PACKAGE");
  const apple = {
    bundleId: get("APPLE_BUNDLE_ID"),
    issuerId: get("APPLE_ISSUER_ID"),
    keyId: get("APPLE_KEY_ID"),
    privateKey: get("APPLE_PRIVATE_KEY"),
  };
  return {
    ...(serviceAccount && packageName ? { google: { serviceAccount, packageName } } : {}),
    ...(Object.values(apple).every((v) => v !== "") ? { apple } : {}),
  };
}

const verifier = createStoreVerifier(readStores(), fetch);

Deno.serve((req: Request) => handleVerifyPurchase(req, { env, fetch, verifier }));
