extends SceneTree
## Writes the parity vectors that the TypeScript port in backend/supabase/functions/_shared/ is tested against.
## The GDScript rules are the reference; this tool only plays games with them and records what happened.
##
##   godot --headless --path . -s tools/make_vectors.gd                        writes the committed file
##   godot --headless --path . -s tools/make_vectors.gd -- --out=/tmp/v.json   writes elsewhere (CI compares)
##
## Each step is [action, score, pulses_left, hash]; action is a cell index or -1 for an undo. The hash is
## FNV-1a 32 over state_text(). cleared_by_color and chain_hist are left out on purpose: they do not influence
## the score and the server does not track them.

const DEFAULT_OUT := "res://backend/supabase/functions/tests/vectors.json"
const GAMES := {"classic": 40, "daily": 30, "time_attack": 12, "endless": 24, "survival": 30}
const MAX_STEPS := {
	"classic": 200, "daily": 200, "time_attack": 90, "endless": 160, "survival": 160
}
const ALL_SPECIALS := [3, 3, 3, 3, 3]

var coverage := {}


func _init() -> void:
	var out_path := DEFAULT_OUT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	var games: Array[String] = []
	for mode: String in GameModes.RANKED:
		for i in int(GAMES[mode]):
			var day := 20454 + i * 13 if mode == "daily" else 0
			var seed_value := GameModes.seed_for(
				mode, day, 0, (i * 7368787 + mode.length() * 1009) % 2147483647
			)
			var rec := _play(seed_value, GameModes.config(mode), int(MAX_STEPS[mode]), i)
			rec["name"] = "%s-%d" % [mode, i]
			rec["mode"] = mode
			if mode == "daily":
				rec["day"] = day
			games.append(JSON.stringify(rec))
	games.append_array(_stress_games())
	var head := {
		"rules_version": PulseGame.RULES_VERSION,
		"ranked": GameModes.RANKED,
		"rng": _rng_vectors(),
		"daily_seeds": _daily_vectors(),
		"coverage": coverage,
	}
	var text := '{"meta":' + JSON.stringify(head) + ',\n"games":[\n' + ",\n".join(games) + "\n]}\n"
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		printerr("cannot write ", out_path)
		quit(1)
		return
	f.store_string(text)
	f.close()
	print("vectors: %d games, %d bytes -> %s" % [games.size(), text.length(), out_path])
	print("coverage: ", JSON.stringify(coverage))
	quit(0)


## Custom configurations that reach rare rules (all specials, perfect clears, the undo history limit, stuck boards).
func _stress_games() -> Array[String]:
	var cfgs: Array = [
		{
			"special_rate": 100,
			"special_after": 0,
			"special_weights": ALL_SPECIALS,
			"special_weights2": ALL_SPECIALS,
			"undo": 9
		},
		{
			"special_rate": 60,
			"special_after": 0,
			"special_weights2": ALL_SPECIALS,
			"colors": 3,
			"bomb_radius": 3,
			"nova_radius": 4
		},
		{"fill": 8, "spawn": 0, "colors": 3, "range": 6, "undo": 9, "pulses": 30},
		{
			"fill": 12,
			"spawn": 1,
			"colors": 3,
			"range": 6,
			"special_weights2": ALL_SPECIALS,
			"special_rate": 50,
			"special_after": 0
		},
		{"fill": 40, "spawn": 8, "colors": 6, "range": 1, "pulses": 40, "undo": 20},
		{
			"colors": 4,
			"ramp": true,
			"ramp_speed": 4,
			"pulses": 200,
			"special_weights2": ALL_SPECIALS,
			"special_rate": 30
		},
		{
			"special_rate": 100,
			"special_after": 0,
			"special_weights": [0, 0, 0, 0, 0],
			"special_weights2": [0, 0, 0, 1, 0],
			"colors": 3
		},
		{
			"special_rate": 100,
			"special_after": 0,
			"special_weights": [0, 0, 0, 1, 1],
			"special_weights2": [1, 0, 0, 0, 0],
			"colors": 4,
			"bonus": false
		},
	]
	var out: Array[String] = []
	for c in cfgs.size():
		for i in 8:
			var rec := _play(1000003 * (c + 1) + i * 7919, cfgs[c], 120, i)
			rec["name"] = "stress-%d-%d" % [c, i]
			rec["mode"] = ""
			out.append(JSON.stringify(rec))
	return out


