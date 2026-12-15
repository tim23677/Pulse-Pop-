extends SceneTree
## godot --headless -s tools/balance.gd -- [paired_seed_count] [first_seed]
## Two bots see each start. Default is 50,000 pairs, split via contiguous seed ranges.

const MODES := ["classic", "survival", "endless"]
const LIMIT := 500
var totals := {}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var count := 50000 if args.is_empty() else args[0].to_int()
	var first := 1 if args.size() < 2 else args[1].to_int()
	if count < 1 or first < 1 or count > 1000000 or first > 2000000000:
		quit(2)
		return
	for s in range(first, first + count):
		var mode: String = MODES[(s - 1) % MODES.size()]
		for choices in [1, 2]:
			if not simulate(mode, s, choices):
				printerr("Invalid round seed=%d mode=%s choices=%d" % [s, mode, choices])
				quit(1)
				return
		if (s - first + 1) % 500 == 0:
			print("CHECKPOINT ", s, " ", JSON.stringify(totals))
	print("BALANCE ", JSON.stringify({"first": first, "games": count * 2, "groups": totals}))
	quit()


func simulate(mode: String, s: int, choices: int) -> bool:
	var g := PulseGame.new()
	g.setup(s, GameModes.config(mode))
	var rng := PulseRng.new(s + 99991)
	var key := "%s_%d" % [mode, choices]
	var row: Dictionary = totals.get_or_add(key, {
		"games": 0, "points": 0, "pulses": 0, "single_start": 0, "capped": 0,
		"best_chain_6_plus": [0, 0, 0, 0, 0, 0, 0], "score_500_bands": {}
	})
	while not g.game_over and g.pulses_used < LIMIT:
		var moves := g.valid_pulses()
		if moves.is_empty():
			return false
		if g.pulses_used == 0 and moves.size() == 1:
			row.single_start += 1
		var idx := rng.next_int(moves.size())
		var m: Vector2i = moves[idx]
		if choices == 2 and moves.size() > 1:
			var other: Vector2i = moves[(idx + 1 + rng.next_int(moves.size() - 1)) % moves.size()]
			if immediate(g, other) > immediate(g, m):
				m = other
		var before := g.pulses_used
		g.apply_pulse(m.x, m.y)
		if g.pulses_used != before + 1:
			return false
	row.games += 1
	row.points += g.score
	row.pulses += g.pulses_used
	row.capped += int(not g.game_over)
	row.best_chain_6_plus[mini(6, g.best_chain)] += 1
	var band := str(floori(g.score / 500.0) * 500)
	row.score_500_bands[band] = row.score_500_bands.get(band, 0) + 1
	return true


func immediate(g: PulseGame, m: Vector2i) -> int:
	var probe := g.clone()
	probe.apply_pulse(m.x, m.y)
	return probe.score
