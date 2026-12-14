// The TypeScript rules must reproduce every vector recorded from the GDScript rules (tools/make_vectors.gd).

import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

import { dailySeed, modeConfig, RANKED_MODES, type RankedMode } from "../_shared/modes.ts";
import { PulseRng } from "../_shared/rng.ts";
import { type Config, PulseGame, RULES_VERSION, SIZE } from "../_shared/rules.ts";

interface GameVector {
  name: string;
  mode: RankedMode | "";
  day?: number;
  seed: number;
  cfg: Config;
  init: number;
  steps: [number, number, number, number][];
  final: Record<string, unknown>;
}

interface Vectors {
  meta: {
    rules_version: number;
    ranked: string[];
    rng: { seed: string; u31: number[]; bounded: [number, number][]; state: string }[];
    daily_seeds: [number, number][];
    coverage: Record<string, number>;
  };
  games: GameVector[];
}

const vectors = JSON.parse(readFileSync(new URL("./vectors.json", import.meta.url), "utf8")) as Vectors;

function hash(text: string): number {
  let h = 2166136261;
  for (let i = 0; i < text.length; i++) h = Math.imul(h ^ text.charCodeAt(i), 16777619) >>> 0;
  return h;
}

function finalState(g: PulseGame): Record<string, unknown> {
  return {
    grid: g.grid,
    special: g.special,
    rng: g.rng.stateString(),
    score: g.score,
    pulses_left: g.pulsesLeft,
    pulses_used: g.pulsesUsed,
    best_chain: g.bestChain,
    total_cleared: g.totalCleared,
    groups_cleared: g.groupsCleared,
    specials_triggered: g.specialsTriggered,
    perfect_clears: g.perfectClears,
    undo_charges: g.undoCharges,
    freeze_charges: g.freezeCharges,
    time_earned: g.timeEarned,
    best_pulse: g.bestPulse,
    game_over: g.gameOver,
    over_reason: g.overReason,
  };
}

test("rules version and ranked modes match the game", () => {
  assert.equal(vectors.meta.rules_version, RULES_VERSION);
  assert.deepEqual(vectors.meta.ranked, [...RANKED_MODES]);
});

test("RNG matches including 64-bit wrap-around", () => {
  assert.ok(vectors.meta.rng.length >= 8);
  for (const v of vectors.meta.rng) {
    const r = new PulseRng(BigInt(v.seed));
    assert.deepEqual(v.u31.map(() => r.nextU31()), v.u31, `seed ${v.seed}`);
    assert.deepEqual(v.bounded.map(([n]) => [n, r.nextInt(n)]), v.bounded, `seed ${v.seed}`);
    assert.equal(r.stateString(), v.state, `seed ${v.seed}`);
  }
});

test("daily seeds match", () => {
  for (const [day, seed] of vectors.meta.daily_seeds) assert.equal(dailySeed(day), seed, `day ${day}`);
});

test("vectors cover every special stone and rare rule", () => {
  const needed = [
    ...Array.from({ length: 11 }, (_, i) => `blast_${i + 1}`),
    "undo", "perfect", "freeze", "time", "bonus", "magnet_pull", "prism_adopt", "chameleon_step",
    "over_out_of_pulses", "over_stuck",
  ];
  for (const key of needed) assert.ok((vectors.meta.coverage[key] ?? 0) > 0, `not covered: ${key}`);
  for (const mode of RANKED_MODES) assert.ok(vectors.games.some((g) => g.mode === mode), `no game: ${mode}`);
});

test("every recorded game replays identically, step by step", () => {
  let steps = 0;
  for (const v of vectors.games) {
    if (v.mode !== "") assert.deepEqual(modeConfig(v.mode), v.cfg, `${v.name}: server config differs`);
    if (v.mode === "daily") assert.equal(dailySeed(v.day as number), v.seed, v.name);
    const g = new PulseGame(v.seed, v.cfg);
    assert.equal(hash(g.stateText()), v.init, `${v.name}: setup`);
    v.steps.forEach(([action, score, pulsesLeft, h], i) => {
      const accepted = action === -1 ? g.undo() : g.applyPulse(Math.floor(action / SIZE), action % SIZE);
      assert.ok(accepted, `${v.name} step ${i}: action ${action} refused`);
      assert.deepEqual([g.score, g.pulsesLeft, hash(g.stateText())], [score, pulsesLeft, h], `${v.name} step ${i}`);
      steps++;
    });
    assert.deepEqual(finalState(g), v.final, `${v.name}: final state`);
  }
  console.log(`replayed ${vectors.games.length} games, ${steps} steps`);
});
