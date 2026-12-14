// Port of the ranked part of scripts/gameplay/game_modes.gd. The configuration always comes from the mode
// name; nothing the client sends can change the rules of a run.

import { type Config, DEFAULT_CONFIG } from "./rules.ts";

export const RANKED_MODES = ["classic", "daily", "time_attack", "endless", "survival"] as const;
export type RankedMode = (typeof RANKED_MODES)[number];

/** PulseGame.NEW_SPECIAL_WEIGHTS: prism, nova, time, freeze, gravity. */
const NEW_SPECIALS: readonly number[] = [2, 1, 1, 1, 2];

const OVERRIDES: Readonly<Record<RankedMode, Partial<Config>>> = {
  classic: {},
  daily: {},
  time_attack: { pulses: 9999, bonus: false },
  endless: { colors: 4, ramp: true, pulses: 12 },
  survival: { colors: 4, ramp: true, ramp_speed: 2, pulses: 8, undo: 0 },
};

export function isRankedMode(value: unknown): value is RankedMode {
  return typeof value === "string" && (RANKED_MODES as readonly string[]).includes(value);
}

export function modeConfig(mode: RankedMode): Config {
  return { ...DEFAULT_CONFIG, special_weights2: NEW_SPECIALS, ...OVERRIDES[mode] };
}

/** SaveStore.daily_seed(day); `day` is the UTC day number (Unix seconds / 86400). */
export function dailySeed(day: number): number {
  return Number((BigInt(day) * 2654435761n + 12345n) % 2147483647n);
}