## Plays one game. Even variants pick the best immediate move (long chains), odd ones random moves; both undo
## now and then, variant 3 of every 6 undoes as often as it can (exercises the history limit).
func _play(seed_value: int, config: Dictionary, max_steps: int, variant: int) -> Dictionary:
	var g := PulseGame.new()
	g.setup(seed_value, config)
	var pick := PulseRng.new(seed_value + 777)
	var rec := {"seed": seed_value, "cfg": g.cfg, "init": _hash(state_text(g)), "steps": []}
	var steps: Array = rec["steps"]
	var draining := false
	while steps.size() < max_steps:
		if variant % 6 == 3 and g.undo_charges > 1 and g.pulses_used >= 7:
			draining = true
		if draining and not g.can_undo():
			draining = false
		if g.can_undo() and (draining or pick.next_int(9) == 0):
			g.undo()
			_count("undo")
			steps.append([-1, g.score, g.pulses_left, _hash(state_text(g))])
			continue
		var moves := g.valid_pulses()
		if g.game_over or moves.is_empty():
			break
		var m: Vector2i = moves[pick.next_int(moves.size())]
		if variant % 2 == 0:
			m = _strongest_move(g)
		var res := g.apply_pulse(m.x, m.y)
		_cover(res["events"])
		steps.append([m.x * PulseGame.SIZE + m.y, g.score, g.pulses_left, _hash(state_text(g))])
	if g.game_over:
		_count("over_" + g.over_reason)
	rec["final"] = _final_state(g)
	return rec


## Picks by trying every pulse including its spawns. This is for long, varied test runs only. The in-game hint
## (PulseGame.suggest) deliberately does not look that far.
func _strongest_move(g: PulseGame) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_value := -1
	for m in g.valid_pulses():
		var probe := g.clone()
		probe.apply_pulse(m.x, m.y)
		var value := probe.score - g.score + (probe.pulses_left - g.pulses_left + 1) * 40
		if value > best_value:
			best_value = value
			best = m
	return best


func _cover(events: Array) -> void:
	for e in events:
		match String(e["type"]):
			"blast":
				_count("blast_%d" % int(e["kind"]))
			"move":
				if e.has("magnet"):
					_count("magnet_pull")
			"recolor":
				_count("prism_adopt" if e.has("prism") else "chameleon_step")
			"perfect", "freeze", "time", "bonus":
				_count(String(e["type"]))


func _count(key: String) -> void:
	coverage[key] = int(coverage.get(key, 0)) + 1


func _final_state(g: PulseGame) -> Dictionary:
	return {
		"grid": Array(g.grid),
		"special": Array(g.special),
		"rng": str(g.rng.state),
		"score": g.score,
		"pulses_left": g.pulses_left,
		"pulses_used": g.pulses_used,
		"best_chain": g.best_chain,
		"total_cleared": g.total_cleared,
		"groups_cleared": g.groups_cleared,
		"specials_triggered": g.specials_triggered,
		"perfect_clears": g.perfect_clears,
		"undo_charges": g.undo_charges,
		"freeze_charges": g.freeze_charges,
		"time_earned": int(g.time_earned),
		"best_pulse": g.best_pulse,
		"game_over": g.game_over,
		"over_reason": g.over_reason,
	}


## Must stay identical to stateText() in _shared/rules.ts.
static func state_text(g: PulseGame) -> String:
	var valid := ""
	for r in PulseGame.SIZE:
		for c in PulseGame.SIZE:
			valid += "1" if g.would_move(r, c) else "0"
	var parts: Array = [
		",".join(Array(g.grid).map(func(v: int) -> String: return str(v))),
		",".join(Array(g.special).map(func(v: int) -> String: return str(v))),
		str(g.rng.state),
		str(g.score),
		str(g.pulses_left),
		str(g.pulses_used),
		str(g.best_chain),
		str(g.total_cleared),
		str(g.groups_cleared),
		str(g.specials_triggered),
		str(g.perfect_clears),
		str(g.undo_charges),
		str(g.freeze_charges),
		str(int(g.time_earned)),
		str(g.best_pulse),
		"1" if g.game_over else "0",
		g.over_reason,
		"1" if g.can_undo() else "0",
		valid,
	]
	return "|".join(parts)


static func _hash(text: String) -> int:
	var h := 2166136261
	for i in text.length():
		h = ((h ^ text.unicode_at(i)) * 16777619) & 0xFFFFFFFF
	return h


## 64-bit values are written as strings: JSON numbers lose precision above 2^53.
func _rng_vectors() -> Array:
	var out: Array = []
	var seeds: Array[int] = [0, 1, -1, 12345, 2147483646, 1 << 40, -(1 << 40), 9223372036854775807]
	for s in seeds:
		var r := PulseRng.new(s)
		var draws: Array = []
		for i in 12:
			draws.append(r.next_u31())
		var bounded: Array = []
		for n in [1, 2, 5, 7, 49, 100, 1000003]:
			bounded.append([n, r.next_int(n)])
		out.append({"seed": str(s), "u31": draws, "bounded": bounded, "state": str(r.state)})
	return out


func _daily_vectors() -> Array:
	var out: Array = []
	for day: int in [0, 1, 20454, 20801, 47482, 100000]:
		out.append([day, SaveStore.daily_seed(day)])
	return out
