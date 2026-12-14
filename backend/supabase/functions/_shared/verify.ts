// Strict verification of a submitted run: the score is recomputed from the tap log with the server's rules,
// configuration and (for Daily Pulse) seed. Anything unexpected rejects the run.
//
// What a successful replay proves: the score is reachable with these taps from this seed. It does not prove
// that a person produced the taps, how often the seed was retried, or how long the run took.

import { isRankedMode, modeConfig, dailySeed, type RankedMode } from "./modes.ts";
import { CELLS, PulseGame, RULES_VERSION, SIZE } from "./rules.ts";

export const MAX_LOG_ENTRIES = 2000;
export const MAX_SEED = 2147483646;
/** How long after UTC midnight a Daily Pulse run for the previous day is still accepted. */
export const DAILY_GRACE_SECONDS = 1800;

export interface Submission {
  readonly mode: RankedMode;
  readonly rulesVersion: number;
  readonly runNonce: string;
  readonly score: number;
  readonly tapLog: readonly number[];
  /** Required for every mode but daily. */
  readonly seed: number | null;
  /** Required for daily: the day the board was played. */
  readonly day: number | null;
}

export interface VerifiedRun {
  readonly mode: RankedMode;
  readonly seed: number;
  /** Server day the run counts for (the played day for daily). */
  readonly day: number;
  readonly score: number;
  readonly pulses: number;
  /** Pulses that remain after removing undone ones; identifies the run for duplicate detection. */
  readonly effectiveTaps: readonly number[];
  /** False when a replay cannot establish the score (Time Attack: the clock is not in the tap log). */
  readonly verified: boolean;
}

export type Failure = { readonly ok: false; readonly error: string; readonly at?: number };
export type ParseResult = { readonly ok: true; readonly submission: Submission } | Failure;
export type VerifyResult = { readonly ok: true; readonly run: VerifiedRun } | Failure;

const KEYS: readonly string[] = ["mode", "rules_version", "run_nonce", "score", "tap_log", "seed", "day"];
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const fail = (error: string, at?: number): Failure => (at === undefined ? { ok: false, error } : { ok: false, error, at });

function isInt(value: unknown, min: number, max: number): value is number {
  return typeof value === "number" && Number.isInteger(value) && value >= min && value <= max;
}

export function parseSubmission(body: unknown): ParseResult {
  if (typeof body !== "object" || body === null || Array.isArray(body)) return fail("bad_request");
  const b = body as Record<string, unknown>;
  // A client that sends a config, a verified flag or anything else unknown is refused, not ignored.
  if (Object.keys(b).some((k) => !KEYS.includes(k))) return fail("unknown_field");
  if (!isRankedMode(b.mode)) return fail("mode_not_ranked");
  if (b.rules_version !== RULES_VERSION) return fail("wrong_rules_version");
  if (typeof b.run_nonce !== "string" || !UUID.test(b.run_nonce)) return fail("bad_run_nonce");
  if (!isInt(b.score, 0, 1000000000)) return fail("bad_score");
  if (!Array.isArray(b.tap_log) || b.tap_log.length === 0) return fail("bad_tap_log");
  if (b.tap_log.length > MAX_LOG_ENTRIES) return fail("log_too_large");
  for (let i = 0; i < b.tap_log.length; i++) {
    if (!isInt(b.tap_log[i], -1, CELLS - 1)) return fail("bad_tap", i);
  }
  const daily = b.mode === "daily";
  if (daily) {
    if (b.seed !== undefined) return fail("seed_not_allowed");
    if (!isInt(b.day, 0, 1000000)) return fail("bad_day");
  } else {
    if (b.day !== undefined) return fail("day_not_allowed");
    if (!isInt(b.seed, 0, MAX_SEED)) return fail("bad_seed");
  }
  return {
    ok: true,
    submission: {
      mode: b.mode,
      rulesVersion: RULES_VERSION,
      runNonce: b.run_nonce.toLowerCase(),
      score: b.score,
      tapLog: b.tap_log as number[],
      seed: daily ? null : (b.seed as number),
      day: daily ? (b.day as number) : null,
    },
  };
}

/** `nowSeconds` is the server's Unix time, never a value from the client. */
export function verifyRun(s: Submission, nowSeconds: number): VerifyResult {
  const today = Math.floor(nowSeconds / 86400);
  let seed: number;
  let day = today;
  if (s.mode === "daily") {
    const lateYesterday = s.day === today - 1 && nowSeconds % 86400 < DAILY_GRACE_SECONDS;
    if (s.day !== today && !lateYesterday) return fail("wrong_day");
    day = s.day as number;
    seed = dailySeed(day);
  } else {
    seed = s.seed as number;
  }
  const game = new PulseGame(seed, modeConfig(s.mode));
  const effective: number[] = [];
  for (let i = 0; i < s.tapLog.length; i++) {
    const action = s.tapLog[i];
    if (game.gameOver) return fail(action === -1 ? "undo_after_game_over" : "tap_after_game_over", i);
    if (action === -1) {
      if (!game.undo()) return fail("undo_not_available", i);
      effective.pop();
    } else {
      if (!game.applyPulse(Math.floor(action / SIZE), action % SIZE)) return fail("invalid_tap", i);
      effective.push(action);
    }
  }
  // Time Attack ends by the clock; every other ranked mode is only submitted once the rules end the game.
  const clocked = s.mode === "time_attack";
  if (!clocked && !game.gameOver) return fail("run_not_finished");
  if (game.pulsesUsed < 1) return fail("run_not_finished");
  if (game.score !== s.score) return fail("score_mismatch");
  return {
    ok: true,
    run: {
      mode: s.mode,
      seed,
      day,
      score: game.score,
      pulses: game.pulsesUsed,
      effectiveTaps: effective,
      verified: !clocked,
    },
  };
}

/** SHA-256 over mode, seed and effective taps, so that padding a copied log with undos gives the same hash. */
export async function runHash(run: VerifiedRun): Promise<string> {
  const text = `${run.mode}|${run.seed}|${run.effectiveTaps.join(",")}`;
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, "0")).join("");
}
