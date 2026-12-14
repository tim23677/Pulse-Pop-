// Port of the parts of scripts/gameplay/pulse_game.gd that a server needs to re-play a run: setup, pulse,
// undo, scoring, special stones and spawns. The GDScript file is the reference; tests/parity.test.ts compares
// this port with vectors recorded from it. Change both together and bump RULES_VERSION in both.
//
// Not ported: rendering events, hints, state loading from disk, and the statistics cleared_by_color and
// chain_hist, which do not influence the score.

import { PulseRng } from "./rng.ts";

export const RULES_VERSION = 2;
export const SIZE = 7;
export const CELLS = 49;
const EMPTY = -1;
const MAX_COLORS = 6;
const MIN_GROUP = 3;
const PERFECT_BONUS = 500;
const MAX_CHAIN = 64;
const MAX_HISTORY = 5;
const DIRS: ReadonlyArray<readonly [number, number]> = [[-1, 0], [0, 1], [1, 0], [0, -1]];

const NONE = 0;
const BOMB = 1;
const BOLT_H = 2;
const BOLT_V = 3;
const MULT = 4;
const CHAMELEON = 5;
const MAGNET = 6;
const PRISM = 7;
const NOVA = 8;
const TIME = 9;
const FREEZE = 10;
const GRAVITY = 11;
const GRAVITY_RANGE = 2;
const TIME_SECONDS = 3;
const MAX_FREEZE_CHARGES = 2;

export interface Config {
  readonly range: number;
  readonly pulses: number;
  readonly spawn: number;
  readonly colors: number;
  readonly fill: number;
  readonly ramp: boolean;
  readonly bonus: boolean;
  readonly undo: number;
  readonly special_rate: number;
  readonly special_after: number;
  readonly special_weights: readonly number[];
  readonly special_weights2: readonly number[];
  readonly bomb_radius: number;
  readonly nova_radius: number;
  readonly ramp_speed: number;
}

export const DEFAULT_CONFIG: Config = {
  range: 4,
  pulses: 14,
  spawn: 3,
  colors: 5,
  fill: 26,
  ramp: false,
  bonus: true,
  undo: 1,
  special_rate: 8,
  special_after: 2,
  special_weights: [3, 2, 2, 2, 2],
  special_weights2: [0, 0, 0, 0, 0],
  bomb_radius: 1,
  nova_radius: 2,
  ramp_speed: 1,
};

interface Snapshot {
  readonly grid: number[];
  readonly special: number[];
  readonly rng: bigint;
  readonly score: number;
  readonly pulsesLeft: number;
  readonly pulsesUsed: number;
  readonly bestChain: number;
  readonly totalCleared: number;
  readonly groupsCleared: number;
  readonly specialsTriggered: number;
  readonly perfectClears: number;
  readonly freezeCharges: number;
  readonly timeEarned: number;
  readonly bestPulse: number;
}

export type OverReason = "" | "out_of_pulses" | "stuck";

function inBounds(row: number, col: number): boolean {
  return row >= 0 && row < SIZE && col >= 0 && col < SIZE;
}

const rowOf = (cell: number): number => Math.floor(cell / SIZE);
const colOf = (cell: number): number => cell % SIZE;
const ascending = (a: number, b: number): number => a - b;

export class PulseGame {
  grid: number[] = new Array<number>(CELLS).fill(EMPTY);
  special: number[] = new Array<number>(CELLS).fill(NONE);
  rng: PulseRng;
  readonly cfg: Config;
  score = 0;
  pulsesLeft: number;
  pulsesUsed = 0;
  bestChain = 0;
  totalCleared = 0;
  groupsCleared = 0;
  specialsTriggered = 0;
  perfectClears = 0;
  undoCharges: number;
  freezeCharges = 0;
  timeEarned = 0;
  bestPulse = 0;
  gameOver = false;
  overReason: OverReason = "";
  private history: Snapshot[] = [];

