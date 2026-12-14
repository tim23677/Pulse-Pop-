// Local test server for tests/online_http_test.gd. It listens on 127.0.0.1 only and exits after 90 seconds.
// /functions/v1/submit-score runs the real handler; only auth and the two database functions are faked.
// Usage: node --experimental-strip-types tests/online_stub_server.mjs <file to write the port to>

import { createServer } from "node:http";
import { renameSync, writeFileSync } from "node:fs";
import { handleSubmitScore } from "../backend/supabase/functions/_shared/handler.ts";

const env = { url: "http://backend.invalid", secretKey: "stub-only" };

async function fakeFetch(url, init) {
  const json = (body) => new Response(JSON.stringify(body), { status: 200 });
  if (url.endsWith("/auth/v1/user")) return init.headers.Authorization === "Bearer access-1" ? json({ id: "u1" }) : new Response("", { status: 401 });
  if (url.endsWith("/rpc/register_score_attempt")) return json({ allowed: true, server_epoch: Math.floor(Date.now() / 1000) });
  if (url.endsWith("/rpc/record_verified_score")) return json({ status: "recorded" });
  return new Response("", { status: 404 });
}

const server = createServer(async (req, res) => {
  const chunks = [];
  for await (const c of req) chunks.push(c);
  const body = Buffer.concat(chunks).toString("utf8");
  const send = (status, text, headers = {}) => {
    res.writeHead(status, { "Content-Type": "application/json", ...headers });
    res.end(text);
  };
  if (req.url === "/echo") return send(200, JSON.stringify({ method: req.method, header: req.headers["x-test"], body }));
  if (req.url === "/empty") return send(204, "");
  if (req.url === "/notjson") return send(200, "<html>");
  if (req.url === "/big") return send(200, JSON.stringify("x".repeat(20000)));
  if (req.url === "/slow") return void setTimeout(() => send(200, "{}"), 3000);
  if (req.url === "/redirect") return send(302, "", { Location: "/echo" });
  if (req.url === "/auth/v1/signup") return send(200, JSON.stringify({ access_token: "access-1", refresh_token: "refresh-1", expires_in: 3600 }));
  if (req.url === "/functions/v1/submit-score") {
    const request = new Request(env.url + req.url, {
      method: req.method,
      headers: { Authorization: req.headers.authorization ?? "" },
      body: req.method === "POST" ? body : undefined,
    });
    const answer = await handleSubmitScore(request, { env, fetch: fakeFetch });
    return send(answer.status, await answer.text());
  }
  return send(404, "{}");
});

server.listen(0, "127.0.0.1", () => {
  const file = process.argv[2];
  writeFileSync(file + ".tmp", String(server.address().port));
  renameSync(file + ".tmp", file);
});
setTimeout(() => process.exit(0), 90000);
