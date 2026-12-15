class_name SuitePaket5
extends RefCounted
## Duel codes, reminder and review rules, crash log, interstitials and analytics calls.


func run(t: Object) -> void:
	print("[paket5]")
	_duel_code(t)
	_duel_records(t)
	_reminder(t)
	_review(t)
	await _crash_log(t)
	_error_logger(t)
	await _crash_upload(t)
	await _interstitial(t)


func _duel_code(t: Object) -> void:
	var code := DuelCode.encode("classic", 2147483646, 123456)
	t.check(code.begins_with("PP-"), "a duel code is recognisable")
	var d := DuelCode.decode(code)
	t.check(
		d.get("mode") == "classic" and d.get("seed") == 2147483646 and d.get("target") == 123456,
		"mode, seed and target survive the round trip"
	)
	t.check(DuelCode.decode("  " + code.to_lower() + "\n") == d, "case and spaces do not matter")
	t.check(DuelCode.decode("Beat me! " + code + " :)") == d, "a code is found inside a message")
	var broken := code.substr(0, code.length() - 1) + ("2" if not code.ends_with("2") else "3")
	t.check(DuelCode.decode(broken).get("error") == "invalid", "a changed character is noticed")
	t.check(DuelCode.decode("hello").get("error") == "invalid", "plain text is no code")
	t.check(DuelCode.decode("").get("error") == "invalid", "nothing is no code")
	var old := DuelCode.encode("endless", 5, 10, PulseGame.RULES_VERSION + 1)
	t.check(DuelCode.decode(old).get("error") == "version", "another rules version is refused")
	t.check(DuelCode.encode("time_attack", 1, 1) == "", "the clock mode has no duel")
	t.check(DuelCode.encode("survival", 7, 0) != "", "survival has one")


func _run_of(mode: String, score: int, duel: bool) -> Dictionary:
	return {
		"mode": mode, "score": score, "pulses": 30, "cleared": 40, "chain": 3, "duration": 60.0,
		"duel": duel, "taps": [1, 2], "seed": 5, "won": false, "stars": 0
	}


func _duel_records(t: Object) -> void:
	var save := SaveStore.new()
	save.path = "user://paket5_suite.dat"
	save.reset_all()
	var res := save.record_run(_run_of("survival", 900, true))
	t.check(not res["new_best"], "a duel round is no record")
	t.check(int(save.data["highscores"]["survival"]) == 0, "it leaves the highscore alone")
	t.check(int(save.data["stats"]["best_score"]) == 0, "and the best score statistic")
	t.check(int(save.data["stats"]["survival_best_pulses"]) == 0, "and the longest survival")
	t.check(save.data["replays"].is_empty(), "and keeps no replay")
	t.check(int(save.data["stats"]["rounds"]) == 1, "the round itself still counts")
	save.store_resume("classic", {"duel_seed": 2000000000, "duel_target": 500}, _state(), 1.0, 60.0, 3)
	save.save()
	save.load_data()
	var opts: Dictionary = save.data["resume"].get("opts", {})
	t.check(
		int(opts.get("duel_seed", 0)) == 2000000000 and int(opts.get("duel_target", 0)) == 500,
		"a saved duel round stays a duel"
	)
	DirAccess.remove_absolute(save.path)
	save.free()


func _state() -> Dictionary:
	var g := PulseGame.new()
	g.setup(5, GameModes.config("classic"))
	return g.to_dict()


func _reminder(t: Object) -> void:
	var at := ReminderService.HOUR * 60
	t.check(ReminderService.minutes_until(at - 30, false) == 30, "before the hour it comes today")
	t.check(ReminderService.minutes_until(at + 30, false) == 1440 - 30, "after the hour tomorrow")
	t.check(ReminderService.minutes_until(at - 30, true) == 1440 + 30, "not on a day already played")
	t.check(ReminderService.minutes_until(at, false) == 1440, "never at once")
	t.check(SaveStore.default_data()["settings"]["reminder"] == false, "the reminder starts switched off")


func _review(t: Object) -> void:
	t.check(ReviewPolicy.should_ask(10, -1, 20000, true), "after ten rounds and a good moment")
	t.check(not ReviewPolicy.should_ask(9, -1, 20000, true), "not before")
	t.check(not ReviewPolicy.should_ask(50, -1, 20000, false), "not after a lost round")
	t.check(not ReviewPolicy.should_ask(50, 19941, 20000, true), "not again within 60 days")
	t.check(ReviewPolicy.should_ask(50, 19940, 20000, true), "again after 60 days")