  /** `config` must be trusted and complete (see modes.ts); it is not sanitised here. */
  constructor(seed: number, config: Config) {
    this.cfg = config;
    this.rng = new PulseRng(seed);
    this.pulsesLeft = config.pulses;
    this.undoCharges = config.undo;
    for (let placed = 0; placed < config.fill; placed++) {
      const cell = this.randomEmpty();
      if (cell < 0) break;
      this.grid[cell] = this.safeColor(cell);
    }
  }

  canUndo(): boolean {
    return this.undoCharges > 0 && this.history.length > 0 && !this.gameOver;
  }

  undo(): boolean {
    if (!this.canUndo()) return false;
    const prev = this.history.pop() as Snapshot;
    this.grid = prev.grid;
    this.special = prev.special;
    this.rng.setState(prev.rng);
    this.score = prev.score;
    this.pulsesLeft = prev.pulsesLeft;
    this.pulsesUsed = prev.pulsesUsed;
    this.bestChain = prev.bestChain;
    this.totalCleared = prev.totalCleared;
    this.groupsCleared = prev.groupsCleared;
    this.specialsTriggered = prev.specialsTriggered;
    this.perfectClears = prev.perfectClears;
    this.freezeCharges = prev.freezeCharges;
    this.timeEarned = prev.timeEarned;
    this.bestPulse = prev.bestPulse;
    this.undoCharges -= 1;
    return true;
  }

  private snapshot(): Snapshot {
    return {
      grid: this.grid.slice(),
      special: this.special.slice(),
      rng: this.rng.getState(),
      score: this.score,
      pulsesLeft: this.pulsesLeft,
      pulsesUsed: this.pulsesUsed,
      bestChain: this.bestChain,
      totalCleared: this.totalCleared,
      groupsCleared: this.groupsCleared,
      specialsTriggered: this.specialsTriggered,
      perfectClears: this.perfectClears,
      freezeCharges: this.freezeCharges,
      timeEarned: this.timeEarned,
      bestPulse: this.bestPulse,
    };
  }

  stoneCount(): number {
    let n = 0;
    for (const v of this.grid) if (v !== EMPTY) n++;
    return n;
  }

  private movable(cell: number): boolean {
    return this.grid[cell] !== EMPTY && this.special[cell] !== MAGNET;
  }

  wouldMove(row: number, col: number): boolean {
    if (!inBounds(row, col)) return false;
    for (const [dr, dc] of DIRS) {
      for (let k = 1; k <= this.cfg.range; k++) {
        const r = row + dr * k;
        const c = col + dc * k;
        if (!inBounds(r, c)) break;
        if (!this.movable(r * SIZE + c)) continue;
        if (this.grid[(row + dr * (k - 1)) * SIZE + col + dc * (k - 1)] === EMPTY) return true;
      }
    }
    return false;
  }

  hasValidPulse(): boolean {
    for (let cell = 0; cell < CELLS; cell++) {
      if (this.wouldMove(rowOf(cell), colOf(cell))) return true;
    }
    return false;
  }

  /** Fires a pulse. Returns false, changing nothing, if the game is over or nothing would move. */
  applyPulse(row: number, col: number): boolean {
    if (this.gameOver || !this.wouldMove(row, col)) return false;
    this.history.push(this.snapshot());
    if (this.history.length > MAX_HISTORY) this.history.shift();
    const before = this.score;
    this.slide(row, col, this.cfg.range);
    this.magnetPull();
    this.pulsesUsed += 1;
    this.pulsesLeft -= 1;
    let chain = this.resolve(true);
    if (this.stoneCount() === 0) {
      this.score += PERFECT_BONUS;
      this.perfectClears += 1;
    }
    this.spawn();
    chain = Math.max(chain, this.resolve(false));
    if (this.cycleChameleons()) chain = Math.max(chain, this.resolve(true));
    this.bestPulse = Math.max(this.bestPulse, this.score - before);
    if (this.pulsesLeft <= 0) {
      this.gameOver = true;
      this.overReason = "out_of_pulses";
    } else if (!this.hasValidPulse()) {
      this.gameOver = true;
      this.overReason = "stuck";
    }
    return true;
  }

