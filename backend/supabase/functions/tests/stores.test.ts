import assert from "node:assert/strict";
import { generateKeyPairSync, verify } from "node:crypto";
import { test } from "node:test";

import type { PurchaseClaim } from "../_shared/purchase.ts";
import { createStoreVerifier, type StoreConfig } from "../_shared/stores.ts";

// Throw-away keys made for this run; no real credential is involved.
const rsa = generateKeyPairSync("rsa", { modulusLength: 2048 });
const ec = generateKeyPairSync("ec", { namedCurve: "P-256" });
const pem = (key: typeof rsa.privateKey): string => key.export({ type: "pkcs8", format: "pem" }) as string;

const CONFIG: StoreConfig = {
  google: {
    packageName: "com.example.game",
    serviceAccount: JSON.stringify({ client_email: "svc@example.invalid", private_key: pem(rsa.privateKey) }),
  },
  apple: { bundleId: "com.example.game", issuerId: "issuer", keyId: "KEY1", privateKey: pem(ec.privateKey) },
};
const NOW = 1_800_000_000;
const GOOGLE: PurchaseClaim = { store: "google", productId: "remove_ads", transactionId: "GPA.1", receipt: "tok/en" };
const APPLE: PurchaseClaim = { store: "apple", productId: "remove_ads", transactionId: "2000", receipt: "unused" };

const part = (jwt: string, i: number): Record<string, unknown> =>
  JSON.parse(Buffer.from(jwt.split(".")[i], "base64url").toString());
const jws = (payload: unknown): string => `e30.${Buffer.from(JSON.stringify(payload)).toString("base64url")}.sig`;

function signedBy(jwt: string, key: typeof rsa.publicKey): boolean {
  const [h, p, s] = jwt.split(".");
  return verify("sha256", Buffer.from(`${h}.${p}`), { key, dsaEncoding: "ieee-p1363" }, Buffer.from(s, "base64url"));
}

interface Store {
  google?: Record<string, unknown>;
  apple?: Record<string, unknown>;
  sandboxOnly?: boolean;
}

function fake(answers: Store) {
  const urls: string[] = [];
  const fetcher = (async (input: string, init: RequestInit = {}) => {
    urls.push(input);
    const auth = (init.headers as Record<string, string>).Authorization ?? "";
    if (input === "https://oauth2.googleapis.com/token") {
      const assertion = new URLSearchParams(init.body as string).get("assertion") as string;
      assert.ok(signedBy(assertion, rsa.publicKey), "service account signature");
      assert.equal(part(assertion, 1).scope, "https://www.googleapis.com/auth/androidpublisher");
      return Response.json({ access_token: "g-token" });
    }
    if (input.startsWith("https://androidpublisher.googleapis.com/")) {
      assert.equal(auth, "Bearer g-token");
      return answers.google === undefined ? new Response("{}", { status: 404 }) : Response.json(answers.google);
    }
    const jwt = auth.replace("Bearer ", "");
    assert.ok(signedBy(jwt, ec.publicKey), "App Store key signature");
    assert.equal(part(jwt, 0).kid, "KEY1");
    assert.equal(part(jwt, 1).aud, "appstoreconnect-v1");
    if (answers.apple === undefined || (answers.sandboxOnly && !input.includes("sandbox"))) {
      return new Response("{}", { status: 404 });
    }
    return Response.json({ signedTransactionInfo: jws(answers.apple) });
  }) as typeof fetch;
  return { urls, check: createStoreVerifier(CONFIG, fetcher, () => NOW) as NonNullable<ReturnType<typeof createStoreVerifier>> };
}

test("no credentials, no verifier", () => {
  assert.equal(createStoreVerifier({}, fetch), null);
});

test("Google Play: a paid order with the claimed id is confirmed", async () => {
  const s = fake({ google: { purchaseState: 0, orderId: "GPA.1" } });
  assert.deepEqual(await s.check(GOOGLE), { valid: true, productId: "remove_ads", transactionId: "GPA.1" });
  assert.ok(
    s.urls[1].endsWith("/applications/com.example.game/purchases/products/remove_ads/tokens/tok%2Fen"),
    s.urls[1],
  );
});

test("Google Play: cancelled, pending and unknown purchases are refused", async () => {
  for (const google of [{ purchaseState: 1, orderId: "GPA.1" }, { purchaseState: 2, orderId: "GPA.1" }, undefined]) {
    assert.equal((await fake({ google }).check(GOOGLE)).valid, false);
  }
});

const TX = { bundleId: "com.example.game", productId: "remove_ads", transactionId: "2000" };

test("App Store: a transaction of this app is confirmed, also from the sandbox", async () => {
  for (const sandboxOnly of [false, true]) {
    const answer = await fake({ apple: TX, sandboxOnly }).check(APPLE);
    assert.deepEqual(answer, { valid: true, productId: "remove_ads", transactionId: "2000" });
  }
});

test("App Store: refunded, foreign and unknown transactions are refused", async () => {
  for (const apple of [{ ...TX, revocationDate: 1 }, { ...TX, bundleId: "other.app" }, undefined]) {
    assert.equal((await fake({ apple }).check(APPLE)).valid, false);
  }
});

test("a store that is not configured grants nothing", async () => {
  const check = createStoreVerifier({ apple: CONFIG.apple }, fetch);
  assert.equal((await check!(GOOGLE)).valid, false);
});

test("missing Google OAuth token stops before the purchase lookup", async () => {
  let calls = 0;
  const verifier = createStoreVerifier(CONFIG, async (_url, init) => {
    calls++;
    assert.ok(init?.signal);
    assert.equal(init.redirect, "error");
    return Response.json({});
  });
  assert.ok(verifier);
  await assert.rejects(verifier(GOOGLE), /Missing Google access token/);
  assert.equal(calls, 1);
});
