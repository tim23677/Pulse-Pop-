extends SceneTree
## Headless test runner:  godot --headless --path . -s tests/run_tests.gd
## Exit code 0 = all passed.

var passed := 0
var failed := 0
var failures: Array[String] = []


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		failures.append(label)
		print("  FAIL: ", label)


func empty_game(cfg: Dictionary = {}) -> PulseGame:
	var c := {"fill": 0, "spawn": 0}
	c.merge(cfg, true)
	var g := PulseGame.new()
	g.setup(1, c)
	return g


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	test_rng()
	test_slide_rules()
	test_invalid_pulse()
	test_clear_and_score()
	test_chain_and_echo()
	test_game_over()
	test_daily_seed()
	test_setup_no_groups()
	test_challenges()
	test_save_store()
	test_simulation_random(
		int(
			(
				OS.get_environment("PULSE_SIM_GAMES")
				if OS.get_environment("PULSE_SIM_GAMES") != ""
				else "10000"
			)
		)
	)
	SuiteSpecials.new().run(self)
	SuiteRules2.new().run(self)
	SuiteSave.new().run(self)
	SuiteRobust.new().run(self)
	SuiteLoc.new().run(self)
	SuiteCosmetics.new().run(self)
	SuiteTutorial.new().run(self)
	await SuiteServices.new().run(self)
	SuiteInterface.new().run(self)
	SuiteOnline.new().run(self)
	SuiteMerge.new().run(self)
	SuiteRelease.new().run(self)
	SuiteConsent.new().run(self)
	await SuitePaket5.new().run(self)
	SuiteChallenges.new().run(self)
	SuiteEvents.new().run(self)
	SuiteFeatures.new().run(self)
	test_greedy_bot_on_challenges()
	print("")
	print(
		(
			"Result: %d passed, %d failed (%.1fs)"
			% [passed, failed, (Time.get_ticks_msec() - t0) / 1000.0]
		)
	)
	quit(1 if failed > 0 else 0)


func test_rng() -> void:
	print("[rng]")
	var a := PulseRng.new(42)
	var b := PulseRng.new(42)
	var same := true
	for i in 100:
		if a.next_u31() != b.next_u31():
			same = false
	check(same, "same seed gives same sequence")
	check(PulseRng.new(1).next_u31() != PulseRng.new(2).next_u31(), "different seeds differ")
	var counts := [0, 0, 0, 0, 0, 0]
	var r := PulseRng.new(7)
	for i in 60000:
		counts[r.next_int(6)] += 1
	var ok := true
	for c in counts:
		if absf(float(c) - 10000.0) > 500.0:
			ok = false
	check(ok, "next_int(6) is evenly distributed (%s)" % [counts])
	var c1 := PulseRng.new(5)
	c1.next_u31()
	var c2 := c1.clone()
	check(c1.next_u31() == c2.next_u31(), "clone continues identically")


func test_slide_rules() -> void:
	print("[slide]")
	var g := empty_game()
	g.set_cell(3, 5, 0)
	g.set_cell(3, 6, 1)
	var res := g.apply_pulse(3, 3)
	check(res["valid"], "pulse is valid when stones can move")
	check(g.get_cell(3, 3) == 0 and g.get_cell(3, 4) == 1, "stones slide towards origin and stack")
	check(
		g.get_cell(3, 5) == PulseGame.EMPTY and g.get_cell(3, 6) == PulseGame.EMPTY,
		"vacated cells are empty"
	)
	# range limit: stone at distance 4 must not move with range 3
	var h := empty_game()
	h.set_cell(3, 0, 2)
	var r2 := h.apply_pulse(3, 5)
	check(not r2["valid"], "stone outside range (distance 5, range 4) is not affected")
	check(h.get_cell(3, 0) == 2, "out of range stone unchanged")
	# occupied origin blocks stones
	var k := empty_game()
	k.set_cell(3, 3, 0)
	k.set_cell(3, 4, 1)
	check(not k.would_move(3, 3), "adjacent stack to occupied origin does not move")
	# four-way pull
	var m := empty_game()
	m.set_cell(0, 3, 0)
	m.set_cell(3, 6, 1)
	m.set_cell(6, 3, 2)
	m.set_cell(3, 0, 3)
	var r3 := m.apply_pulse(3, 3)
	var moves := 0
	for e in r3["events"]:
		if e["type"] == "move":
			moves += 1
	check(moves == 4, "all four rays move a stone (got %d)" % moves)
	check(m.get_cell(3, 3) == 0, "first ray (up) fills the empty origin")
	check(m.stone_count() == 4, "no stone lost or created by sliding")
	check(
		m.get_cell(3, 4) == 1 and m.get_cell(4, 3) == 2 and m.get_cell(3, 2) == 3,
		"other rays stack next to the origin stone"
	)


