// Port of scripts/core/pulse_rng.gd: a 64-bit LCG. GDScript integers wrap at 64 bits, so the state is kept
// as a BigInt truncated to 64 bits after every step.

const MULTIPLIER = 6364136223846793005n;
const INCREMENT = 1442695040888963407n;
const SEED_MASK = 0x5deece66dn;

export class PulseRng {
  /** Unsigned 64-bit state. */
  private state: bigint;

  constructor(seed: bigint | number) {
    this.state = BigInt.asUintN(64, BigInt(seed) ^ SEED_MASK);
    this.nextU31();
    this.nextU31();
  }

  nextU31(): number {
    this.state = BigInt.asUintN(64, this.state * MULTIPLIER + INCREMENT);
    // Bits 33..63. Arithmetic (GDScript) and logical shift agree here because exactly 31 bits remain.
    return Number(this.state >> 33n);
  }

  /** Uniform-ish integer in [0, n). */
  nextInt(n: number): number {
    return this.nextU31() % n;
  }

  /** The state as GDScript prints it (signed 64-bit). */
  stateString(): string {
    return BigInt.asIntN(64, this.state).toString();
  }

  getState(): bigint {
    return this.state;
  }

  setState(state: bigint): void {
    this.state = BigInt.asUintN(64, state);
  }
}