  private slide(row: number, col: number, rangeLen: number): void {
    for (const [dr, dc] of DIRS) {
      for (let k = 1; k <= rangeLen; k++) {
        const r = row + dr * k;
        const c = col + dc * k;
        if (!inBounds(r, c)) break;
        const from = r * SIZE + c;
        if (!this.movable(from)) continue;
        let dest = k;
        while (dest > 0 && this.grid[(row + dr * (dest - 1)) * SIZE + col + dc * (dest - 1)] === EMPTY) dest--;
        if (dest < k) this.moveStone(from, (row + dr * dest) * SIZE + col + dc * dest);
      }
    }
  }

  private moveStone(from: number, to: number): void {
    this.grid[to] = this.grid[from];
    this.special[to] = this.special[from];
    this.grid[from] = EMPTY;
    this.special[from] = NONE;
  }

  private magnetPull(): void {
    for (let cell = 0; cell < CELLS; cell++) {
      if (this.special[cell] !== MAGNET) continue;
      const r = rowOf(cell);
      const c = colOf(cell);
      for (const [dr, dc] of DIRS) {
        const r1 = r + dr;
        const c1 = c + dc;
        const r2 = r + dr * 2;
        const c2 = c + dc * 2;
        if (!inBounds(r2, c2) || this.grid[r1 * SIZE + c1] !== EMPTY) continue;
        const far = r2 * SIZE + c2;
        if (this.grid[far] === this.grid[cell] && this.special[far] !== MAGNET) this.moveStone(far, r1 * SIZE + c1);
      }
    }
  }

  /** Connected same-colour cells starting at `start`; marks them in `seen`. */
  private flood(start: number, seen: Uint8Array): number[] {
    const color = this.grid[start];
    const members: number[] = [];
    const stack: number[] = [start];
    seen[start] = 1;
    while (stack.length > 0) {
      const cur = stack.pop() as number;
      members.push(cur);
      for (const [dr, dc] of DIRS) {
        const nr = rowOf(cur) + dr;
        const nc = colOf(cur) + dc;
        if (!inBounds(nr, nc)) continue;
        const ni = nr * SIZE + nc;
        if (seen[ni] === 0 && this.grid[ni] === color) {
          seen[ni] = 1;
          stack.push(ni);
        }
      }
    }
    return members;
  }

  private findGroups(): number[][] {
    const seen = new Uint8Array(CELLS);
    const groups: number[][] = [];
    for (let start = 0; start < CELLS; start++) {
      if (this.grid[start] === EMPTY || seen[start] === 1) continue;
      const members = this.flood(start, seen);
      if (members.length >= MIN_GROUP) groups.push(members.sort(ascending));
    }
    return groups;
  }

  private groupSizeAt(cell: number): number {
    if (this.grid[cell] === EMPTY) return 0;
    return this.flood(cell, new Uint8Array(CELLS)).length;
  }

