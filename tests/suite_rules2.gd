class_name SuiteRules2
extends RefCounted
## Rules version 2: Prism, Nova, Time, Freeze, Gravity stones, config and state validation, modes, summary.


static func blank(cfg: Dictionary = {}) -> PulseGame:
	return SuiteSpecials.blank(cfg)


func run(t: Object) -> void:
	_async_hint(t)
	_prism(t)
	_nova(t)
	_time_stone(t)
	_freeze(t)
	_gravity(t)
	_new_specials_spawn(t)
	_sanitize_config(t)
	_state_validation(t)
	_state_fuzz(t)
	_summary_and_stats(t)
	_modes(t)
	_bosses(t)
	_mode_simulation(t)


func _prism(t: Object) -> void:
	print("[prism]")
	var g := blank()
	g.set_cell(3, 0, 2)
	g.set_cell(3, 1, 2)
	g.set_cell(3, 2, 4, PulseGame.PRISM)  # joins the two colour-2 stones next to it
	g.set_cell(0, 6, 1)
	var ev := []
	g._resolve(ev)
	t.check(
		g.get_cell(3, 0) == -1 and g.get_cell(3, 2) == -1,
		"prism takes the colour that makes a group and pops with it"
	)
	t.check(g.score == 30, "prism group scores like a normal group of 3 (got %d)" % g.score)
	t.check(g.cleared_by_color[2] == 3, "prism counts for the colour it adopted")
	var recolored := false
	for e in ev:
		if e["type"] == "recolor" and e.get("prism", false):
			recolored = true
	t.check(recolored, "prism emits a recolor event so the UI can show it")
	var alone := blank()
	alone.set_cell(3, 2, 4, PulseGame.PRISM)
	alone.set_cell(3, 3, 1)
	alone.set_cell(3, 4, 0)
	alone._resolve([])
	t.check(alone.get_cell(3, 2) == 4, "prism without a possible group keeps its colour")
	var best := blank()
	for c in [0, 1, 2]:
		best.set_cell(1, c, 3)
	best.set_cell(2, 0, 3)  # blue group of 4 above-left
	best.set_cell(2, 2, 0)
	best.set_cell(3, 2, 0)
	best.set_cell(2, 1, 5, PulseGame.PRISM)
	best.set_cell(6, 6, 1)
	best._resolve([])
	t.check(best.get_cell(2, 1) == -1, "prism is consumed when a group forms")
	t.check(best.cleared_by_color[3] >= 5, "prism picks the colour with the larger group")
	var spawn := PulseGame.new()
	spawn.setup(
		3,
		{
			"special_rate": 100,
			"special_after": 0,
			"special_weights": [0, 0, 0, 0, 0],
			"special_weights2": [1, 0, 0, 0, 0]
		}
	)
	var ok := true
	for i in 20:
		var mv := spawn.valid_pulses()
		if mv.is_empty():
			break
		var before := spawn.stone_count()
		spawn.apply_pulse(mv[0].x, mv[0].y)
		ok = ok and spawn.score >= 0 and before >= 0
	t.check(ok, "prism-only spawning runs without errors")


func _nova(t: Object) -> void:
	print("[nova]")
	var g := blank()
	for c in 3:
		g.set_cell(3, c + 1, 0)
	g.set_cell(3, 2, 0, PulseGame.NOVA)
	g.set_cell(3, 4, 1)  # distance 2 from nova: inside the diamond
	g.set_cell(1, 2, 2)  # distance 2: inside
	g.set_cell(1, 3, 3)  # manhattan distance 3: outside
	g.set_cell(0, 6, 4)
	g._resolve([])
	t.check(
		g.get_cell(3, 4) == -1 or g.cleared_by_color[1] == 1, "nova clears stones two cells away"
	)
	t.check(g.cleared_by_color[2] == 1, "nova clears the stone two cells above")
	t.check(g.cleared_by_color[3] == 0, "nova diamond does not reach manhattan distance 3")
	t.check(g.specials_triggered == 1, "nova counted once")
	var wide := blank({"nova_radius": 3})
	for c in 3:
		wide.set_cell(3, c + 1, 0)
	wide.set_cell(3, 2, 0, PulseGame.NOVA)
	wide.set_cell(1, 3, 3)
	wide.set_cell(0, 6, 4)
	wide._resolve([])
	t.check(wide.cleared_by_color[3] == 1, "nova_radius is configurable")


