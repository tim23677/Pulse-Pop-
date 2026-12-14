class_name SuiteRobust
extends RefCounted
## Damaged save files. Random edits of every field must load into data the game logic can use without a script error.
## A script error does not fail a GDScript test by itself, so tools/run_all_tests.sh fails the run when the log contains one.

const TMP := "user://test_robust.dat"
const DAY := 20500


func run(t: Object) -> void:
	_fuzz(t)
	_resume_validation(t)
	_legacy_v1(t)
	_new_modes(t)
	_clean()


func _clean() -> void:
	for suffix in ["", ".bak", ".tmp", ".corrupt", ".future"]:
		DirAccess.remove_absolute(TMP + suffix)


func _random_value(r: RandomNumberGenerator) -> Variant:
	var picks: Array = [
		-7,
		123456789,
		1.5e12,
		"text",
		null,
		[],
		{},
		true,
		9223372036854775807,
		["x", 1, null],
		{"a": 1},
		-0.5
	]
	return picks[r.randi() % picks.size()]


func _mutate(d: Variant, r: RandomNumberGenerator, depth: int) -> void:
	if not (d is Dictionary) or d.is_empty():
		return
	var keys: Array = d.keys()
	var k: Variant = keys[r.randi() % keys.size()]
	if depth < 3 and d[k] is Dictionary and not d[k].is_empty() and r.randf() < 0.75:
		_mutate(d[k], r, depth + 1)
		return
	if d[k] is Array and not d[k].is_empty() and r.randf() < 0.6:
		var i: int = r.randi() % d[k].size()
		if d[k][i] is Dictionary and not d[k][i].is_empty():
			_mutate(d[k][i], r, depth + 1)
			return
		d[k][i] = _random_value(r)
		return
	if r.randf() < 0.15:
		d.erase(k)
	else:
		d[k] = _random_value(r)


func _write(d: Dictionary) -> void:
	var body := JSON.stringify(d)
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string("PULSEPOP2 %s\n%s" % [body.sha256_text(), body])
	f.close()


func _exercise(s: SaveStore) -> bool:
	s.refresh_day(DAY)
	s.level()
	s.level_progress()
	Progression.can_claim_daily(s.data, DAY)
	Progression.claim_daily(s.data, DAY)
	for scope in ["daily", "weekly"]:
		for i in 3:
			Progression.claim_quest(s.data, scope, i)
	Progression.apply_run(
		s.data,
		{
			"rounds": 1,
			"score": 900,
			"cleared": 40,
			"chain": 3,
			"specials": 2,
			"perfect": 0,
			"daily": 0,
			"challenge": 0,
			"pulses": 10
		}
	)
	Progression.claim_season_tier(s.data, DAY, 1)
	for id in Cosmetics.ITEMS:
		Inventory.status(s.data, id)
	for cat in Cosmetics.CATEGORIES:
		s.equipped(cat)
	var run := {
		"score": 500,
		"pulses": 10,
		"cleared": 20,
		"chain": 2,
		"duration": 30.0,
		"perfect": 0,
		"specials": 1,
		"day": DAY,
		"challenge": 3,
		"won": true,
		"stars": 2,
		"today": DAY,
		"taps": [1, 2, 3],
		"seed": 5,
		"best_pulse": 90,
		"great_pulses": 1
	}
	for mode in SaveStore.MODES:
		var r := run.duplicate()
		r["mode"] = mode
		s.record_run(r)
	s.has_resume()
	return s.save()


func _fuzz(t: Object) -> void:
	print("[save fuzz]")
	var r := RandomNumberGenerator.new()
	r.seed = 20260101
	var cases := 400
	var saved := 0
	for i in cases:
		var d := SaveStore.default_data()
		var probe := SaveStore.new()
		probe.data = d
		probe.refresh_day(DAY)
		probe.free()
		for m in r.randi_range(1, 3):
			_mutate(d, r, 0)
		_write(d)
		var s := SaveStore.new()
		s.path = TMP
		s.legacy_path = "user://nonexistent_robust.json"
		s.load_data()
		if _exercise(s):
			saved += 1
		var again := SaveStore.new()
		again.path = TMP
		again.legacy_path = "user://nonexistent_robust.json"
		again.load_data()
		t.check(
			(
				again.last_load_result == "ok"
				and int(again.data["version"]) == SaveStore.FORMAT_VERSION
				and int(again.data["xp"]) >= 0
			),
			"fuzz case %d reloads cleanly" % i
		)
		again.free()
		s.free()
	t.check(
		saved == cases,
		"all %d damaged saves could be loaded, used and written again (%d)" % [cases, saved]
	)


