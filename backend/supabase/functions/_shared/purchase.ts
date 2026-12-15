// HTTP logic of verify-purchase. The store check is injected: without store credentials nothing is ever granted.

import { type Deps, readBody, reply, rpc, userId } from "./handler.ts";

export const PRODUCT_IDS: readonly string[] = ["remove_ads", "season_pass"];
export const STORES: readonly string[] = ["google", "apple"];
const MAX_RECEIPT_BYTES = 16 * 1024;

export interface PurchaseClaim {
  readonly store: "google" | "apple";
  readonly productId: string;
  readonly transactionId: string;
  readonly receipt: string;
}

export interface StoreAnswer {
  readonly valid: boolean;
  /** Values as the store reports them; they must match the claim. */
  readonly productId?: string;
  readonly transactionId?: string;
}

/** Asks Google Play or the App Store Server API. Needs the publisher's store credentials. */
export type StoreVerifier = (claim: PurchaseClaim) => Promise<StoreAnswer>;

export interface PurchaseDeps extends Deps {
  readonly verifier: StoreVerifier | null;
}

export function parseClaim(body: unknown): PurchaseClaim | null {
  if (typeof body !== "object" || body === null) return null;
  const b = body as Record<string, unknown>;
  const { store, product_id: productId, transaction_id: transactionId, receipt } = b;
  if (typeof store !== "string" || !STORES.includes(store)) return null;
  if (typeof productId !== "string" || !PRODUCT_IDS.includes(productId)) return null;
  if (typeof transactionId !== "string" || transactionId.length < 1 || transactionId.length > 200) return null;
  if (typeof receipt !== "string" || receipt.length < 1) return null;
  return { store: store as "google" | "apple", productId, transactionId, receipt };
}

async function verify(req: Request, deps: PurchaseDeps): Promise<Response> {
  const uid = await userId(deps, req);
  if (uid === null) return reply(401, { error: "not_authenticated" });
  if (deps.verifier === null) return reply(503, { valid: false, error: "not_configured" });

  const text = await readBody(req, MAX_RECEIPT_BYTES);
  if (text === null) return reply(413, { valid: false, error: "bad_request" });
  let claim: PurchaseClaim | null = null;
  try {
    claim = parseClaim(JSON.parse(text));
  } catch {
    claim = null;
  }
  if (claim === null) return reply(400, { valid: false, error: "bad_request" });

  const answer = await deps.verifier(claim);
  if (!answer.valid || answer.productId !== claim.productId || answer.transactionId !== claim.transactionId) {
    return reply(422, { valid: false, error: "verification_failed" });
  }
  const saved = await rpc(deps, "record_purchase", {
    p_user: uid,
    p_store: claim.store,
    p_transaction: claim.transactionId,
    p_product: claim.productId,
  });
  if (saved.status === "used_by_other") return reply(409, { valid: false, error: "used_by_other" });
  if (saved.status !== "recorded" && saved.status !== "already_owned" && saved.status !== "transferred") throw new Error("unknown database status");
  return reply(200, { valid: true, product_id: claim.productId, transaction_id: claim.transactionId });
}

export async function handleVerifyPurchase(req: Request, deps: PurchaseDeps): Promise<Response> {
  if (req.method !== "POST") return reply(405, { error: "method_not_allowed" });
  try {
    return await verify(req, deps);
  } catch {
    // Network and parsing exceptions may include receipts, URLs or response fragments.
    console.error("purchase request failed");
    return reply(500, { valid: false, error: "server_error" });
  }
}