func test_invalid_pulse() -> void:
	print("[invalid pulse]")
	var g := empty_game()
	g.set_cell(0, 0, 0)
	var before := g.pulses_left
	var res := g.apply_pulse(6, 6)
	check(not res["valid"], "pulse with nothing to move is invalid")
	check(g.pulses_left == before, "invalid pulse costs no pulse")
	check(
		not g.apply_pulse(-1, 0)["valid"] and not g.apply_pulse(0, 9)["valid"],
		"out of bounds is invalid"
	)


func test_clear_and_score() -> void:
	print("[clear + score]")
	var g := empty_game()
	g.set_cell(2, 3, 0)
	g.set_cell(3, 5, 0)
	g.set_cell(3, 6, 0)
	var res := g.apply_pulse(3, 3)
	check(res["valid"], "clearing pulse valid")
	check(
		g.score == 30 + PulseGame.PERFECT_BONUS,
		"group of 3 scores 30 plus 500 perfect-clear bonus (got %d)" % g.score
	)
	check(g.total_cleared == 3 and g.groups_cleared == 1, "clear counters")
	check(g.cleared_by_color[0] == 3, "per-colour counter")
	check(g.stone_count() == 0, "board empty after clearing everything")
	check(
		g.perfect_clears == 1 and res["gained"] == 30 + PulseGame.PERFECT_BONUS,
		"perfect clear bonus applied once"
	)
	check(g.pulses_left == 13, "one pulse used")
	# group of 5 scores 10*5*3
	var h := empty_game()
	for c in 5:
		h.set_cell(3, c, 1)
	h.set_cell(2, 5, 1)  # will not matter
	h.set_cell(2, 5, PulseGame.EMPTY)
	var groups := h.find_groups()
	check(groups.size() == 1 and groups[0].size() == 5, "row of five is one group")
	h._resolve([])
	check(h.score == 150, "group of 5 scores 150 (got %d)" % h.score)


func test_chain_and_echo() -> void:
	print("[chain + echo]")
	# After clearing the row of three, the echo pulls the blue stone into the hole and
	# together with two others it forms a second group -> chain of 2, multiplier 2.
	var g := empty_game()
	g.set_cell(3, 1, 0)
	g.set_cell(3, 2, 0)
	g.set_cell(3, 3, 0)
	g.set_cell(4, 2, 1)
	g.set_cell(5, 2, 1)
	g.set_cell(6, 6, 1)
	# make the resolve itself run: three red in a row clear, echo pulls (4,2) up into (3,2)
	var events: Array = []
	var chain := g._resolve(events)
	check(chain >= 1, "first round cleared")
	check(g.score >= 30, "score counted")
	var echo_moves := 0
	for e in events:
		if e["type"] == "move" and e["echo"]:
			echo_moves += 1
	check(echo_moves >= 1, "echo moved at least one stone into a cleared cell")
	# Constructed 2-chain: red trio clears; echo pulls blue (3,4) left into (3,3); blue trio forms vertically
	var h := empty_game()
	h.set_cell(3, 1, 0)
	h.set_cell(3, 2, 0)
	h.set_cell(3, 3, 0)
	h.set_cell(3, 4, 1)  # pulled into (3,3) by echo from (3,3)
	h.set_cell(2, 3, 1)
	h.set_cell(4, 3, 1)
	var ev: Array = []
	# (2,3),(4,3) neighbours are pulled too; the final blue stones end up adjacent
	var ch := h._resolve(ev)
	check(ch == 2, "constructed two-step chain gives chain length 2 (got %d)" % ch)
	# round 1: 30 points; round 2 (blue, 3 stones): 30 * 2 = 60
	check(h.score == 90, "chain multiplier applies to second round (score %d)" % h.score)
	check(h.best_chain == 2, "best chain recorded")
	check(h.pulses_left == int(h.cfg["pulses"]) + 1, "chain of 2 refunds one pulse")
	var found_bonus := false
	for e in ev:
		if e["type"] == "bonus":
			found_bonus = true
	check(found_bonus, "bonus event emitted")


