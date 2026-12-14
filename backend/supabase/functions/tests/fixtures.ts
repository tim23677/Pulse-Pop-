// Submissions built from the recorded GDScript games.

import { readFileSync } from "node:fs";

import type { RankedMode } from "../_shared/modes.ts";

export interface Game {
  name: string;
  mode: RankedMode | "";
  day?: number;
  seed: number;
  steps: [number, number, number, number][];
  final: { score: number; game_over: boolean; pulses_used: number };
}

export const games = (JSON.parse(readFileSync(new URL("./vectors.json", import.meta.url), "utf8")) as { games: Game[] })
  .games;

export const NONCE = "123e4567-e89b-42d3-a456-426614174000";

export const log = (g: Game): number[] => g.steps.map((s) => s[0]);

export function body(g: Game, extra: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    mode: g.mode,
    rules_version: 2,
    run_nonce: NONCE,
    score: g.final.score,
    tap_log: log(g),
    ...(g.mode === "daily" ? { day: g.day } : { seed: g.seed }),
    ...extra,
  };
}

/** A finished game of the mode without undo. Time Attack games are ended by the clock, so any of them serves. */
export function finished(mode: RankedMode): Game {
  const g = games.find((v) => v.mode === mode && (mode === "time_attack" || (v.final.game_over && !log(v).includes(-1))));
  if (g === undefined) throw new Error(`no finished ${mode} game without undo in the vectors`);
  return g;
}
