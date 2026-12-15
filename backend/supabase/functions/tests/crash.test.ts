import assert from "node:assert/strict";
import { test } from "node:test";

import { handleCrashReport, MAX_CRASH_BYTES } from "../_shared/crash.ts";

const ENV = { url: "http://project.invalid", secretKey: "test-only-not-a-key" };
const ENTRY = { file: "res:scripts/ui/main.gd", line: 12, function: "_ready", message: "Invalid call", count: 2 };
const GOOD = { version: "1.0.0", platform: "Android", reports: [ENTRY] };

function server(opts: { status?: string; fail?: boolean } = {}) {
  const calls: { url: string; args: Record<string, unknown> }[] = [];
  const fakeFetch = (async (input: string, init: RequestInit = {}) => {
    calls.push({ url: input, args: JSON.parse(init.body as string) });
    if (opts.fail) return new Response("secret database detail", { status: 500 });
    return Response.json({ status: opts.status ?? "recorded" });
  }) as typeof fetch;
  const send = async (payload: unknown, method = "POST") => {
    const res = await handleCrashReport(
      new Request("http://fn.invalid/crash-report", {
        method,
        body: method === "POST" ? (typeof payload === "string" ? payload : JSON.stringify(payload)) : undefined,
      }),
      { env: ENV, fetch: fakeFetch },
    );
    const text = await res.text();
    assert.ok(!text.includes(ENV.secretKey) && !text.includes("secret database detail"), "nothing internal leaks");
    return res.status;
  };
  return { send, calls };
}

test("valid reports are stored with exactly the known fields", async () => {
  const s = server();
  assert.equal(await s.send({ ...GOOD, player: "x", reports: [{ ...ENTRY, device: "y" }] }), 200);
  assert.equal(s.calls.length, 1);
  assert.ok(s.calls[0].url.endsWith("/rest/v1/rpc/record_crash_reports"));
  assert.deepEqual(s.calls[0].args, { p_version: "1.0.0", p_platform: "Android", p_reports: [ENTRY] });
});

test("anything malformed or too large is refused before the database", async () => {
  const s = server();
  assert.equal(await s.send(null, "GET"), 405);
  assert.equal(await s.send("not json"), 400);
  assert.equal(await s.send({ ...GOOD, reports: [] }), 400);
  assert.equal(await s.send({ ...GOOD, reports: Array(21).fill(ENTRY) }), 400);
  assert.equal(await s.send({ ...GOOD, platform: "x".repeat(41) }), 400);
  assert.equal(await s.send({ ...GOOD, reports: [{ ...ENTRY, message: "x".repeat(201) }] }), 400);
  assert.equal(await s.send({ ...GOOD, reports: [{ ...ENTRY, line: -1 }] }), 400);
  assert.equal(await s.send({ ...GOOD, reports: [{ ...ENTRY, count: 1.5 }] }), 400);
  assert.equal(await s.send("x".repeat(MAX_CRASH_BYTES + 1)), 413);
  assert.equal(s.calls.length, 0);
});

test("a full table and a database error keep the reports on the device", async () => {
  assert.equal(await server({ status: "full" }).send(GOOD), 429);
  assert.equal(await server({ fail: true }).send(GOOD), 500);
});

test("unexpected database status is not a quota rejection", async () => {
  assert.equal(await server({ status: "unknown" }).send(GOOD), 500);
});
