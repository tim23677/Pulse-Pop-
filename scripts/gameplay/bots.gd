class_name PulseBots
extends RefCounted
## Simple automated players used for balance simulation and tests. Never shipped as a gameplay feature.


## Plays a full game with uniformly random valid pulses. Returns the finished game.
static func play_random(
	seed_value: int, config: Dictionary = {}, max_pulses: int = 500
) -> PulseGame:
	var game := PulseGame.new()
	game.setup(seed_value, config)
	var pick := PulseRng.new(seed_value + 99991)
	var guard := 0
	while not game.game_over and guard < max_pulses:
		var moves := game.valid_pulses()
		if moves.is_empty():
			break
		var m: Vector2i = moves[pick.next_int(moves.size())]
		game.apply_pulse(m.x, m.y)
		guard += 1
	return game


## Greedy player: picks the pulse with the highest immediate score, ties broken by first cell.
## `stop` is an optional Callable(game) -> bool that ends the game early (e.g. challenge goal met).
static func play_greedy(
	seed_value: int, config: Dictionary = {}, stop: Callable = Callable(), max_pulses: int = 500
) -> PulseGame:
	var game := PulseGame.new()
	game.setup(seed_value, config)
	var guard := 0
	while not game.game_over and guard < max_pulses:
		if stop.is_valid() and stop.call(game):
			break
		var moves := game.valid_pulses()
		if moves.is_empty():
			break
		var best := moves[0]
		var best_value := -1
		for m in moves:
			var probe := game.clone()
			var before := probe.pulses_left
			probe.apply_pulse(m.x, m.y)
			var value := probe.score - game.score + (probe.pulses_left - before + 1) * 40
			if value > best_value:
				best_value = value
				best = m
		game.apply_pulse(best.x, best.y)
		guard += 1
	return game


## Beam search for a tap sequence that satisfies `goal` (Callable(game) -> bool) within the game's pulse budget.
## `progress` is a Callable(game) -> float used to rank states (higher is better). Returns the tap log
## (cell indices, row * 7 + col) or an empty array if none was found. The game is deterministic for a
## given seed and config, so a returned log is a verifiable solution (see PulseGame.replay).
static func search(
	seed_value: int, config: Dictionary, goal: Callable, progress: Callable, width: int = 40
) -> Array:
	var root := PulseGame.new()
	root.setup(seed_value, config)
	if goal.call(root):
		return []
	var beam: Array = [root]
	for _depth in int(root.cfg["pulses"]) + 2:
		var next: Array = []
		for g: PulseGame in beam:
			for m in g.valid_pulses():
				var child := g.clone()
				child.apply_pulse(m.x, m.y)
				if goal.call(child):
					return child.tap_log.duplicate()
				if not child.game_over:
					next.append(
						[float(progress.call(child)) + float(child.pulses_left) * 25.0, child]
					)
		if next.is_empty():
			return []
		next.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		beam = []
		for k in mini(width, next.size()):
			beam.append(next[k][1])
	return []