func test_game_over() -> void:
	print("[game over]")
	var g := empty_game({"pulses": 1})
	g.set_cell(0, 6, 0)
	g.set_cell(6, 0, 1)
	var res := g.apply_pulse(0, 3)
	check(
		res["valid"] and g.game_over and g.over_reason == "out_of_pulses",
		"game ends when pulses run out"
	)
	check(not g.apply_pulse(0, 3)["valid"], "no pulses after game over")
	# full board: stuck
	var f := empty_game({"pulses": 50})
	for i in PulseGame.CELLS:
		f.grid[i] = (i % 7 + (i / 7) * 2) % 6
	check(f.valid_pulses().is_empty(), "full board has no valid pulse")
	check(f.stone_count() == 49, "full board has 49 stones")


func test_daily_seed() -> void:
	print("[daily seed]")
	var first_seed := SaveStore.daily_seed(20000)
	var second_seed := SaveStore.daily_seed(20000)
	check(first_seed == second_seed, "same day same seed")
	check(
		SaveStore.daily_seed(20000) != SaveStore.daily_seed(20001), "different day different seed"
	)
	var a := PulseGame.new()
	a.setup(SaveStore.daily_seed(20000))
	var b := PulseGame.new()
	b.setup(SaveStore.daily_seed(20000))
	check(a.grid == b.grid, "daily board is identical for identical seed")
	var moves := a.valid_pulses()
	var m: Vector2i = moves[0]
	a.apply_pulse(m.x, m.y)
	b.apply_pulse(m.x, m.y)
	check(a.grid == b.grid and a.score == b.score, "identical play gives identical result")


func test_setup_no_groups() -> void:
	print("[setup]")
	var bad := 0
	var wrong_count := 0
	for s in 500:
		var g := PulseGame.new()
		g.setup(s)
		if not g.find_groups().is_empty():
			bad += 1
		if g.stone_count() != 26:
			wrong_count += 1
	check(bad == 0, "starting boards never contain a ready-made group (%d bad)" % bad)
	check(wrong_count == 0, "starting boards have the configured stone count")


func test_challenges() -> void:
	print("[challenges]")
	var list := Challenges.all()
	check(list.size() >= 50, "at least 50 challenges")
	var ids := {}
	for c in list:
		ids[c["id"]] = true
		check(Challenges.describe(c) != "", "challenge %d has a description" % c["id"])
	check(ids.size() == list.size(), "challenge ids unique")


func test_save_store() -> void:
	print("[save]")
	var s := SaveStore.new()
	s.path = "user://test_main_save.dat"
	s.legacy_path = "user://test_main_legacy.json"
	for suffix in ["", ".bak", ".tmp", ".corrupt", ".future"]:
		DirAccess.remove_absolute(s.path + suffix)
	s.load_data()
	check(s.level() == 1, "new profile is level 1")
	var sum := s.record_run(
		{
			"mode": "classic",
			"score": 1200,
			"pulses": 12,
			"cleared": 40,
			"chain": 3,
			"duration": 90.0,
			"perfect": 0
		}
	)
	check(sum["new_best"], "first score is a new best")
	check(int(s.data["highscores"]["classic"]) == 1200, "highscore stored")
	check(
		s.data["achievements"].has("first_pulse") and s.data["achievements"].has("score_1k"),
		"achievements unlocked"
	)
	check(sum["xp"] > 0 and int(s.data["xp"]) > 0, "xp granted")
	s.save()
	var s2 := SaveStore.new()
	s2.path = s.path
	s2.load_data()
	check(
		int(s2.data["highscores"]["classic"]) == 1200 and int(s2.data["stats"]["rounds"]) == 1,
		"data survives restart (reload)"
	)
	var day := 20000
	s2.record_run(
		{
			"mode": "daily",
			"score": 100,
			"pulses": 5,
			"cleared": 6,
			"chain": 1,
			"duration": 20.0,
			"day": day
		}
	)
	s2.record_run(
		{
			"mode": "daily",
			"score": 150,
			"pulses": 5,
			"cleared": 6,
			"chain": 1,
			"duration": 20.0,
			"day": day + 1
		}
	)
	check(int(s2.data["stats"]["daily_streak"]) == 2, "daily streak counts consecutive days")
	s2.record_run(
		{
			"mode": "daily",
			"score": 150,
			"pulses": 5,
			"cleared": 6,
			"chain": 1,
			"duration": 20.0,
			"day": day + 5
		}
	)
	check(int(s2.data["stats"]["daily_streak"]) == 1, "daily streak resets after a gap")
	check(int(s2.data["stats"]["best_streak"]) == 2, "best streak kept")
	s2.record_run(
		{
			"mode": "challenge",
			"challenge": 1,
			"won": true,
			"stars": 2,
			"score": 300,
			"pulses": 5,
			"cleared": 6,
			"chain": 1,
			"duration": 20.0
		}
	)
	check(
		int(s2.data["challenges"]["1"]) == 2 and int(s2.data["stats"]["challenges_won"]) == 1,
		"challenge stars stored"
	)
	check(
		(
			SaveStore.level_for_xp(0) == 1
			and SaveStore.level_for_xp(100) == 2
			and SaveStore.level_for_xp(400) == 3
		),
		"level curve"
	)
	var corrupt := FileAccess.open(s.path, FileAccess.WRITE)
	corrupt.store_string("{ not json")
	corrupt.close()
	s2.load_data()
	check(s2.last_load_result == "backup", "corrupt main file is recovered from the backup")
	var bak := FileAccess.open(s.path + ".bak", FileAccess.WRITE)
	bak.store_string("also broken")
	bak.close()
	s2.load_data()
	check(
		int(s2.data["stats"]["rounds"]) == 0,
		"corrupt save and backup fall back to defaults without crashing"
	)
	DirAccess.remove_absolute(s.path)
	s.free()
	s2.free()


