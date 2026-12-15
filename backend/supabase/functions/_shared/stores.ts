import { upstream } from "./http.ts";
// Store checks for verify-purchase: Google Play Developer API and App Store Server API.
// Credentials are passed in from function secrets; nothing is stored in the repository.

import type { PurchaseClaim, StoreAnswer, StoreVerifier } from "./purchase.ts";

export interface StoreConfig {
  /** serviceAccount is the service account JSON downloaded from Google Cloud. */
  readonly google?: { readonly packageName: string; readonly serviceAccount: string };
  /** An App Store Connect in-app purchase key; privateKey is the content of the .p8 file. */
  readonly apple?: {
    readonly bundleId: string;
    readonly issuerId: string;
    readonly keyId: string;
    readonly privateKey: string;
  };
}

const GOOGLE_TOKEN_URL = "https://oauth2.googleapis.com/token";
const GOOGLE_SCOPE = "https://www.googleapis.com/auth/androidpublisher";
const APPLE_HOSTS = ["https://api.storekit.itunes.apple.com", "https://api.storekit-sandbox.itunes.apple.com"];
const NO: StoreAnswer = { valid: false };

const base64url = (bytes: Uint8Array): string =>
  btoa(String.fromCharCode(...bytes)).replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
const encode = (value: unknown): string => base64url(new TextEncoder().encode(JSON.stringify(value)));

function fromBase64(text: string): Uint8Array<ArrayBuffer> {
  return Uint8Array.from(atob(text), (c) => c.charCodeAt(0));
}

async function signJwt(
  alg: "RS256" | "ES256",
  pem: string,
  header: Record<string, unknown>,
  claims: Record<string, unknown>,
): Promise<string> {
  const der = fromBase64(pem.replace(/-----[^-]+-----|\s/g, ""));
  const params = alg === "RS256" ? { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" } : { name: "ECDSA", namedCurve: "P-256" };
  const key = await crypto.subtle.importKey("pkcs8", der, params, false, ["sign"]);
  const input = `${encode({ alg, typ: "JWT", ...header })}.${encode(claims)}`;
  const signAlg = alg === "RS256" ? "RSASSA-PKCS1-v1_5" : { name: "ECDSA", hash: "SHA-256" };
  const signature = await crypto.subtle.sign(signAlg, key, new TextEncoder().encode(input));
  return `${input}.${base64url(new Uint8Array(signature))}`;
}

async function googleCheck(
  config: NonNullable<StoreConfig["google"]>,
  claim: PurchaseClaim,
  fetcher: typeof fetch,
  now: number,
): Promise<StoreAnswer> {
  const account = JSON.parse(config.serviceAccount) as { client_email: string; private_key: string };
  const assertion = await signJwt("RS256", account.private_key, {}, {
    iss: account.client_email,
    scope: GOOGLE_SCOPE,
    aud: GOOGLE_TOKEN_URL,
    iat: now,
    exp: now + 600,
  });
  const tokenRes = await upstream(fetcher, GOOGLE_TOKEN_URL, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion }).toString(),
  });
  if (!tokenRes.ok) throw new Error(`Google token service answered ${tokenRes.status}`);
  const { access_token: token } = (await tokenRes.json()) as { access_token?: string };
  if (typeof token !== "string" || !token.trim()) throw new Error("Missing Google access token");
  const path = [config.packageName, "purchases/products", claim.productId, "tokens", claim.receipt]
    .map((p) => (p === "purchases/products" ? p : encodeURIComponent(p)))
    .join("/");
  const res = await upstream(fetcher, `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${path}`, {
    headers: { Authorization: `Bearer ${token}` },
  });
  if (res.status === 400 || res.status === 404 || res.status === 410) return NO;
  if (!res.ok) throw new Error(`Google Play answered ${res.status}`);
  const purchase = (await res.json()) as { purchaseState?: number; orderId?: string };
  // 0 = purchased, 1 = cancelled, 2 = pending
  if (purchase.purchaseState !== 0 || typeof purchase.orderId !== "string") return NO;
  return { valid: true, productId: claim.productId, transactionId: purchase.orderId };
}

async function appleCheck(
  config: NonNullable<StoreConfig["apple"]>,
  claim: PurchaseClaim,
  fetcher: typeof fetch,
  now: number,
): Promise<StoreAnswer> {
  const jwt = await signJwt("ES256", config.privateKey, { kid: config.keyId }, {
    iss: config.issuerId,
    iat: now,
    exp: now + 600,
    aud: "appstoreconnect-v1",
    bid: config.bundleId,
  });
  // Production first; a transaction from TestFlight or review exists only in the sandbox.
  for (const host of APPLE_HOSTS) {
    const res = await upstream(fetcher, `${host}/inApps/v1/transactions/${encodeURIComponent(claim.transactionId)}`, {
      headers: { Authorization: `Bearer ${jwt}` },
    });
    if (res.status === 404) continue;
    if (res.status === 400) return NO;
    if (!res.ok) throw new Error(`App Store answered ${res.status}`);
    const { signedTransactionInfo } = (await res.json()) as { signedTransactionInfo?: string };
    if (typeof signedTransactionInfo !== "string") return NO;
    // The signature is not checked again: the answer comes straight from Apple over TLS.
    const body = signedTransactionInfo.split(".")[1] ?? "";
    const tx = JSON.parse(new TextDecoder().decode(fromBase64(body.replaceAll("-", "+").replaceAll("_", "/")))) as {
      bundleId?: string;
      productId?: string;
      transactionId?: string;
      revocationDate?: number;
    };
    if (tx.bundleId !== config.bundleId || tx.revocationDate !== undefined) return NO;
    return { valid: true, productId: tx.productId, transactionId: tx.transactionId };
  }
  return NO;
}

/** null if neither store is configured: verify-purchase then answers not_configured. */
export function createStoreVerifier(
  config: StoreConfig,
  fetcher: typeof fetch,
  now: () => number = () => Math.floor(Date.now() / 1000),
): StoreVerifier | null {
  const { google, apple } = config;
  if (google === undefined && apple === undefined) return null;
  return async (claim) => {
    if (claim.store === "google") return google === undefined ? NO : await googleCheck(google, claim, fetcher, now());
    return apple === undefined ? NO : await appleCheck(apple, claim, fetcher, now());
  };
}