  private resolve(adoptPrism: boolean): number {
    let chain = 0;
    while (chain < MAX_CHAIN) {
      if (adoptPrism) this.prismAdopt();
      const groups = this.findGroups();
      if (groups.length === 0) break;
      chain += 1;
      const cleared = new Set<number>();
      const queue: number[] = [];
      for (const g of groups) {
        for (const cell of g) {
          cleared.add(cell);
          if (this.special[cell] !== NONE) queue.push(cell);
        }
      }
      let multBonus = 0;
      const blasts: number[][] = [];
      const gravityOrigins: number[] = [];
      for (let qi = 0; qi < queue.length; qi++) {
        const origin = queue[qi];
        const r = rowOf(origin);
        const c = colOf(origin);
        const targets: number[] = [];
        switch (this.special[origin]) {
          case BOMB: {
            const rad = this.cfg.bomb_radius;
            for (let dr = -rad; dr <= rad; dr++) {
              for (let dc = -rad; dc <= rad; dc++) {
                if (inBounds(r + dr, c + dc)) targets.push((r + dr) * SIZE + c + dc);
              }
            }
            break;
          }
          case BOLT_H:
            for (let cc = 0; cc < SIZE; cc++) targets.push(r * SIZE + cc);
            break;
          case BOLT_V:
            for (let rr = 0; rr < SIZE; rr++) targets.push(rr * SIZE + c);
            break;
          case MULT:
            multBonus += 1;
            break;
          case NOVA: {
            const rad = this.cfg.nova_radius;
            for (let dr = -rad; dr <= rad; dr++) {
              for (let dc = -rad; dc <= rad; dc++) {
                if (Math.abs(dr) + Math.abs(dc) <= rad && inBounds(r + dr, c + dc)) {
                  targets.push((r + dr) * SIZE + c + dc);
                }
              }
            }
            break;
          }
          case TIME:
            this.pulsesLeft += 1;
            this.timeEarned += TIME_SECONDS;
            break;
          case FREEZE:
            this.freezeCharges = Math.min(MAX_FREEZE_CHARGES, this.freezeCharges + 1);
            break;
          case GRAVITY:
            gravityOrigins.push(origin);
            break;
        }
        this.specialsTriggered += 1;
        const newly: number[] = [];
        for (const t of targets) {
          if (this.grid[t] !== EMPTY && !cleared.has(t)) {
            cleared.add(t);
            newly.push(t);
            if (this.special[t] !== NONE) queue.push(t);
          }
        }
        blasts.push(newly);
      }
      const mult = chain + multBonus;
      const removed: number[] = [];
      for (const g of groups) {
        const n = g.length;
        this.score += 10 * n * (n - 2) * mult;
        this.totalCleared += n;
        this.groupsCleared += 1;
        removed.push(...g);
      }
      for (const cells of blasts) {
        this.score += 10 * mult * cells.length;
        this.totalCleared += cells.length;
        removed.push(...cells);
      }
      for (const cell of removed) {
        this.grid[cell] = EMPTY;
        this.special[cell] = NONE;
      }
      removed.sort(ascending);
      for (const cell of removed) this.slide(rowOf(cell), colOf(cell), 1);
      gravityOrigins.sort(ascending);
      for (const origin of gravityOrigins) this.slide(rowOf(origin), colOf(origin), GRAVITY_RANGE);
    }
    this.bestChain = Math.max(this.bestChain, chain);
    if (chain >= 2 && this.cfg.bonus) this.pulsesLeft += chain < 4 ? 1 : 2;
    return chain;
  }

  private prismAdopt(): void {
    for (let cell = 0; cell < CELLS; cell++) {
      if (this.special[cell] !== PRISM || this.grid[cell] === EMPTY || this.groupSizeAt(cell) >= MIN_GROUP) continue;
      const own = this.grid[cell];
      const candidates: number[] = [];
      for (const [dr, dc] of DIRS) {
        const nr = rowOf(cell) + dr;
        const nc = colOf(cell) + dc;
        if (!inBounds(nr, nc)) continue;
        const nv = this.grid[nr * SIZE + nc];
        if (nv !== EMPTY && !candidates.includes(nv)) candidates.push(nv);
      }
      candidates.sort(ascending);
      let bestColor = own;
      let bestSize = 0;
      for (const color of candidates) {
        this.grid[cell] = color;
        const n = this.groupSizeAt(cell);
        if (n >= MIN_GROUP && n > bestSize) {
          bestSize = n;
          bestColor = color;
        }
      }
      this.grid[cell] = bestColor;
    }
  }

  private cycleChameleons(): boolean {
    const n = this.colorCount();
    let changed = false;
    for (let cell = 0; cell < CELLS; cell++) {
      if (this.special[cell] === CHAMELEON && this.grid[cell] !== EMPTY) {
        this.grid[cell] = (this.grid[cell] + 1) % n;
        changed = true;
      }
    }
    return changed;
  }

