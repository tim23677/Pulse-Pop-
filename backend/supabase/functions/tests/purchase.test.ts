import assert from "node:assert/strict";
import { test } from "node:test";

import { handleVerifyPurchase, type StoreVerifier } from "../_shared/purchase.ts";

const ENV = { url: "http://project.invalid", secretKey: "test-only-not-a-key" };
const CLAIM = { store: "google", product_id: "season_pass", transaction_id: "tx-1", receipt: "r" };
const OK: StoreVerifier = async (c) => ({ valid: true, productId: c.productId, transactionId: c.transactionId });

function run(verifier: StoreVerifier | null, payload: unknown = CLAIM, status = "recorded", token = "good.user.token") {
  const recorded: unknown[] = [];
  const fakeFetch = (async (input: string, init: RequestInit = {}) => {
    const headers = init.headers as Record<string, string>;
    if (input.endsWith("/auth/v1/user")) {
      return headers.Authorization === "Bearer good.user.token"
        ? Response.json({ id: "aaaaaaaa-0000-0000-0000-000000000001" })
        : Response.json({}, { status: 401 });
    }
    recorded.push(JSON.parse(init.body as string));
    return Response.json({ status });
  }) as typeof fetch;
  const request = new Request("http://fn.invalid/verify-purchase", {
    method: "POST",
    headers: { Authorization: `Bearer ${token}` },
    body: JSON.stringify(payload),
  });
  return handleVerifyPurchase(request, { env: ENV, fetch: fakeFetch, verifier }).then(async (res) => ({
    status: res.status,
    body: (await res.json()) as Record<string, unknown>,
    recorded,
  }));
}

test("without store credentials nothing is granted", async () => {
  const res = await run(null);
  assert.equal(res.status, 503);
  assert.equal(res.body.valid, false);
  assert.equal(res.recorded.length, 0);
});

test("a confirmed receipt is recorded for the token's user", async () => {
  const res = await run(OK);
  assert.equal(res.status, 200);
  assert.equal(res.body.valid, true);
  assert.equal(res.recorded.length, 1);
});

test("rejected, mismatching, foreign and malformed claims grant nothing", async () => {
  const rejected = await run(async () => ({ valid: false }));
  assert.equal(rejected.status, 422);
  const swapped = await run(async () => ({ valid: true, productId: "remove_ads", transactionId: "tx-1" }));
  assert.equal(swapped.status, 422);
  assert.equal(swapped.recorded.length, 0);
  assert.equal((await run(OK, CLAIM, "used_by_other")).status, 409);
  assert.equal((await run(OK, CLAIM, "transferred")).status, 200);
  assert.equal((await run(OK, { ...CLAIM, product_id: "coins" })).status, 400);
  assert.equal((await run(OK, CLAIM, "recorded", "forged.user.token")).status, 401);
});
