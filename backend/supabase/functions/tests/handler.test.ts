import assert from "node:assert/strict";
import { test } from "node:test";

import { handleSubmitScore, MAX_BODY_BYTES } from "../_shared/handler.ts";
import { body, finished } from "./fixtures.ts";

const ENV = { url: "http://project.invalid", secretKey: "test-only-not-a-key" };
const USER = "aaaaaaaa-0000-0000-0000-000000000001";

interface Call {
  url: string;
  headers: Record<string, string>;
  args: Record<string, unknown>;
}

function server(opts: { allowed?: boolean; status?: string; fail?: boolean; today?: number } = {}) {
  const calls: Call[] = [];
  const fakeFetch = (async (input: string, init: RequestInit = {}) => {
    const headers = init.headers as Record<string, string>;
    const args = init.body === undefined ? {} : JSON.parse(init.body as string);
    calls.push({ url: input, headers, args });
    if (input.endsWith("/auth/v1/user")) {
      return headers.Authorization === "Bearer good.user.token"
        ? Response.json({ id: USER })
        : Response.json({ message: "bad jwt" }, { status: 401 });
    }
    if (opts.fail) return new Response("secret database detail", { status: 500 });
    if (input.endsWith("register_score_attempt")) {
      return Response.json({ allowed: opts.allowed ?? true, server_epoch: (opts.today ?? 20801) * 86400 + 60 });
    }
    return Response.json({ status: opts.status ?? "recorded" });
  }) as typeof fetch;
  const send = async (payload: unknown, token: string | null = "good.user.token", method = "POST") => {
    const res = await handleSubmitScore(
      new Request("http://fn.invalid/submit-score", {
        method,
        headers: token === null ? {} : { Authorization: `Bearer ${token}` },
        body: method === "POST" ? (typeof payload === "string" ? payload : JSON.stringify(payload)) : undefined,
      }),
      { env: ENV, fetch: fakeFetch },
    );
    const text = await res.text();
    assert.ok(!text.includes(ENV.secretKey) && !text.includes("secret database detail"), "nothing internal leaks");
    return { status: res.status, body: JSON.parse(text) };
  };
  return { send, calls, recorded: () => calls.filter((c) => c.url.endsWith("record_ranked_score")) };
}

test("only POST, only with a valid user token", async () => {
  const s = server();
  assert.equal((await s.send(null, "good.user.token", "GET")).status, 405);
  assert.equal((await s.send(body(finished("classic")), null)).status, 401);
  assert.equal((await s.send(body(finished("classic")), "forged.user.token")).status, 401);
  assert.equal(s.calls.filter((c) => c.url.includes("/rpc/")).length, 0);
});

test("a verified run is recorded with server-computed values for the token's user", async () => {
  const g = finished("classic");
  const s = server();
  const res = await s.send(body(g));
  assert.deepEqual(res, { status: 200, body: { status: "recorded", score: g.final.score, verified: true } });
  const [call] = s.recorded();
  assert.equal(call.headers.apikey, ENV.secretKey);
  assert.equal(call.args.p_user, USER);
  assert.equal(call.args.p_mode, "classic");
  assert.equal(call.args.p_day, 20801);
  assert.equal(call.args.p_score, g.final.score);
  assert.equal(call.args.p_pulses, g.final.pulses_used);
  assert.match(call.args.p_run_hash as string, /^[0-9a-f]{64}$/);
  assert.equal(call.args.p_seed, g.seed);
  assert.ok(s.calls.every((c) => c.url.startsWith(ENV.url)));
});

test("Time Attack is stored but reported as not verified", async () => {
  const res = await server().send(body(finished("time_attack")));
  assert.equal(res.status, 200);
  assert.equal(res.body.verified, false);
  assert.equal(res.body.reason, "clock_unverifiable");
});

test("rejected runs never reach the database write", async () => {
  const g = finished("classic");
  const s = server();
  assert.equal((await s.send(body(g, { score: 999999 }))).status, 422);
  assert.equal((await s.send("{not json")).status, 400);
  assert.equal((await s.send(body(g, { config: {} }))).status, 400);
  assert.equal((await s.send("x".repeat(MAX_BODY_BYTES + 1))).status, 413);
  assert.equal(s.recorded().length, 0);
});

test("rate limit is applied before the body is processed", async () => {
  const s = server({ allowed: false });
  assert.equal((await s.send("{not json")).status, 429);
  assert.equal(s.recorded().length, 0);
});

test("a Daily run has no seed of its own, and a seed the server never issued is refused", async () => {
  const daily = finished("daily");
  const s = server({ today: daily.day });
  assert.equal((await s.send(body(daily))).status, 200);
  assert.equal(s.recorded()[0].args.p_seed, null);
  const refused = await server({ status: "unknown_seed" }).send(body(finished("classic")));
  assert.deepEqual(refused, { status: 422, body: { error: "unknown_seed" } });
});

test("duplicates and database failures", async () => {
  const g = body(finished("classic"));
  assert.equal((await server({ status: "duplicate_run" }).send(g)).status, 409);
  assert.equal((await server({ status: "already_submitted" }).send(g)).status, 409);
  assert.equal((await server({ status: "not_improved" }).send(g)).status, 200);
  assert.deepEqual(await server({ fail: true }).send(g), { status: 500, body: { error: "server_error" } });
});

test("malformed rpc replies never masquerade as rate limits", async () => {
  for (const payload of [[], null, {}, { allowed: true, server_epoch: -1 }]) {
    const req = new Request("https://example.invalid", {
      method: "POST", headers: { Authorization: "Bearer token" }, body: "{}",
    });
    const res = await handleSubmitScore(req, {
      env: ENV,
      fetch: async (url, init) => {
        assert.ok(init?.signal);
        assert.equal(init.redirect, "error");
        return Response.json(String(url).endsWith("/user") ? { id: USER } : payload);
      },
    });
    assert.equal(res.status, 500);
  }
});