func _time_stone(t: Object) -> void:
	print("[time stone]")
	var g := blank()
	for c in 3:
		g.set_cell(3, c + 1, 0)
	g.set_cell(3, 2, 0, PulseGame.TIME)
	g.set_cell(0, 6, 1)
	var before := g.pulses_left
	var ev := []
	g._resolve(ev)
	t.check(g.pulses_left == before + 1, "time stone refunds one pulse")
	t.check(
		is_equal_approx(g.time_earned, PulseGame.TIME_SECONDS),
		"time stone records seconds for Time Attack"
	)
	var live := PulseGame.new()
	live.setup(1, {"fill": 0, "spawn": 0, "special_rate": 0, "pulses": 5})
	for c in 3:
		live.set_cell(3, c + 2, 0)
	live.set_cell(3, 3, 0, PulseGame.TIME)
	live.set_cell(3, 0, 1)
	live.set_cell(6, 6, 2)
	var res := live.apply_pulse(3, 1)
	var found := false
	for e in res["events"]:
		if e["type"] == "time":
			found = float(e["seconds"]) > 0.0
	t.check(res["valid"] and found, "apply_pulse reports a time event")
	t.check(
		float(res["summary"]["seconds"]) == PulseGame.TIME_SECONDS, "summary carries the seconds"
	)


func _freeze(t: Object) -> void:
	print("[freeze]")
	var g := PulseGame.new()
	g.setup(9, {"fill": 0, "spawn": 3, "special_rate": 0})
	for c in 3:
		g.set_cell(3, c + 2, 0)
	g.set_cell(3, 3, 0, PulseGame.FREEZE)
	g.set_cell(0, 0, 1)
	g.set_cell(6, 6, 2)
	g.set_cell(0, 6, 3)
	var stones_before := g.stone_count()
	var res := g.apply_pulse(3, 1)
	t.check(res["valid"], "freeze test pulse is valid")
	t.check(g.freeze_charges == 0, "freeze charge is spent by the spawn it skips")
	t.check(res["summary"]["frozen"], "summary marks the frozen spawn")
	t.check(
		g.stone_count() == stones_before - 3,
		"no stones spawned after a freeze pop (%d -> %d)" % [stones_before, g.stone_count()]
	)
	var empty := PulseGame.new()
	empty.setup(9, {"fill": 0, "spawn": 3, "special_rate": 0})
	for c in 3:
		empty.set_cell(3, c + 2, 0)
	empty.set_cell(3, 3, 0, PulseGame.FREEZE)
	var r2 := empty.apply_pulse(3, 1)
	t.check(
		r2["valid"] and empty.stone_count() > 0,
		"freeze never leaves an empty board (stones: %d)" % empty.stone_count()
	)
	t.check(empty.freeze_charges == 1, "an unused freeze charge is kept")
	var capped := blank()
	capped.freeze_charges = 5
	var d := capped.to_dict()
	var back := PulseGame.new()
	t.check(
		(
			back.from_dict(JSON.parse_string(JSON.stringify(d)))
			and back.freeze_charges == PulseGame.MAX_FREEZE_CHARGES
		),
		"freeze charges are clamped when loading"
	)


