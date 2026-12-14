import assert from "node:assert/strict";
import { test } from "node:test";

import { modeConfig } from "../_shared/modes.ts";
import { PulseGame } from "../_shared/rules.ts";
import { MAX_LOG_ENTRIES, parseSubmission, runHash, type VerifiedRun, verifyRun } from "../_shared/verify.ts";
import { body, finished, type Game, games, log } from "./fixtures.ts";

const NOW = 20801 * 86400 + 43200;

function check(b: Record<string, unknown>, now = NOW): string {
  const parsed = parseSubmission(b);
  if (!parsed.ok) return parsed.error;
  const result = verifyRun(parsed.submission, now);
  return result.ok ? "ok" : result.error;
}

function run(g: Game, extra: Record<string, unknown> = {}, now = NOW): VerifiedRun {
  const parsed = parseSubmission(body(g, extra));
  assert.ok(parsed.ok);
  const result = verifyRun(parsed.submission, now);
  assert.ok(result.ok, `${g.name}: ${result.ok ? "" : result.error}`);
  return result.run;
}

const at = (g: Game): number => (g.mode === "daily" ? (g.day as number) * 86400 + 3600 : NOW);

test("every finished ranked game from the client is accepted, only Time Attack stays unverified", () => {
  let count = 0;
  for (const g of games) {
    if (g.mode === "" || (g.mode !== "time_attack" && !g.final.game_over)) continue;
    const r = run(g, {}, at(g));
    assert.equal(r.score, g.final.score);
    assert.equal(r.verified, g.mode !== "time_attack", g.name);
    count++;
  }
  assert.ok(count > 100, `only ${count} games`);
  assert.ok(games.some((g) => g.mode === "classic" && log(g).includes(-1) && g.final.game_over));
});

test("a claimed score that differs is rejected", () => {
  const g = finished("classic");
  assert.equal(check(body(g, { score: g.final.score + 1 })), "score_mismatch");
  assert.equal(check(body(g, { score: g.final.score - 1 })), "score_mismatch");
  assert.equal(check(body(g, { seed: g.seed + 1 })) === "ok", false);
});

test("invalid taps, impossible undos and actions after game over are rejected", () => {
  const g = finished("classic");
  const fresh = new PulseGame(g.seed, modeConfig("classic"));
  const dead = Array.from({ length: 49 }, (_, i) => i).find((i) => !fresh.wouldMove(Math.floor(i / 7), i % 7));
  assert.notEqual(dead, undefined);
  assert.equal(check(body(g, { tap_log: [dead, ...log(g)] })), "invalid_tap");
  assert.equal(check(body(g, { tap_log: [-1, ...log(g)] })), "undo_not_available");
  assert.equal(check(body(g, { tap_log: [log(g)[0], -1, log(g)[0], -1] })), "undo_not_available", "one charge only");
  assert.equal(check(body(g, { tap_log: [...log(g), 0] })), "tap_after_game_over");
  assert.equal(check(body(g, { tap_log: [...log(g), -1] })), "undo_after_game_over");
  const s = finished("survival");
  assert.equal(check(body(s, { tap_log: [log(s)[0], -1, ...log(s)] })), "undo_not_available", "survival has no undo");
});

test("an unfinished run is rejected except in Time Attack", () => {
  const g = finished("classic");
  assert.equal(check(body(g, { tap_log: log(g).slice(0, 3), score: g.steps[2][1] })), "run_not_finished");
});

test("daily: the seed follows from a day the server accepts", () => {
  const g = finished("daily");
  const day = g.day as number;
  assert.equal(check(body(g), day * 86400), "ok");
  assert.equal(check(body(g), (day + 1) * 86400 + 1799), "ok", "grace after midnight");
  assert.equal(check(body(g), (day + 1) * 86400 + 1800), "wrong_day");
  assert.equal(check(body(g), day * 86400 - 1), "wrong_day", "tomorrow's board");
  assert.equal(check(body(g, { seed: g.seed }), at(g)), "seed_not_allowed");
  assert.equal(check(body(g, { day: day + 1 }), (day + 1) * 86400 + 60) === "ok", false, "other board, other result");
});

test("malformed or oversized submissions are rejected", () => {
  const g = finished("classic");
  assert.equal(check(body(g, { rules_version: 1 })), "wrong_rules_version");
  assert.equal(check(body(g, { rules_version: "2" })), "wrong_rules_version");
  assert.equal(check(body(g, { tap_log: new Array(MAX_LOG_ENTRIES + 1).fill(0) })), "log_too_large");
  assert.equal(check(body(g, { tap_log: [] })), "bad_tap_log");
  assert.equal(check(body(g, { tap_log: "0,1,2" })), "bad_tap_log");
  for (const bad of [49, -2, 1.5, "3", null, true, [3]]) {
    assert.equal(check(body(g, { tap_log: [bad] })), "bad_tap", JSON.stringify(bad));
  }
  assert.equal(check(body(g, { config: { pulses: 999 } })), "unknown_field");
  assert.equal(check(body(g, { verified: true })), "unknown_field");
  for (const mode of ["zen", "challenge", "boss", "toString", 3]) {
    assert.equal(check(body(g, { mode })), "mode_not_ranked", String(mode));
  }
  assert.equal(check(body(g, { seed: -1 })), "bad_seed");
  assert.equal(check(body(g, { seed: 2147483647 })), "bad_seed");
  assert.equal(check(body(g, { seed: undefined })), "bad_seed");
  assert.equal(check(body(g, { day: 1 })), "day_not_allowed");
  assert.equal(check(body(g, { run_nonce: "abc" })), "bad_run_nonce");
  assert.equal(check(body(g, { score: -1 })), "bad_score");
  for (const b of [null, [], 3, "x"]) assert.equal(parseSubmission(b).ok, false);
});

test("padding a copied run with an undone pulse does not change its hash", async () => {
  const g = finished("classic");
  const original = run(g);
  const padded = run(g, { tap_log: [log(g)[0], -1, ...log(g)] });
  assert.equal(await runHash(padded), await runHash(original));
  assert.match(await runHash(original), /^[0-9a-f]{64}$/);
});