func _resume_validation(t: Object) -> void:
	print("[resume validation]")
	var d := SaveStore.default_data()
	var g := PulseGame.new()
	g.setup(3, {})
	d["resume"] = {
		"mode": "classic", "opts": {}, "game": g.to_dict(), "elapsed": 3.0, "time_left": 60.0
	}
	SaveStore._sanitize(d)
	t.check(not d["resume"].is_empty(), "a valid resume survives sanitising")
	var bad := {"mode": "classic", "opts": {}, "game": {"grid": 5}, "elapsed": 0, "time_left": 60}
	d["resume"] = bad
	SaveStore._sanitize(d)
	t.check(d["resume"].is_empty(), "a resume with a broken game is dropped")
	d["resume"] = {"mode": "hacker", "opts": {}, "game": g.to_dict()}
	SaveStore._sanitize(d)
	t.check(d["resume"].is_empty(), "a resume with an unknown mode is dropped")
	d["resume"] = "oops"
	SaveStore._sanitize(d)
	t.check(d["resume"] == {}, "a resume of the wrong type is dropped")


func _legacy_v1(t: Object) -> void:
	print("[legacy v1 with hostile content]")
	var legacy := "user://test_robust_legacy.json"
	var f := FileAccess.open(legacy, FileAccess.WRITE)
	f.store_string(
		JSON.stringify(
			{
				"xp": "lots",
				"stats": {"rounds": [1], "best_score": -50},
				"quests": {"daily": {"day": 1, "items": [{"x": 1}]}},
				"inventory": {"coins": 1e30, "owned": [1, 2], "equipped": "no"},
				"achievements": {"nonexistent": true, "first_pulse": 1}
			}
		)
	)
	f.close()
	_clean()
	var s := SaveStore.new()
	s.path = TMP
	s.legacy_path = legacy
	s.load_data()
	t.check(s.last_load_result == "migrated", "hostile v1 file is migrated")
	t.check(
		(
			int(s.data["xp"]) >= 0
			and int(s.data["stats"]["best_score"]) >= 0
			and not s.data["achievements"].has("nonexistent")
		),
		"values cleaned"
	)
	t.check(
		(
			s.data["inventory"]["owned"] is Dictionary
			and int(s.data["inventory"]["coins"]) <= 1000000000
		),
		"inventory cleaned"
	)
	t.check(s.data["quests"]["daily"]["items"].is_empty(), "malformed quest items are discarded")
	s.refresh_day(DAY)
	t.check(s.data["quests"]["daily"]["items"].size() == 3, "fresh quests are generated afterwards")
	s.free()
	for p in [legacy, legacy + ".v1.bak"]:
		DirAccess.remove_absolute(p)


func _new_modes(t: Object) -> void:
	print("[new modes in save]")
	_clean()
	var s := SaveStore.new()
	s.path = TMP
	s.legacy_path = "user://nonexistent_robust.json"
	s.load_data()
	var base := {
		"score": 800,
		"pulses": 12,
		"cleared": 30,
		"chain": 3,
		"duration": 40.0,
		"perfect": 0,
		"specials": 2,
		"day": 0,
		"challenge": 0,
		"won": false,
		"stars": 0,
		"taps": [5, 6, 7],
		"seed": 77,
		"best_pulse": 120,
		"great_pulses": 2
	}
	for mode in ["zen", "survival"]:
		var run := base.duplicate()
		run["mode"] = mode
		var res := s.record_run(run)
		t.check(
			res["new_best"] and int(s.data["highscores"][mode]) == 800,
			"%s keeps a personal best" % mode
		)
		t.check(
			s.data["replays"].has(mode) and s.data["replays"][mode]["taps"] == [5, 6, 7],
			"%s stores the best run for replay" % mode
		)
	var boss := base.duplicate()
	boss["mode"] = "boss"
	boss["challenge"] = 2
	boss["won"] = true
	boss["stars"] = 3
	s.record_run(boss)
	t.check(
		int(s.data["bosses"]["2"]) == 3 and int(s.data["stats"]["bosses_won"]) == 1,
		"boss win is stored with stars"
	)
	t.check(
		int(s.data["stats"]["best_pulse"]) == 120 and int(s.data["stats"]["great_pulses"]) >= 2,
		"pulse statistics are stored"
	)
	var long_taps: Array = []
	for i in SaveStore.MAX_REPLAY_TAPS + 1:
		long_taps.append(1)
	var run2 := base.duplicate()
	run2["mode"] = "classic"
	run2["taps"] = long_taps
	s.record_run(run2)
	t.check(not s.data["replays"].has("classic"), "replays above the size limit are not stored")
	s.free()
