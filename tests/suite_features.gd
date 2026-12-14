class_name SuiteFeatures
extends RefCounted
## Chain preview, special stone sounds, combo mastery, seasonal events, trophies and the season tracks.

const TMP := "user://test_features.dat"


static func day(date: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(date) / 86400)


func run(t: Object) -> void:
	print("[features]")
	_chain_preview(t)
	_special_sounds(t)
	_mastery(t)
	_seasonal(t)
	_trophies(t)
	_season_tracks(t)
	for suffix in ["", ".bak", ".tmp", ".corrupt", ".future"]:
		DirAccess.remove_absolute(TMP + suffix)


func _store() -> SaveStore:
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(TMP + suffix)
	var s := SaveStore.new()
	s.path = TMP
	s.legacy_path = TMP + ".none"
	s.load_data()
	return s


## The preview must report exactly what the pulse does before new stones arrive.
func _chain_preview(t: Object) -> void:
	_perfect_preview(t)
	_season_merge(t)
	var checked := 0
	var wrong := 0
	var chains := 0
	for seed_value in 60:
		var g := PulseGame.new()
		g.setup(seed_value + 1, {"special_rate": 20, "special_after": 0, "spawn": 0})
		var moves := g.valid_pulses()
		for i in mini(6, moves.size()):
			var m: Vector2i = moves[i * moves.size() / mini(6, moves.size())]
			var before := g.to_dict()
			var shown := PulsePreview.chain(g, m.x, m.y)
			if g.to_dict() != before:
				wrong += 1
			var real := g.clone()
			var res := real.apply_pulse(m.x, m.y)
			var depth := 0
			var first_phase: Array = []
			for e in res["events"]:
				if String(e["type"]) == "spawn":
					break
				first_phase.append(e)
				if String(e["type"]) == "clear":
					depth = maxi(depth, int(e["chain"]))
			checked += 1
			chains += 1 if depth > 1 else 0
			if depth != int(shown["chain"]) or (shown["steps"] as Array).size() != depth:
				wrong += 1
	t.check(checked > 100 and wrong == 0, "chain preview matches the real pulse (%d wrong of %d)" % [wrong, checked])
	t.check(chains > 0, "the preview check covered real chains")
	var empty := PulseGame.new()
	empty.setup(1, {"fill": 0, "spawn": 0})
	t.check(int(PulsePreview.chain(empty, 3, 3)["chain"]) == 0, "no preview for a pulse that moves nothing")


func _special_sounds(t: Object) -> void:
	# the runner has no autoloads at compile time, so the sound manager is loaded and built by hand
	var sfx: Node = load("res://scripts/systems/audio_manager.gd").new()
	sfx._build_bank()
	var names: Dictionary = sfx.SPECIAL_SOUNDS
	var seen: Dictionary = {}
	for kind in names:
		var sound := String(names[kind])
		t.check(sfx._bank.has(sound), "special %d has a sound in the bank (%s)" % [kind, sound])
		seen[sound] = true
	t.check(names.size() == 11 and seen.size() == 11, "all eleven special stones sound different")
	sfx.free()


func _mastery(t: Object) -> void:
	var s := _store()
	var coins := int(s.data["inventory"]["coins"])
	var reached := Mastery.record(s.data, [0, 9, 4, 2, 0, 0, 0])
	t.check(Mastery.points(s.data["chain_counts"]) == 10, "chains of two and three give 1 and 3 points")
	t.check(reached == ["Spark"] and int(s.data["inventory"]["coins"]) == coins + 30, "first rank pays once")
	t.check(Mastery.record(s.data, [0, 1, 0, 0, 0, 0, 0]).is_empty(), "single pops give no mastery")
	t.check(int(s.data["inventory"]["coins"]) == coins + 30, "no second payment")
	s.save()
	var again := SaveStore.new()
	again.path = TMP
	again.load_data()
	t.check(Mastery.points(again.data["chain_counts"]) == 10 and int(again.data["mastery_paid"]) == 1, "mastery is saved")
	var other := again.data.duplicate(true)
	other["chain_counts"] = {"2": 2, "6": 1}
	other["mastery_paid"] = 1
	var merged := SaveMerge.merge(again.data, other)
	t.check(int(merged["chain_counts"]["2"]) == 4 and int(merged["chain_counts"]["6"]) == 1, "cloud merge keeps the best counts")
	s.free()
	again.free()


