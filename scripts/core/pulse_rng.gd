class_name PulseRng
extends RefCounted
## Small deterministic PRNG (64-bit LCG). Used instead of RandomNumberGenerator so that
## seeds (Daily Pulse, challenges, tests) give identical boards on every platform and engine version.

var state: int = 1


func _init(seed_value: int = 1) -> void:
	state = seed_value ^ 0x5DEECE66D
	next_u31()
	next_u31()


func next_u31() -> int:
	state = state * 6364136223846793005 + 1442695040888963407
	return (state >> 33) & 0x7FFFFFFF


## Uniform-ish integer in [0, n).
func next_int(n: int) -> int:
	return next_u31() % n


func clone() -> PulseRng:
	var c := PulseRng.new(1)
	c.state = state
	return c
