class_name SuiteSave
extends RefCounted
## Save format v2: roundtrip, checksum, backup recovery, migration from v1, sanitizing, progression, inventory.

const TMP := "user://test_save.dat"


func _store() -> SaveStore:
	var s := SaveStore.new()
	s.path = TMP
	s.legacy_path = "user://test_legacy.json"
	return s


func _clean() -> void:
	for suffix in ["", ".bak", ".bak.tmp", ".tmp", ".corrupt", ".future"]:
		DirAccess.remove_absolute(TMP + suffix)
	for p in ["user://test_legacy.json", "user://test_legacy.json.v1.bak"]:
		DirAccess.remove_absolute(p)


func _write(p: String, text: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func run(t: Object) -> void:
	_growth(t)
	_roundtrip(t)
	_corruption(t)
	_migration(t)
	_sanitize(t)
	_run_recording(t)
	_inventory(t)
	_progression(t)
	_resume(t)
	_time_bonus(t)
	_newer_file_is_protected(t)
	_corrupt_main_keeps_backup(t)
	_backup_failure(t)
	_resume_slot(t)
	_daily_counts_once(t)
	_review_findings(t)
	_clean()


func _roundtrip(t: Object) -> void:
	print("[save roundtrip]")
	_clean()
	var s := _store()
	s.load_data()
	t.check(s.last_load_result == "new", "fresh store reports new")
	s.data["xp"] = 1234
	s.data["inventory"]["coins"] = 77
	t.check(s.save(), "save succeeds")
	var s2 := _store()
	s2.load_data()
	t.check(s2.last_load_result == "ok", "reload reports ok")
	t.check(
		int(s2.data["xp"]) == 1234 and int(s2.data["inventory"]["coins"]) == 77,
		"values survive roundtrip"
	)
	t.check(not FileAccess.file_exists(TMP + ".tmp"), "no temp file left behind")
	s.free()
	s2.free()


func _corruption(t: Object) -> void:
	print("[save corruption]")
	_clean()
	var s := _store()
	s.load_data()
	s.data["xp"] = 500
	s.save()
	s.data["xp"] = 900
	s.save()
	t.check(FileAccess.file_exists(TMP + ".bak"), "backup written on second save")
	# damage the main file: flip a digit inside the body so the checksum no longer matches
	var f := FileAccess.open(TMP, FileAccess.READ)
	var text := f.get_as_text()
	f.close()
	_write(TMP, text.replace("900", "999"))
	var s2 := _store()
	s2.load_data()
	t.check(s2.last_load_result == "backup", "tampered file falls back to backup")
	t.check(int(s2.data["xp"]) == 500, "backup content restored")
	t.check(FileAccess.file_exists(TMP + ".corrupt"), "corrupt file is kept for inspection")
	# both broken: defaults, no crash
	_write(TMP, "garbage")
	_write(TMP + ".bak", "more garbage")
	var s3 := _store()
	s3.load_data()
	t.check(s3.last_load_result == "defaults", "unreadable files give defaults")
	t.check(int(s3.data["xp"]) == 0 and s3.data["settings"].has("music"), "defaults are complete")
	# truncated file
	_clean()
	s.save()
	f = FileAccess.open(TMP, FileAccess.READ)
	text = f.get_as_text()
	f.close()
	_write(TMP, text.substr(0, text.length() / 2))
	var s4 := _store()
	s4.load_data()
	t.check(s4.last_load_result != "ok", "truncated file is not accepted as ok")
	# file from a newer version is never overwritten silently
	_clean()
	_write(TMP, "PULSEPOP9 abc\n{}")
	var s5 := _store()
	s5.load_data()
	t.check(s5.last_load_result == "future", "newer format detected")
	t.check(FileAccess.file_exists(TMP + ".future"), "newer file copied aside")
	for x in [s, s2, s3, s4, s5]:
		x.free()


func _migration(t: Object) -> void:
	print("[save migration]")
	_clean()
	var v1 := {
		"version": 1,
		"settings":
		{
			"music": 0.3,
			"sfx": 0.6,
			"mute": true,
			"vibration": false,
			"low_fx": true,
			"theme": "ocean",
			"pulse_fx": "classic"
		},
		"stats": {"rounds": 12, "best_score": 4000, "best_chain": 5},
		"highscores": {"classic": 4000},
		"xp": 2500,
		"achievements": {"first_pop": true},
		"challenges": {"1": 3},
		"daily_scores": {"20500": 700}
	}
	_write("user://test_legacy.json", JSON.stringify(v1))
	var s := _store()
	s.load_data()
	t.check(s.last_load_result == "migrated", "v1 file reported as migrated")
	t.check(int(s.data["xp"]) == 2500 and int(s.data["stats"]["rounds"]) == 12, "v1 progress kept")
	t.check(
		int(s.data["highscores"]["classic"]) == 4000 and int(s.data["challenges"]["1"]) == 3,
		"v1 scores and stars kept"
	)
	t.check(s.data["inventory"]["equipped"]["theme"] == "ocean", "v1 theme moved to inventory")
	t.check(s.data["inventory"]["equipped"]["pulse_fx"] == "classic_fx", "v1 pulse_fx id renamed")
	t.check(not s.data["settings"].has("theme"), "legacy theme key removed")
	t.check(
		float(s.data["settings"]["music"]) == 0.3 and bool(s.data["settings"]["mute"]),
		"v1 settings kept"
	)
	t.check(int(s.data["version"]) == SaveStore.FORMAT_VERSION, "version bumped")
	t.check(
		FileAccess.file_exists("user://test_legacy.json.v1.bak"),
		"v1 file backed up before migration"
	)
	t.check(s.save(), "migrated data can be saved")
	var s2 := _store()
	s2.load_data()
	t.check(s2.last_load_result == "ok" and int(s2.data["xp"]) == 2500, "migrated save reloads")
	s.free()
	s2.free()


func _sanitize(t: Object) -> void:
	print("[save sanitize]")
	var d := SaveStore.default_data()
	d["xp"] = -50
	d["inventory"]["coins"] = -9
	d["settings"]["music"] = 7.0
	d["settings"]["perf"] = "nonsense"
	d["inventory"]["owned"]["not_an_item"] = true
	d["inventory"]["equipped"]["theme"] = "does_not_exist"
	d["challenges"]["3"] = 99
	d["rewards"]["freezes"] = 50
	SaveStore._sanitize(d)
	t.check(
		int(d["xp"]) == 0 and int(d["inventory"]["coins"]) == 0, "negative xp and coins clamped"
	)
	t.check(
		float(d["settings"]["music"]) == 1.0 and d["settings"]["perf"] == "auto", "settings clamped"
	)
	t.check(not d["inventory"]["owned"].has("not_an_item"), "unknown owned item dropped")
	t.check(
		d["inventory"]["equipped"]["theme"] == Cosmetics.DEFAULTS["theme"],
		"invalid equipped item reset"
	)
	t.check(int(d["challenges"]["3"]) == 3, "star count clamped")
	t.check(int(d["rewards"]["freezes"]) == Progression.MAX_FREEZES, "freeze count clamped")


func _run_recording(t: Object) -> void:
	print("[save record_run]")
	_clean()
	var s := _store()
	s.load_data()
	var today := 20600
	var r := s.record_run(
		{
			"mode": "classic",
			"score": 1200,
			"pulses": 14,
			"cleared": 60,
			"chain": 4,
			"duration": 80.0,
			"today": today
		}
	)
	t.check(
		bool(r["new_best"]) and int(s.data["highscores"]["classic"]) == 1200,
		"classic highscore stored"
	)
	t.check(int(s.data["stats"]["rounds"]) == 1, "rounds counted")
	t.check(int(s.data["inventory"]["coins"]) > 0, "coins earned")
	t.check(int(s.data["season"]["xp"]) > 0, "season xp earned")
	var r2 := s.record_run(
		{
			"mode": "classic",
			"score": 100,
			"pulses": 5,
			"cleared": 5,
			"chain": 1,
			"duration": 20.0,
			"today": today
		}
	)
	t.check(
		not bool(r2["new_best"]) and int(s.data["highscores"]["classic"]) == 1200,
		"lower score keeps highscore"
	)
	s.record_run(
		{
			"mode": "daily",
			"day": today,
			"score": 300,
			"pulses": 5,
			"cleared": 5,
			"chain": 1,
			"duration": 20.0,
			"today": today
		}
	)
	s.record_run(
		{
			"mode": "daily",
			"day": today + 1,
			"score": 300,
			"pulses": 5,
			"cleared": 5,
			"chain": 1,
			"duration": 20.0,
			"today": today + 1
		}
	)
	t.check(int(s.data["stats"]["daily_streak"]) == 2, "daily streak counts consecutive days")
	s.record_run(
		{
			"mode": "daily",
			"day": today + 5,
			"score": 300,
			"pulses": 5,
			"cleared": 5,
			"chain": 1,
			"duration": 20.0,
			"today": today + 5
		}
	)
	t.check(
		int(s.data["stats"]["daily_streak"]) == 1 and int(s.data["stats"]["best_streak"]) == 2,
		"gap resets streak, best kept"
	)
	s.record_run(
		{
			"mode": "challenge",
			"challenge": 4,
			"won": true,
			"stars": 2,
			"score": 500,
			"pulses": 5,
			"cleared": 10,
			"chain": 1,
			"duration": 20.0,
			"today": today + 5
		}
	)
	s.record_run(
		{
			"mode": "challenge",
			"challenge": 4,
			"won": true,
			"stars": 1,
			"score": 500,
			"pulses": 5,
			"cleared": 10,
			"chain": 1,
			"duration": 20.0,
			"today": today + 5
		}
	)
	t.check(
		int(s.data["challenges"]["4"]) == 2 and int(s.data["stats"]["challenges_won"]) == 1,
		"challenge keeps best stars, counted once"
	)
	s.store_resume("classic", {"seed": 5}, {"x": 1}, 3.0, 0.0)
	t.check(s.has_resume(), "resume stored")
	s.record_run(
		{
			"mode": "classic",
			"score": 10,
			"pulses": 1,
			"cleared": 0,
			"chain": 0,
			"duration": 1.0,
			"today": today + 5
		}
	)
	t.check(not s.has_resume(), "resume cleared when a run is recorded")
	s.free()


func _inventory(t: Object) -> void:
	print("[inventory]")
	var d := SaveStore.default_data()
	t.check(Inventory.owns(d, "neon"), "default theme owned")
	var buyable := ""
	for id in Cosmetics.ITEMS:
		if Cosmetics.ITEMS[id].has("price") and buyable == "":
			buyable = id
	t.check(buyable != "", "catalogue has a purchasable item")
	t.check(not Inventory.buy(d, buyable)["ok"], "buying without coins fails")
	t.check(not Inventory.owns(d, buyable), "failed purchase grants nothing")
	Inventory.add_coins(d, 5000)
	var before := Inventory.coins(d)
	var r := Inventory.buy(d, buyable)
	t.check(bool(r["ok"]) and Inventory.owns(d, buyable), "purchase with enough coins works")
	t.check(
		Inventory.coins(d) == before - int(Cosmetics.item(buyable)["price"]),
		"price deducted exactly once"
	)
	t.check(
		(
			not Inventory.buy(d, buyable)["ok"]
			and Inventory.coins(d) == before - int(Cosmetics.item(buyable)["price"])
		),
		"second purchase refused, no charge"
	)
	t.check(Inventory.equip(d, buyable), "owned item can be equipped")
	t.check(
		not Inventory.equip(d, "season_a3"), "season item cannot be equipped before it is earned"
	)
	t.check(not Inventory.buy(d, "season_a3")["ok"], "season item cannot be bought")
	t.check(not Inventory.equip(d, "nonsense"), "unknown id refused")
	Inventory.add_coins(d, -999999)
	t.check(Inventory.coins(d) == 0, "coins never negative")


func _progression(t: Object) -> void:
	print("[progression]")
	var d := SaveStore.default_data()
	var day := 20600
	Progression.refresh_quests(d, day)
	t.check(
		d["quests"]["daily"]["items"].size() == 3 and d["quests"]["weekly"]["items"].size() == 3,
		"3 daily and 3 weekly quests"
	)
	var ids1 := str(
		d["quests"]["daily"]["items"].map(func(i: Dictionary) -> String: return i["id"])
	)
	var d2 := SaveStore.default_data()
	Progression.refresh_quests(d2, day)
	t.check(
		(
			str(d2["quests"]["daily"]["items"].map(func(i: Dictionary) -> String: return i["id"]))
			== ids1
		),
		"quests are the same for the same day"
	)
	t.check(not Progression.claim_quest(d, "daily", 0)["ok"], "incomplete quest cannot be claimed")
	var it: Dictionary = d["quests"]["daily"]["items"][0]
	it["progress"] = 9999
	it["progress"] = int(Progression.quest_def(it["id"])[4])
	var c := Inventory.coins(d)
	var r := Progression.claim_quest(d, "daily", 0)
	t.check(bool(r["ok"]) and Inventory.coins(d) == c + int(r["coins"]), "completed quest pays out")
	t.check(not Progression.claim_quest(d, "daily", 0)["ok"], "quest cannot be claimed twice")
	Progression.refresh_quests(d, day + 1)
	t.check(not d["quests"]["daily"]["items"][0]["claimed"], "new day gives fresh quests")
	# daily reward
	var e := SaveStore.default_data()
	var a := Progression.claim_daily(e, day)
	t.check(bool(a["ok"]) and int(a["streak"]) == 1, "first claim starts streak")
	t.check(not Progression.claim_daily(e, day)["ok"], "no double claim on one day")
	t.check(
		int(Progression.claim_daily(e, day + 1)["streak"]) == 2, "consecutive day extends streak"
	)
	t.check(int(Progression.claim_daily(e, day + 5)["streak"]) == 1, "gap resets streak")
	# clock rollback
	var coins_before := Inventory.coins(e)
	t.check(not Progression.claim_daily(e, day - 10)["ok"], "clock set back gives no reward")
	t.check(Inventory.coins(e) == coins_before, "no coins from rolled-back clock")
	# freeze: reach streak 7, then miss one day
	var f := SaveStore.default_data()
	for i in 7:
		Progression.claim_daily(f, day + i)
	t.check(int(f["rewards"]["freezes"]) == 1, "freeze earned at 7-day streak")
	var fr := Progression.claim_daily(f, day + 8)
	t.check(
		bool(fr["used_freeze"]) and int(fr["streak"]) == 8, "one missed day forgiven with freeze"
	)
	# seasons
	var g := SaveStore.default_data()
	Progression.add_season_xp(g, day, Progression.SEASON_XP_PER_TIER * 3)
	t.check(Progression.season_tier(int(g["season"]["xp"])) == 3, "season tier from xp")
	t.check(not Progression.claim_season_tier(g, day, 4)["ok"], "locked tier cannot be claimed")
	t.check(bool(Progression.claim_season_tier(g, day, 2)["ok"]), "reached tier can be claimed")
	t.check(not Progression.claim_season_tier(g, day, 2)["ok"], "tier cannot be claimed twice")
	Progression.add_season_xp(g, day + Progression.SEASON_DAYS, 10)
	t.check(int(g["season"]["xp"]) == 10, "new season starts at zero xp")
	var h := SaveStore.default_data()
	Progression.add_season_xp(h, day, Progression.SEASON_XP_PER_TIER * 30)
	var claimed := Progression.claim_season_tier(h, day, 10)
	t.check(
		(
			bool(claimed["ok"])
			and Inventory.owns(
				h, Progression.season_reward(Progression.season_index(day), 10)["item"]
			)
		),
		"tier 10 grants exclusive item"
	)


func _resume(t: Object) -> void:
	print("[resume]")
	_clean()
	var g := PulseGame.new()
	g.setup(77, {})
	for m in g.valid_pulses().slice(0, 3):
		g.apply_pulse(m.x, m.y)
	var s := _store()
	s.load_data()
	s.store_resume("classic", {}, g.to_dict(), 12.5, 0.0)
	var s2 := _store()
	s2.load_data()
	t.check(s2.has_resume(), "resume survives save and load")
	var g2 := PulseGame.new()
	t.check(g2.from_dict(s2.data["resume"]["game"]), "resumed game state is accepted")
	t.check(
		(
			g2.score == g.score
			and g2.pulses_left == g.pulses_left
			and g2.grid == g.grid
			and g2.special == g.special
		),
		"resumed state equals the saved one"
	)
	var next := g.valid_pulses()[0]
	var a := g.apply_pulse(next.x, next.y)
	var b := g2.apply_pulse(next.x, next.y)
	t.check(
		g.score == g2.score and g.grid == g2.grid and a["events"].size() == b["events"].size(),
		"resumed game continues identically"
	)
	s.free()
	s2.free()


func _time_bonus(t: Object) -> void:
	print("[time bonus]")
	t.check(
		TimeBonus.seconds_for(0, false) == 0.0 and TimeBonus.seconds_for(1, false) == 0.0,
		"no bonus without a chain"
	)
	t.check(
		TimeBonus.seconds_for(2, false) == 1.0 and TimeBonus.seconds_for(3, false) == 2.0,
		"chain 2 and 3 bonus"
	)
	t.check(
		TimeBonus.seconds_for(4, false) == 3.0 and TimeBonus.seconds_for(9, false) == 5.0,
		"chain 4 and 5+ bonus"
	)
	t.check(TimeBonus.seconds_for(1, true) == 5.0, "perfect clear bonus")
	t.check(TimeBonus.add(88.0, 9, true) == TimeBonus.MAX_CLOCK, "clock is capped")
	var ev := [{"type": "clear", "chain": 1}, {"type": "clear", "chain": 3}, {"type": "perfect"}]
	var sm := TimeBonus.summarize(ev)
	t.check(int(sm["chain"]) == 3 and bool(sm["perfect"]), "events summarised")


func _run_of(mode: String, extra: Dictionary = {}) -> Dictionary:
	var run := {
		"mode": mode,
		"score": 100,
		"pulses": 5,
		"cleared": 5,
		"chain": 1,
		"duration": 20.0,
		"today": 20600
	}
	run.merge(extra, true)
	return run


func _newer_file_is_protected(t: Object) -> void:
	print("[newer save format]")
	_clean()
	var newer := "PULSEPOP9 abc\n{\"xp\": 999999}"
	_write(TMP, newer)
	var s := _store()
	s.load_data()
	t.check(s.last_load_result == "future", "newer format detected")
	t.check(not s.save(), "save refuses to replace a newer file")
	s.set_setting("mute", true)
	s.record_run(_run_of("classic"))
	t.check(FileAccess.get_file_as_string(TMP) == newer, "newer file is untouched after playing")
	s.reset_all()
	t.check(FileAccess.get_file_as_string(TMP) != newer, "an explicit reset may replace it")
	t.check(FileAccess.get_file_as_string(TMP + ".future") == newer, "copy of the newer file kept")
	s.free()


func _corrupt_main_keeps_backup(t: Object) -> void:
	print("[corrupt main file]")
	_clean()
	var s := _store()
	s.load_data()
	s.data["xp"] = 500
	s.save()
	s.save()
	var good_backup := FileAccess.get_file_as_string(TMP + ".bak")
	_write(TMP, "PULSEPOP2 0000\n{broken")
	var s2 := _store()
	s2.load_data()
	t.check(s2.last_load_result == "backup" and int(s2.data["xp"]) == 500, "backup used")
	s2.save()
	t.check(
		FileAccess.get_file_as_string(TMP + ".bak") == good_backup,
		"a damaged file is never copied over the good backup"
	)
	s.free()
	s2.free()


func _resume_slot(t: Object) -> void:
	print("[resume slot]")
	_clean()
	var s := _store()
	s.load_data()
	s.store_resume("classic", {}, {"x": 1}, 3.0, 0.0, 41)
	s.record_run(_run_of("challenge", {"resume_id": 77}))
	t.check(s.has_resume(), "finishing another round keeps the saved one")
	s.autosave_resume("classic", {}, {"x": 2}, 4.0, 0.0, 77)
	t.check(int(s.data["resume"]["game"]["x"]) == 1, "a new round does not overwrite the saved one")
	s.record_run(_run_of("classic", {"resume_id": 77}))
	t.check(s.has_resume(), "not even a finished round of the same mode")
	s.record_run(_run_of("classic", {"resume_id": 41}))
	t.check(not s.has_resume(), "finishing the saved round clears it")
	# the ranked Daily round has its own slot, other rounds cannot push it out
	s.autosave_resume("daily", {"day": 20600}, {"x": 3}, 1.0, 0.0, 5)
	s.store_resume("classic", {}, {"x": 4}, 1.0, 0.0, 6)
	t.check(s.daily_round(20600).get("game", {}).get("x") == 3, "daily round survives other rounds")
	t.check(s.daily_round(20601).is_empty(), "yesterday's daily round is not offered")
	s.record_run(_run_of("daily", {"day": 20600, "resume_id": 5}))
	t.check(s.daily_round(20600).is_empty(), "recorded daily round is dropped")
	s.free()


func _daily_counts_once(t: Object) -> void:
	print("[daily counts once]")
	_clean()
	var s := _store()
	s.load_data()
	var first := s.record_run(_run_of("daily", {"day": 20600, "score": 300}))
	var again := s.record_run(_run_of("daily", {"day": 20600, "score": 900}))
	t.check(int(s.data["daily_scores"]["20600"]) == 300, "only the first try of a day is ranked")
	t.check(int(s.data["stats"]["daily_played"]) == 1, "a day is counted once")
	t.check(int(again["xp"]) < int(first["xp"]), "no daily bonus for a repeat")
	t.check(not bool(again["new_best"]), "a repeat is not a record")
	s.free()


func _review_findings(t: Object) -> void:
	print("[review findings]")
	_clean()
	var s := _store()
	s.load_data()
	for day in [20600, 20601, 20602]:
		s.record_run(_run_of("daily", {"day": day, "today": day}))
	s.record_run(_run_of("daily", {"day": 20599, "today": 20602}))
	t.check(
		int(s.data["stats"]["daily_streak"]) == 3 and int(s.data["stats"]["last_daily"]) == 20602,
		"an older board does not reset the streak"
	)
	var local := SaveStore.default_data()
	var remote := SaveStore.default_data()
	remote["xp"] = 10
	local["bosses"] = {"1": 2}
	local["stats"]["bosses_won"] = 1
	local["challenges"] = {"1": 3, "2": 1}
	local["stats"]["challenges_won"] = 2
	remote["challenges"] = {"3": 1}
	remote["stats"]["challenges_won"] = 1
	var m := SaveMerge.merge(local, remote)
	t.check(m["bosses"].has("1") and int(m["stats"]["bosses_won"]) == 1, "merge keeps boss wins")
	t.check(int(m["stats"]["challenges_won"]) == 3, "merge counts the union of challenges")
	var d := SaveStore.default_data()
	var day := Progression.EPOCH_DAY + Progression.SEASON_DAYS + 1
	Progression.ensure_season(d, day)
	d["season"]["xp"] = 900
	d["rewards"]["max_day_seen"] = day
	Progression.claim_season_tier(d, day - Progression.SEASON_DAYS, 1)
	t.check(int(d["season"]["xp"]) == 900, "a clock turned back does not wipe the season")
	var rw := SaveStore.default_data()
	rw["rewards"] = {"last_claim_day": 20600, "streak": 6, "freezes": 1, "max_day_seen": 20600}
	var shown := Progression.preview_daily(rw, 20602)
	t.check(
		shown == int(Progression.claim_daily(rw, 20602)["coins"]), "offered reward is the paid one"
	)
	s.free()


## Lists that grow with every day or purchase are capped, so the cloud save stays under its 200000 bytes.
func _growth(t: Object) -> void:
	print("[save growth]")
	var d := SaveStore.default_data()
	for day in 3000:
		d["daily_scores"][str(20000 + day)] = 100000
	for i in 500:
		d["entitlements"]["transactions"]["GPA.0000-0000-0000-%05d" % i] = "remove_ads"
	SaveStore._sanitize(d)
	t.check(d["daily_scores"].size() == SaveStore.MAX_DAILY_SCORES, "daily scores are capped")
	t.check(
		d["daily_scores"].has("22999") and not d["daily_scores"].has("20000"), "the newest days are kept"
	)
	t.check(d["entitlements"]["transactions"].size() == SaveStore.MAX_TRANSACTIONS, "transactions are capped")
	var bytes := JSON.stringify(OnlineService.cloud_payload(d)).to_utf8_buffer().size()
	t.check(bytes < 100000, "cloud payload of a long-time player stays small (%d bytes)" % bytes)

	var s := _store()
	_clean()
	s.load_data()
	for day in SaveStore.MAX_DAILY_SCORES:
		s.data["daily_scores"][str(20000 + day)] = 1
	s.record_run(
		{"mode": "daily", "score": 5, "pulses": 1, "cleared": 0, "chain": 0, "duration": 1.0, "day": 30000}
	)
	t.check(
		s.data["daily_scores"].size() == SaveStore.MAX_DAILY_SCORES and s.data["daily_scores"].has("30000"),
		"a new day pushes out the oldest"
	)
	_clean()
	s.free()


func _backup_failure(t: Object) -> void:
	print("[save backup failure]")
	_clean()
	var s := _store()
	s.load_data()
	s.data["xp"] = 100
	t.check(s.save(), "first generation saved")
	s.data["xp"] = 200
	t.check(s.save(), "second generation saved")
	var main := FileAccess.get_file_as_string(TMP)
	var backup := FileAccess.get_file_as_string(TMP + ".bak")
	# A directory at the staging path reliably simulates an unwritable backup.
	var staging := TMP + ".bak.tmp"
	t.check(DirAccess.make_dir_absolute(staging) == OK, "block backup staging")
	s.data["xp"] = 300
	t.check(not s.save(), "failed backup aborts the write")
	t.check(FileAccess.get_file_as_string(TMP) == main, "failed backup preserves main")
	t.check(FileAccess.get_file_as_string(TMP + ".bak") == backup, "old backup intact")
	t.check(not FileAccess.file_exists(TMP + ".tmp"), "failed save removes pending write")
	DirAccess.remove_absolute(staging)
	t.check(s.save(), "retry succeeds after storage recovers")
	t.check(FileAccess.get_file_as_string(TMP + ".bak") == main, "retry rotates backup")
	s.free()