func _gravity(t: Object) -> void:
	print("[gravity]")
	var g := blank()
	for c in 3:
		g.set_cell(3, c, 0)
	g.set_cell(3, 1, 0, PulseGame.GRAVITY)
	g.set_cell(3, 3, 2)  # two cells from the gravity stone
	g.set_cell(0, 6, 1)
	g.set_cell(6, 6, 4)
	g._resolve([])
	t.check(
		g.get_cell(3, 3) == -1 and g.get_cell(3, 1) == 2,
		"gravity pulls a stone two cells away onto its cell (%d at col 1)" % g.get_cell(3, 1)
	)
	var far := blank()
	for c in 3:
		far.set_cell(3, c, 0)
	far.set_cell(3, 1, 0, PulseGame.GRAVITY)
	far.set_cell(3, 6, 2)
	far.set_cell(6, 6, 4)
	far._resolve([])
	t.check(far.get_cell(3, 6) == 2, "gravity does not reach stones beyond its range")


func _new_specials_spawn(t: Object) -> void:
	print("[new specials spawn]")
	var seen := {}
	for s in 60:
		var g := PulseGame.new()
		g.setup(s, GameModes.config("classic").merged({"special_rate": 100, "special_after": 0}))
		for i in 8:
			var mv := g.valid_pulses()
			if mv.is_empty():
				break
			g.apply_pulse(mv[0].x, mv[0].y)
		for k in g.special:
			if k != 0:
				seen[k] = true
	for k in [
		PulseGame.PRISM,
		PulseGame.NOVA,
		PulseGame.TIME,
		PulseGame.FREEZE,
		PulseGame.GRAVITY,
		PulseGame.BOMB,
		PulseGame.MAGNET
	]:
		t.check(seen.has(k), "special kind %d appears in play with the classic mode weights" % k)
	var legacy := PulseGame.new()
	legacy.setup(4, {"special_rate": 100, "special_after": 0})
	var any_new := false
	for i in 10:
		var mv := legacy.valid_pulses()
		if mv.is_empty():
			break
		legacy.apply_pulse(mv[0].x, mv[0].y)
		for k in legacy.special:
			if k >= PulseGame.PRISM:
				any_new = true
	(
		t
		. check(
			not any_new,
			"a config without special_weights2 never spawns the new stones (challenges keep their rules)"
		)
	)


func _sanitize_config(t: Object) -> void:
	print("[config sanitising]")
	var bad := {
		"range": "far",
		"pulses": -5,
		"spawn": 9999,
		"colors": 99,
		"fill": 1e12,
		"ramp": "yes",
		"special_weights": "x",
		"special_weights2": [1, 2],
		"bomb_radius": [],
		"undo": null,
		"unknown": 1,
		"special_rate": NAN
	}
	var c := PulseGame.sanitize_config(bad)
	t.check(
		(
			int(c["range"]) == 4
			and int(c["pulses"]) == 1
			and int(c["spawn"]) == 8
			and int(c["colors"]) == 6
		),
		"bad config values are clamped or defaulted"
	)
	t.check(int(c["fill"]) == 40 and c["ramp"] == false, "fill clamped, non-bool flag ignored")
	t.check(
		c["special_weights"] == PulseGame.default_config()["special_weights"],
		"malformed weights fall back to default"
	)
	t.check(not c.has("unknown"), "unknown keys are dropped")
	t.check(
		int(c["special_rate"]) == PulseGame.default_config()["special_rate"],
		"NaN falls back to default"
	)
	t.check(
		PulseGame.sanitize_config("garbage") == PulseGame.default_config(),
		"non-dictionary config gives defaults"
	)
	var g := PulseGame.new()
	g.setup(1, bad)
	t.check(g.stone_count() > 0 and g.stone_count() <= 49, "setup works with a hostile config")