func _seasonal(t: Object) -> void:
	t.check(Events.seasonal_index(day("2026-12-14")) == 0, "winter event in December")
	t.check(Events.seasonal_index(day("2027-01-06")) == 0, "winter event until January 6")
	t.check(Events.seasonal_index(day("2027-01-07")) == -1, "winter event ends")
	t.check("seasonal" in Events.active_kinds(day("2026-12-14")), "seasonal event listed in season")
	t.check(not ("seasonal" in Events.active_kinds(day("2026-09-04"))), "seasonal event hidden out of season")
	t.check(
		Events.period("seasonal", day("2026-12-31")) == Events.period("seasonal", day("2027-01-02")),
		"a winter keeps one id across new year"
	)
	for date in ["2026-12-14", "2027-03-25", "2027-07-01", "2026-10-20"]:
		var level := Events.current("seasonal", day(date))
		var goal := func(g: PulseGame) -> bool: return Challenges.goal_met(level, g)
		var progress := func(g: PulseGame) -> float: return float(Challenges.progress(level, g))
		var found := PulseBots.search(int(level["seed"]), level["cfg"], goal, progress, 40)
		t.check(not found.is_empty(), "%s can be won" % level["name"])
	var s := _store()
	var today := day("2026-12-14")
	var winter := Events.current("seasonal", today)
	var run := {
		"mode": "event", "event": winter["id"], "event_kind": "seasonal", "score": 700, "pulses": 9,
		"cleared": 30, "chain": 2, "duration": 60.0, "won": true, "stars": 1, "today": today
	}
	var got := s.record_run(run)
	t.check(got["items"] == ["event_winter"] and Inventory.owns(s.data, "event_winter"), "winning gives the season look")
	t.check(s.record_run(run)["items"].is_empty(), "the look is given once")
	s.save()
	var again := SaveStore.new()
	again.path = TMP
	again.load_data()
	t.check(again.data["events"].has(winter["id"]), "seasonal result survives a restart")
	s.free()
	again.free()


func _trophies(t: Object) -> void:
	var s := _store()
	var run := {
		"mode": "boss", "challenge": 2, "score": 900, "pulses": 9, "cleared": 30, "chain": 2, "duration": 60.0,
		"won": true, "stars": 2, "today": day("2026-12-14")
	}
	t.check(s.record_run(run)["items"] == ["boss_2"], "first boss win gives its trophy")
	t.check(s.record_run(run)["items"].is_empty(), "boss trophy only once")
	s.free()


func _season_tracks(t: Object) -> void:
	var today := day("2026-12-14")
	var idx := Progression.season_index(today)
	var s := _store()
	Progression.ensure_season(s.data, today)
	s.data["season"]["xp"] = 30 * Progression.SEASON_XP_PER_TIER
	t.check(Progression.claimable_count(s.data) == 30, "thirty free rewards without the pass")
	t.check(Progression.claim_season_tier(s.data, today, 30)["premium_item"] == "", "no premium reward without the pass")
	s.data["entitlements"]["products"]["season_pass"] = true
	t.check(PurchaseService.owns(s.data, "season_pass"), "pass is read from the entitlements")
	var premium := Progression.claim_season_tier(s.data, today, 30)
	t.check(premium["ok"] and String(premium["premium_item"]).begins_with("premium_"), "pass adds the premium frame")
	t.check(not Progression.claim_season_tier(s.data, today, 30)["ok"], "no double claim")
	var coins := int(s.data["inventory"]["coins"])
	var open := 0
	for tier in range(1, 30):
		open += int(Progression.season_reward(idx, tier)["coins"]) + int(Progression.premium_reward(idx, tier)["coins"])
	Progression.ensure_season(s.data, today + Progression.SEASON_DAYS)
	t.check(int(s.data["inventory"]["coins"]) == coins + open, "unclaimed rewards are paid when the season ends")
	t.check(s.data["season"]["claimed"].is_empty() and int(s.data["season"]["xp"]) == 0, "the new season starts empty")
	Progression.ensure_season(s.data, today)
	t.check(int(s.data["inventory"]["coins"]) == coins + open, "turning the clock back pays nothing")
	s.free()


func _perfect_preview(t: Object) -> void:
	var g := PulseGame.new()
	g.setup(1, {"spawn_min": 0, "spawn_max": 0})
	g.grid.fill(PulseGame.EMPTY)
	g.special.fill(0)
	for col in [0, 1, 6]:
		g.grid[PulseGame.cell_index(3, col)] = 0
	var seen := int(PulsePreview.chain(g, 3, 3)["points"])
	var before := g.score
	g.apply_pulse(3, 3)
	t.check(g.perfect_clears == 1 and seen == g.score - before, "preview includes the perfect clear bonus")


func _season_merge(t: Object) -> void:
	var now := {"id": "s4", "xp": 450, "claimed": {"1": true}}
	var same := {"id": "s4", "xp": 100, "claimed": {"2": true}}
	var old := {"id": "s3", "xp": 900, "claimed": {}}
	t.check(SaveMerge._merge_season(old, now) == now, "cloud merge keeps the newer season")
	var both := SaveMerge._merge_season(now, same)
	t.check(int(both["xp"]) == 450 and both["claimed"].size() == 2, "same season merges without losses")