func _crash_log(t: Object) -> void:
	var log_path := "user://paket5_crash.json"
	DirAccess.remove_absolute(log_path)
	var c := CrashLog.new(log_path)
	c.add("res://scripts/a.gd", 12, "tap", "Invalid access to 'my name' of user://x.dat")
	c.add("res://scripts/a.gd", 12, "tap", "Invalid access to 'other' of user://x.dat")
	t.check(c.entries().size() == 1 and c.entries()[0]["count"] == 2, "the same error is counted, not repeated")
	var msg: String = c.entries()[0]["message"]
	t.check(not ("my name" in msg) and not ("x.dat" in msg), "quoted values and user paths are removed")
	for i in 40:
		c.add("res://scripts/a.gd", 100 + i, "f", "x".repeat(900))
	t.check(c.entries().size() == CrashLog.MAX_ENTRIES, "the log is bounded")
	t.check(String(c.entries()[-1]["message"]).length() <= CrashLog.MAX_TEXT, "and so is every message")
	t.check(CrashLog.new(log_path).entries().size() == CrashLog.MAX_ENTRIES, "it survives a restart")
	var sent: Array = []
	var ok := func(batch: Array) -> bool:
		sent.append(batch.size())
		return true
	t.check(not await c.flush({"crash_consent": false, "age_group": "adult"}, ok), "nothing is sent without consent")
	t.check(not await c.flush({"crash_consent": true, "age_group": "minor"}, ok), "nor for a minor")
	t.check(sent.is_empty(), "the sender was not called")
	var fail := func(_b: Array) -> bool: return false
	t.check(not await c.flush({"crash_consent": true, "age_group": "adult"}, fail), "a failed send")
	t.check(c.entries().size() == CrashLog.MAX_ENTRIES, "keeps the entries")
	t.check(await c.flush({"crash_consent": true, "age_group": "adult"}, ok), "with consent they are sent")
	t.check(c.entries().is_empty() and sent == [CrashLog.MAX_ENTRIES], "and removed")
	c.add("/private/name.gd", 3, "tap", "first")
	var during := func(_batch: Array) -> bool:
		c.add("/private/name.gd", 3, "tap", "first")
		c.add("game", 4, "tap", "second")
		return true
	await c.flush({"crash_consent": true, "age_group": "adult"}, during)
	var kept := CrashLog.new(log_path).entries()
	t.check(kept.size() == 2 and kept[0].count == 1, "new occurrences survive an upload")
	t.check(not kept.is_empty() and kept[0].file == "?", "private file path removed")
	c.add("res://scripts/a.gd", -1, "tap", "same")
	c.add("res://scripts/b.gd", -1, "tap", "same")
	var reloaded := CrashLog.new(log_path).entries()
	t.check(reloaded.size() == 4 and reloaded[-1].line == 0, "source identity and valid line")
	var broken := FileAccess.open(log_path, FileAccess.WRITE)
	broken.store_string('[{"message":"incomplete"}]')
	broken.close()
	t.check(CrashLog.new(log_path).entries().is_empty(), "invalid records ignored")
	DirAccess.remove_absolute(log_path)


## Release builds report few script errors, so engine errors count too. Warnings do not.
func _error_logger(t: Object) -> void:
	var log_path := "user://paket5_logger.json"
	DirAccess.remove_absolute(log_path)
	var c := CrashLog.new(log_path)
	var logger := ErrorLogger.new(c)
	var none: Array[ScriptBacktrace] = []
	logger._log_error("f", "res://a.gd", 1, "script", "", false, Logger.ERROR_TYPE_SCRIPT, none)
	logger._log_error("g", "core/b.cpp", 2, "engine", "", false, Logger.ERROR_TYPE_ERROR, none)
	logger._log_error("h", "core/c.cpp", 3, "careful", "", false, Logger.ERROR_TYPE_WARNING, none)
	t.check(c.entries().size() == 2, "script and engine errors are kept, warnings are not")
	DirAccess.remove_absolute(log_path)


class Recorder:
	extends OnlineService.Transport
	var requests: Array = []
	var status := 200

	func request(method: String, url: String, headers: Dictionary, body: Variant) -> Dictionary:
		requests.append([method, url, headers, body])
		return {"status": status, "body": {}}


func _crash_upload(t: Object) -> void:
	var online := OnlineService.new()
	var recorder := Recorder.new()
	online.transport = recorder
	var entry := {"file": "res:a.gd", "line": 1, "function": "f", "message": "m", "count": 1}
	t.check(not await online.send_crash_reports([entry]), "without a server nothing is sent")
	online.base_url = "https://project.invalid"
	online.anon_key = "public"
	online.access_token = "player.token"
	t.check(await online.send_crash_reports([entry]), "a stored report counts as sent")
	var sent: Array = recorder.requests[0]
	t.check(sent[0] == "POST" and String(sent[1]).ends_with("/functions/v1/crash-report"), "to the right function")
	t.check(not ("player.token" in str(sent[2])), "without the player's session")
	t.check(sent[3]["reports"] == [entry] and sent[3].has("version") and sent[3].has("platform"), "and only these fields")
	recorder.status = 429
	t.check(not await online.send_crash_reports([entry]), "a refused report is kept")


func _interstitial(t: Object) -> void:
	var ads := AdService.new()
	var provider := AdService.TestProvider.new()
	ads.provider = provider
	var on := {"enabled": true}
	t.check(not await ads.maybe_show_interstitial(50, {}, 1000, {}), "the default configuration shows none")
	t.check(not await ads.maybe_show_interstitial(1, {}, 1000, on), "not in the first rounds")
	t.check(await ads.maybe_show_interstitial(50, {}, 1000, on), "between later rounds")
	t.check(not await ads.maybe_show_interstitial(51, {}, 1100, on), "not again so soon")
	t.check(not await ads.maybe_show_interstitial(51, {"remove_ads": true}, 9000, on), "never without ads")
	t.check(provider.interstitials == 1, "the provider was asked once")