func _state_validation(t: Object) -> void:
	print("[state validation]")
	var base := PulseGame.new()
	base.setup(11, {})
	base.apply_pulse(base.valid_pulses()[0].x, base.valid_pulses()[0].y)
	var good: Variant = JSON.parse_string(JSON.stringify(base.to_dict()))
	var probe := PulseGame.new()
	t.check(probe.from_dict(good), "a valid state loads")
	var cases := {
		"tap_log is a huge number": {"tap_log": 9223372036854775807},
		"tap_log has bad entries": {"tap_log": [1, "x"]},
		"tap_log entry out of range": {"tap_log": [49]},
		"score is an array": {"score": []},
		"score is a string": {"score": "abc"},
		"rng is a number": {"rng": 5},
		"rng is text": {"rng": "abc"},
		"grid value out of range": {"grid": _grid_with(base, 12)},
		"grid has a string": {"grid": _grid_with(base, "x")},
		"special out of range": {"special": _special_with(base, 99)},
		"cfg is an array": {"cfg": []},
		"game_over is a string": {"game_over": "yes"},
		"over_reason is an array": {"over_reason": []},
		"future rules version": {"rules": 99},
	}
	for label in cases:
		var d: Dictionary = good.duplicate(true)
		for k in cases[label]:
			d[k] = cases[label][k]
		var g := PulseGame.new()
		var snapshot := g.to_dict()
		var accepted := g.from_dict(d)
		if (
			label
			in [
				"score is an array",
				"score is a string",
				"game_over is a string",
				"over_reason is an array"
			]
		):
			t.check(not accepted or g.score >= 0, "tolerated field: %s" % label)
			t.check(
				g.over_reason in ["", "out_of_pulses", "stuck"],
				"over_reason is always a known value (%s)" % label
			)
		else:
			t.check(not accepted, "rejected: %s" % label)
			t.check(
				g.to_dict()["grid"] == snapshot["grid"],
				"a rejected state leaves the game untouched (%s)" % label
			)
	var hostile: Dictionary = good.duplicate(true)
	hostile["cfg"] = {"range": 1e18, "spawn": -4, "colors": "a", "fill": [], "pulses": 1e300}
	var g2 := PulseGame.new()
	t.check(g2.from_dict(hostile), "a hostile cfg is sanitised instead of crashing")
	var guard := 0
	while not g2.game_over and guard < 40 and not g2.valid_pulses().is_empty():
		var m := g2.valid_pulses()[0]
		g2.apply_pulse(m.x, m.y)
		guard += 1
	t.check(guard > 0, "game continues after loading a hostile cfg")


func _grid_with(g: PulseGame, value: Variant) -> Array:
	var a := Array(g.grid)
	a[3] = value
	return a


func _special_with(g: PulseGame, value: Variant) -> Array:
	var a := Array(g.special)
	a[3] = value
	return a


## Randomly damages saved game states. Every outcome must be a clean accept or reject, never a hang or crash.
func _state_fuzz(t: Object) -> void:
	print("[state fuzz]")
	var r := RandomNumberGenerator.new()
	r.seed = 4242
	var accepted := 0
	var rejected := 0
	var survived := true
	for i in 300:
		var g := PulseGame.new()
		g.setup(i, {})
		g.apply_pulse(g.valid_pulses()[0].x, g.valid_pulses()[0].y)
		var d: Dictionary = JSON.parse_string(JSON.stringify(g.to_dict()))
		var keys := d.keys()
		var k: String = keys[r.randi() % keys.size()]
		var picks: Array = [null, [], {}, "x", -1, 1e30, true, [1, 2], 9223372036854775807]
		d[k] = picks[r.randi() % picks.size()]
		var g2 := PulseGame.new()
		if g2.from_dict(d):
			accepted += 1
			var guard := 0
			while not g2.game_over and guard < 10:
				var mv := g2.valid_pulses()
				if mv.is_empty():
					break
				g2.apply_pulse(mv[0].x, mv[0].y)
				guard += 1
			survived = survived and g2.score >= 0 and g2.stone_count() <= 49
		else:
			rejected += 1
	t.check(
		survived and accepted + rejected == 300,
		"300 damaged states: %d accepted, %d rejected, all handled" % [accepted, rejected]
	)