  private colorCount(): number {
    let n = this.cfg.colors;
    if (this.cfg.ramp) n = Math.min(MAX_COLORS, n + Math.floor((this.pulsesUsed * this.cfg.ramp_speed) / 12));
    return Math.min(MAX_COLORS, Math.max(3, n));
  }

  private spawnCount(): number {
    let n = this.cfg.spawn;
    if (this.cfg.ramp) {
      n += Math.min(2 + this.cfg.ramp_speed - 1, Math.floor((this.pulsesUsed * this.cfg.ramp_speed) / 20));
    }
    return n;
  }

  private spawn(): void {
    if (this.freezeCharges > 0 && this.stoneCount() > 0) {
      this.freezeCharges -= 1;
      return;
    }
    const count = this.spawnCount();
    for (let i = 0; i < count; i++) {
      const cell = this.randomEmpty();
      if (cell < 0) break;
      this.grid[cell] = this.safeColor(cell);
      this.special[cell] = this.rollSpecial();
      // Fairness rule: a spawn may never take away the last possible pulse.
      if (!this.hasValidPulse()) {
        this.grid[cell] = EMPTY;
        this.special[cell] = NONE;
        break;
      }
    }
  }

  private rollSpecial(): number {
    if (this.cfg.special_rate <= 0 || this.pulsesUsed <= this.cfg.special_after) return NONE;
    if (this.rng.nextInt(100) >= this.cfg.special_rate) return NONE;
    const weights = [...this.cfg.special_weights, ...this.cfg.special_weights2];
    const total = weights.reduce((sum, w) => sum + w, 0);
    if (total <= 0) return NONE;
    let pick = this.rng.nextInt(total);
    let index = 0;
    for (let i = 0; i < weights.length; i++) {
      pick -= weights[i];
      if (pick < 0) {
        index = i;
        break;
      }
    }
    switch (index) {
      case 0:
        return BOMB;
      case 1:
        return this.rng.nextInt(2) === 0 ? BOLT_H : BOLT_V;
      case 2:
        return MULT;
      case 3:
        return CHAMELEON;
      case 4:
        return MAGNET;
      case 5:
        return PRISM;
      case 6:
        return NOVA;
      case 7:
        return TIME;
      case 8:
        return FREEZE;
      default:
        return GRAVITY;
    }
  }

  private randomEmpty(): number {
    const empties: number[] = [];
    for (let i = 0; i < CELLS; i++) if (this.grid[i] === EMPTY) empties.push(i);
    if (empties.length === 0) return -1;
    return empties[this.rng.nextInt(empties.length)];
  }

  private safeColor(cell: number): number {
    const n = this.colorCount();
    const start = this.rng.nextInt(n);
    for (let i = 0; i < n; i++) {
      const color = (start + i) % n;
      this.grid[cell] = color;
      if (this.groupSizeAt(cell) < MIN_GROUP) return color;
    }
    this.grid[cell] = EMPTY;
    return start;
  }

  /** Canonical state used by the parity test. Must stay identical to state_text() in tools/make_vectors.gd. */
  stateText(): string {
    let valid = "";
    for (let cell = 0; cell < CELLS; cell++) valid += this.wouldMove(rowOf(cell), colOf(cell)) ? "1" : "0";
    return [
      this.grid.join(","),
      this.special.join(","),
      this.rng.stateString(),
      this.score,
      this.pulsesLeft,
      this.pulsesUsed,
      this.bestChain,
      this.totalCleared,
      this.groupsCleared,
      this.specialsTriggered,
      this.perfectClears,
      this.undoCharges,
      this.freezeCharges,
      this.timeEarned,
      this.bestPulse,
      this.gameOver ? "1" : "0",
      this.overReason,
      this.canUndo() ? "1" : "0",
      valid,
    ].join("|");
  }
}