func test_simulation_random(games: int) -> void:
	print("[simulation: %d random games]" % games)
	var invalid_state := 0
	var leftover_groups := 0
	var neg_score := 0
	var never_ended := 0
	var total_score := 0
	var scores: Array[int] = []
	var chains := [0, 0, 0, 0, 0, 0, 0, 0]
	var total_pulses := 0
	var stuck := 0
	for s in games:
		var g := PulseBots.play_random(s * 7 + 3)
		for v in g.grid:
			if v < -1 or v >= 6:
				invalid_state += 1
		for ci in PulseGame.CELLS:
			if g.grid[ci] == PulseGame.EMPTY and g.special[ci] != PulseGame.NONE:
				invalid_state += 1
		var roundtrip := PulseGame.new()
		if (
			not roundtrip.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
			or roundtrip.grid != g.grid
			or roundtrip.score != g.score
		):
			invalid_state += 1
		if not g.find_groups().is_empty():
			leftover_groups += 1
		if g.score < 0:
			neg_score += 1
		if not g.game_over:
			never_ended += 1
		if g.over_reason == "stuck":
			stuck += 1
		total_score += g.score
		scores.append(g.score)
		chains[mini(g.best_chain, 7)] += 1
		total_pulses += g.pulses_used
	scores.sort()
	check(invalid_state == 0, "no invalid cell values in any game")
	check(leftover_groups == 0, "no unresolved groups left on any finished board")
	check(neg_score == 0, "no negative scores")
	check(never_ended == 0, "every game terminates")
	var any_chain := games - int(chains[0]) - int(chains[1])
	check(any_chain > 0, "chain reactions occur in random play")
	print(
		(
			"  avg score %.0f, median %d, p90 %d, avg pulses %.1f, stuck endings %d"
			% [
				float(total_score) / games,
				scores[games / 2],
				scores[int(games * 0.9)],
				float(total_pulses) / games,
				stuck
			]
		)
	)
	print("  best chain histogram (0..7+): %s" % [chains])


func test_greedy_bot_on_challenges() -> void:
	print("[greedy bot vs. challenges]")
	var wins := 0
	var report := ""
	for level in Challenges.all():
		var lv: Dictionary = level
		var stop := func(game: PulseGame) -> bool: return Challenges.goal_met(lv, game)
		var g := PulseBots.play_greedy(lv["seed"], lv["cfg"], stop)
		var won := Challenges.goal_met(lv, g)
		if won:
			wins += 1
		else:
			report += " %d" % lv["id"]
	print(
		(
			"  greedy bot completes %d / %d challenges; not completed:%s"
			% [wins, Challenges.COUNT, report]
		)
	)
	check(wins >= 30, "challenges are winnable (greedy bot wins at least 30 of 50)")
	check(wins <= 49, "challenges are not trivial (bot does not win all)")