func _summary_and_stats(t: Object) -> void:
	print("[summary and stats]")
	var g := PulseGame.new()
	g.setup(21, {"fill": 0, "spawn": 0, "special_rate": 0})
	for c in 2:
		g.set_cell(3, c + 3, 0)
	g.set_cell(3, 0, 0)
	g.set_cell(6, 6, 1)
	var res := g.apply_pulse(3, 1)
	t.check(
		res["valid"] and int(res["summary"]["groups"]) == 1 and int(res["summary"]["stones"]) == 3,
		"summary counts groups and stones"
	)
	t.check(
		int(res["summary"]["points"]) == int(res["gained"]),
		"summary points equal gained points (%d vs %d)" % [res["summary"]["points"], res["gained"]]
	)
	t.check(
		g.best_pulse == int(res["gained"]) and g.chain_hist[1] == 1,
		"best pulse and chain histogram updated"
	)
	var u := PulseGame.new()
	u.setup(5, {})
	var m := u.valid_pulses()[0]
	u.apply_pulse(m.x, m.y)
	var snap := u.to_dict()
	var restored := PulseGame.new()
	var loaded := restored.from_dict(JSON.parse_string(JSON.stringify(snap)))
	t.check(
		loaded and restored.chain_hist == u.chain_hist and restored.best_pulse == u.best_pulse,
		"stats survive serialisation"
	)
	u.undo()
	t.check(u.tap_log.size() == 2 and u.tap_log[1] == -1, "undo is logged")


func _modes(t: Object) -> void:
	print("[modes]")
	for mode in ["classic", "daily", "time_attack", "endless", "zen", "survival"]:
		var cfg := GameModes.config(mode)
		var clean := PulseGame.sanitize_config(cfg)
		t.check(
			clean["special_weights2"] == PulseGame.NEW_SPECIAL_WEIGHTS,
			"%s uses the new special stones" % mode
		)
		var g := PulseBots.play_random(77, cfg, 400)
		t.check(g.game_over or g.pulses_used >= 400, "%s plays through" % mode)
		var replay := PulseGame.replay(77, cfg, g.tap_log)
		t.check(
			replay.score == g.score and replay.grid == g.grid, "%s replay reproduces the run" % mode
		)
	var zen := PulseBots.play_random(5, GameModes.config("zen"), 150)
	t.check(zen.undo_charges >= 1 and not zen.cfg["bonus"], "zen: generous undo, no pulse bonus")
	var surv := PulseGame.new()
	surv.setup(5, GameModes.config("survival"))
	var endless := PulseGame.new()
	endless.setup(5, GameModes.config("endless"))
	surv.pulses_used = 12
	endless.pulses_used = 12
	t.check(
		surv._color_count() > endless._color_count(),
		(
			"survival ramps faster than endless (%d vs %d colours)"
			% [surv._color_count(), endless._color_count()]
		)
	)
	t.check(surv.undo_charges == 0 and surv.pulses_left == 8, "survival: no undo, 8 pulses")
	t.check(
		GameModes.seed_for("daily", 100) == SaveStore.daily_seed(100),
		"daily seed comes from the shared helper"
	)


func _bosses(t: Object) -> void:
	print("[bosses]")
	for n in range(1, Bosses.COUNT + 1):
		var lv := Bosses.get_level(n)
		var g := PulseGame.new()
		g.setup(int(lv["seed"]), lv["cfg"])
		t.check(
			g.stone_count() > 0 and g.find_groups().is_empty(),
			"boss %d starts with a valid board" % n
		)
		var sol: Array = BossSolutions.SOLUTIONS.get(n, [])
		t.check(not sol.is_empty(), "boss %d has a stored reference solution" % n)
		if not sol.is_empty():
			var replay := PulseGame.replay(int(lv["seed"]), lv["cfg"], sol)
			t.check(Bosses.goal_met(lv, replay), "boss %d reference solution reaches the goal" % n)
			t.check(
				sol.size() <= int(lv["cfg"].get("pulses", 14)),
				"boss %d solution fits the pulse budget" % n
			)
	t.check(int(Bosses.get_level(1)["cfg"]["range"]) == 2, "boss 1 shortens the pulse range")


## Many random games across the modes that use the new stones. Checks invariants and exact replay.
func _mode_simulation(t: Object) -> void:
	var total := int(
		(
			OS.get_environment("PULSE_SIM2_GAMES")
			if OS.get_environment("PULSE_SIM2_GAMES") != ""
			else "1200"
		)
	)
	print("[mode simulation: %d games over 6 modes]" % total)
	var modes := ["classic", "time_attack", "endless", "zen", "survival", "daily"]
	var bad := 0
	var diverged := 0
	var unended := 0
	var invalid_moves := 0
	var by_kind := {}
	for i in total:
		var mode: String = modes[i % modes.size()]
		var seed_value := i * 13 + 5
		var cfg := GameModes.config(mode)
		var g := PulseBots.play_random(seed_value, cfg, 300)
		if g.score < 0 or g.pulses_left < 0 or g.freeze_charges < 0 or g.stone_count() > 49:
			bad += 1
		for ci in PulseGame.CELLS:
			var v := g.grid[ci]
			var sp := g.special[ci]
			if v < -1 or v >= 6 or sp < 0 or sp > PulseGame.MAX_SPECIAL or (v == -1 and sp != 0):
				bad += 1
		if not g.find_groups().is_empty():
			bad += 1
		if not g.game_over and g.pulses_used < 300:
			unended += 1
		var replay := PulseGame.replay(seed_value, cfg, g.tap_log)
		if (
			replay.score != g.score
			or replay.grid != g.grid
			or replay.special != g.special
			or replay.pulses_left != g.pulses_left
		):
			diverged += 1
		var back := PulseGame.new()
		if (
			not back.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
			or back.grid != g.grid
		):
			bad += 1
		if g.valid_pulses().is_empty() != (g.over_reason == "stuck") and g.over_reason == "stuck":
			invalid_moves += 1
		for k in g.special:
			by_kind[k] = int(by_kind.get(k, 0)) + 1
	t.check(bad == 0, "mode simulation: no invalid state in %d games (%d bad)" % [total, bad])
	t.check(diverged == 0, "mode simulation: every replay is identical (%d diverged)" % diverged)
	t.check(unended == 0, "mode simulation: every game terminates (%d did not)" % unended)
	t.check(invalid_moves == 0, "mode simulation: stuck endings really have no move")


func _async_hint(t: Object) -> void:
	var game := PulseGame.new()
	game.setup(3)
	var hints := MoveHint.new()
	var expected := game.suggest()
	var state := game.rng.state
	hints.request(game)
	hints.request(game)
	var deadline := Time.get_ticks_msec() + 3000
	var result := MoveHint.NONE
	while hints.pending() and Time.get_ticks_msec() < deadline:
		result = hints.poll(game)
		OS.delay_msec(1)
	t.check(result == expected and not hints.pending(), "async hint matches visible-board search")
	t.check(hints.request(game) == expected and not hints.pending(), "same board hits hint cache")
	t.check(state == game.rng.state, "worker leaves RNG untouched")
	game.cfg["range"] = int(game.cfg["range"]) + 1
	hints.request(game)
	t.check(hints.pending(), "rule change invalidates cache")
	game.grid.fill(PulseGame.EMPTY)
	deadline = Time.get_ticks_msec() + 3000
	while hints.pending() and Time.get_ticks_msec() < deadline:
		result = hints.poll(game)
		OS.delay_msec(1)
	t.check(result == MoveHint.NONE and not hints.pending(), "discard stale hint")
	hints.shutdown()
