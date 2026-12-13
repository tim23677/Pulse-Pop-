class_name SaveStore
extends Node
## Local persistence (autoload "Save"). One versioned file, atomic writes, rolling backup,
## checksum, migration from older formats. No account, no network.
##
## File layout:  "PULSEPOP2 <sha256 of the json text>\n<json text>"
## The checksum detects accidental corruption (truncated writes, bit rot). It does not stop a
## player from editing their own file; anything that must be trustworthy lives on a server.

signal changed

const FORMAT_VERSION := 2
const MAGIC := "PULSEPOP"
const MODES := ["classic", "daily", "time_attack", "endless", "challenge"]

var path := "user://pulse_pop_save.dat"
var legacy_path := "user://pulse_pop_save.json"
var data: Dictionary = {}
## Describes what the last load did: "new", "ok", "migrated", "backup", "defaults", "future".
var last_load_result := "new"


func _ready() -> void:
	load_data()


static func default_data() -> Dictionary:
	return {
		"version": FORMAT_VERSION,
		"settings": {"music": 0.5, "sfx": 0.8, "mute": false, "vibration": true, "low_fx": false, "reduce_motion": false,
			"perf": "auto", "analytics_consent": false, "tutorial_done": false},
		"stats": {
			"rounds": 0, "pulses": 0, "cleared": 0, "total_score": 0, "best_score": 0, "best_chain": 0,
			"total_time": 0.0, "longest_run": 0.0, "challenges_won": 0, "perfect_total": 0, "specials": 0,
			"daily_streak": 0, "best_streak": 0, "daily_played": 0, "last_daily": -1,
			"endless_best_pulses": 0, "time_best": 0, "level": 1,
		},
		"highscores": {"classic": 0, "time_attack": 0, "endless": 0},
		"daily_scores": {},
		"xp": 0,
		"achievements": {},
		"challenges": {},
		"inventory": {"coins": 0, "owned": {}, "equipped": {
			"theme": "neon", "skin": "classic", "background": "orbs", "pulse_fx": "classic_fx", "particles": "round",
			"frame": "none", "combo": "classic_combo"}},
		"quests": {"daily": {"day": -1, "items": []}, "weekly": {"week": -1, "items": []}},
		"rewards": {"last_claim_day": -1, "streak": 0, "freezes": 0, "max_day_seen": 0},
		"season": {"id": "", "xp": 0, "claimed": {}},
		"resume": {},
		"entitlements": {"products": {}, "transactions": {}},
	}


# ---- loading ---------------------------------------------------------------------------------------

func load_data() -> void:
	data = default_data()
	last_load_result = "new"
	var parsed := _read_file(path)
	if parsed.is_empty():
		parsed = _read_file(path + ".bak")
		if not parsed.is_empty():
			last_load_result = "backup"
	if parsed.is_empty() and FileAccess.file_exists(path) and last_load_result == "new":
		last_load_result = "defaults"
	if not parsed.is_empty():
		if parsed.get("_future", false):
			last_load_result = "future"
		else:
			_merge_into(data, parsed["data"])
			if last_load_result == "new":
				last_load_result = "ok"
	elif FileAccess.file_exists(legacy_path):
		var legacy := _read_json(legacy_path)
		if not legacy.is_empty():
			_copy_file(legacy_path, legacy_path + ".v1.bak")
			_merge_into(data, legacy)
			last_load_result = "migrated"
	_migrate(data)
	_sanitize(data)
	changed.emit()


## Returns {"data": Dictionary} for a valid file, {"_future": true} for a newer format, or {}.
func _read_file(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	f.close()
	var nl := text.find("\n")
	if nl < 0 or not text.begins_with(MAGIC):
		return {}
	var header := text.substr(0, nl).split(" ")
	if header.size() != 2 or not header[0].begins_with(MAGIC):
		return {}
	var body := text.substr(nl + 1)
	var version_text := String(header[0]).trim_prefix(MAGIC)
	if not version_text.is_valid_int():
		return {}
	var version := version_text.to_int()
	if version > FORMAT_VERSION:
		_copy_file(p, p + ".future")
		return {"_future": true}
	if body.sha256_text() != header[1]:
		_copy_file(p, p + ".corrupt")
		return {}
	var parsed: Variant = JSON.parse_string(body)
	if not (parsed is Dictionary):
		return {}
	return {"data": parsed}


func _read_json(p: String) -> Dictionary:
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}


func _copy_file(from: String, to: String) -> void:
	var src := FileAccess.open(from, FileAccess.READ)
	if src == null:
		return
	var bytes := src.get_buffer(src.get_length())
	src.close()
	var dst := FileAccess.open(to, FileAccess.WRITE)
	if dst != null:
		dst.store_buffer(bytes)
		dst.close()


## Upgrades older data in place. Never deletes progress.
static func _migrate(d: Dictionary) -> void:
	var v := int(d.get("version", 1))
	if v < 2:
		# v1 stored theme / pulse_fx in settings; v2 keeps equipment in the inventory.
		var s: Dictionary = d["settings"]
		if s.has("theme") and Cosmetics.THEMES.has(String(s["theme"])):
			d["inventory"]["equipped"]["theme"] = String(s["theme"])
		if s.has("pulse_fx"):
			var fx := String(s["pulse_fx"])
			d["inventory"]["equipped"]["pulse_fx"] = "classic_fx" if fx == "classic" else fx
		s.erase("theme")
		s.erase("pulse_fx")
	d["version"] = FORMAT_VERSION


## Clamps values into valid ranges and drops entries of the wrong type, so that a hand-edited or
## damaged file cannot crash the game or produce negative numbers.
static func _sanitize(d: Dictionary) -> void:
	for k in d["stats"]:
		var v: Variant = d["stats"][k]
		if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
			if k != "last_daily":
				d["stats"][k] = maxf(0.0, float(v)) if typeof(d["stats"][k]) == TYPE_FLOAT else maxi(0, int(v))
	for m in d["highscores"]:
		d["highscores"][m] = maxi(0, int(d["highscores"][m]))
	d["xp"] = maxi(0, int(d["xp"]))
	var s: Dictionary = d["settings"]
	s["music"] = clampf(float(s["music"]), 0.0, 1.0)
	s["sfx"] = clampf(float(s["sfx"]), 0.0, 1.0)
	if not (String(s["perf"]) in ["auto", "high", "low"]):
		s["perf"] = "auto"
	d["inventory"]["coins"] = maxi(0, int(d["inventory"]["coins"]))
	var owned: Dictionary = {}
	for id in d["inventory"]["owned"]:
		if Cosmetics.ITEMS.has(id):
			owned[id] = true
	d["inventory"]["owned"] = owned
	for cat in Cosmetics.CATEGORIES:
		var eq: String = String(d["inventory"]["equipped"].get(cat, ""))
		var it := Cosmetics.item(eq)
		if it.is_empty() or it["cat"] != cat:
			d["inventory"]["equipped"][cat] = Cosmetics.DEFAULTS[cat]
	for id in d["achievements"].keys():
		d["achievements"][id] = true
	for id in d["challenges"].keys():
		d["challenges"][id] = clampi(int(d["challenges"][id]), 0, 3)
	var rw: Dictionary = d["rewards"]
	rw["streak"] = maxi(0, int(rw["streak"]))
	rw["freezes"] = clampi(int(rw["freezes"]), 0, Progression.MAX_FREEZES)
	if not (d["resume"] is Dictionary):
		d["resume"] = {}
	for key in d["entitlements"]["products"].keys():
		if not PurchaseService.PRODUCTS.has(key):
			d["entitlements"]["products"].erase(key)


# ---- saving ----------------------------------------------------------------------------------------------

## Writes atomically: temp file, verified read-back, previous file kept as .bak, then rename.
## Returns false if the write could not be completed (the old file is then still intact).
func save() -> bool:
	var body := JSON.stringify(data)
	var text := "%s%d %s\n%s" % [MAGIC, FORMAT_VERSION, body.sha256_text(), body]
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Pulse Pop: could not open save file for writing")
		return false
	f.store_string(text)
	f.close()
	if _read_file(tmp).is_empty():
		push_warning("Pulse Pop: save verification failed, keeping previous file")
		DirAccess.remove_absolute(tmp)
		return false
	if FileAccess.file_exists(path):
		_copy_file(path, path + ".bak")
	return DirAccess.rename_absolute(tmp, path) == OK


func reset_all() -> void:
	data = default_data()
	save()
	changed.emit()


func setting(key: String) -> Variant:
	return data["settings"][key]


func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	save()
	changed.emit()


func equipped(category: String) -> String:
	return Inventory.equipped(data, category)


func equip(id: String) -> bool:
	var ok := Inventory.equip(data, id)
	if ok:
		save()
		changed.emit()
	return ok


# ---- progression -------------------------------------------------------------------------------------------

static func level_for_xp(xp: int) -> int:
	return int(sqrt(float(xp) / 100.0)) + 1


static func xp_for_level(level: int) -> int:
	return (level - 1) * (level - 1) * 100


func level() -> int:
	return level_for_xp(int(data["xp"]))


## 0..1 progress inside the current level.
func level_progress() -> float:
	var lv := level()
	var lo := xp_for_level(lv)
	var hi := xp_for_level(lv + 1)
	return clampf(float(int(data["xp"]) - lo) / float(hi - lo), 0.0, 1.0)


static func day_number() -> int:
	return int(Time.get_unix_time_from_system()) / 86400


static func daily_seed(day: int) -> int:
	return (day * 2654435761 + 12345) % 2147483647


func refresh_day(day: int = -1) -> void:
	if day < 0:
		day = day_number()
	var eff := Progression.effective_day(data, day)
	data["rewards"]["max_day_seen"] = eff
	Progression.refresh_quests(data, eff)
	Progression.ensure_season(data, eff)


## Records a finished run. `run` keys: mode, score, pulses, cleared, chain, duration, perfect, specials,
## day (daily), challenge (id), won (bool), stars, today (optional UTC day). Returns a summary.
func record_run(run: Dictionary) -> Dictionary:
	var today := int(run.get("today", day_number()))
	refresh_day(today)
	today = Progression.effective_day(data, today)
	var stats: Dictionary = data["stats"]
	var mode: String = run["mode"]
	var score: int = maxi(0, int(run["score"]))
	var gained_xp := 20 + score / 50 + int(run.get("chain", 0)) * 10
	var coins := mini(50, 5 + score / 200)
	var new_best := false
	stats["rounds"] += 1
	stats["pulses"] += int(run["pulses"])
	stats["cleared"] += int(run["cleared"])
	stats["total_score"] += score
	stats["total_time"] += float(run["duration"])
	stats["longest_run"] = maxf(float(stats["longest_run"]), float(run["duration"]))
	stats["perfect_total"] += int(run.get("perfect", 0))
	stats["specials"] += int(run.get("specials", 0))
	if score > int(stats["best_score"]):
		stats["best_score"] = score
	if int(run.get("chain", 0)) > int(stats["best_chain"]):
		stats["best_chain"] = int(run["chain"])
	match mode:
		"classic", "time_attack", "endless":
			if score > int(data["highscores"][mode]):
				data["highscores"][mode] = score
				new_best = true
				gained_xp += 25
			if mode == "endless":
				stats["endless_best_pulses"] = maxi(int(stats["endless_best_pulses"]), int(run["pulses"]))
			if mode == "time_attack":
				stats["time_best"] = maxi(int(stats["time_best"]), score)
		"daily":
			var day: int = int(run["day"])
			var key := str(day)
			if score > int(data["daily_scores"].get(key, 0)):
				data["daily_scores"][key] = score
				new_best = true
			stats["daily_played"] += 1
			gained_xp += 50
			var last: int = int(stats["last_daily"])
			if last == day:
				pass
			elif last == day - 1:
				stats["daily_streak"] += 1
			else:
				stats["daily_streak"] = 1
			stats["last_daily"] = day
			stats["best_streak"] = maxi(int(stats["best_streak"]), int(stats["daily_streak"]))
		"challenge":
			if bool(run.get("won", false)):
				var cid := str(int(run["challenge"]))
				var old_stars: int = int(data["challenges"].get(cid, 0))
				var stars: int = int(run["stars"])
				if old_stars == 0:
					stats["challenges_won"] += 1
					gained_xp += 30
					coins += 20
				if stars > old_stars:
					data["challenges"][cid] = stars
				gained_xp += stars * 10
	Inventory.add_coins(data, coins)
	data["xp"] = int(data["xp"]) + gained_xp
	Progression.add_season_xp(data, today, gained_xp)
	Progression.apply_run(data, {"rounds": 1, "score": score, "cleared": int(run["cleared"]), "chain": int(run.get("chain", 0)),
		"specials": int(run.get("specials", 0)), "perfect": int(run.get("perfect", 0)), "daily": 1 if mode == "daily" else 0,
		"challenge": 1 if bool(run.get("won", false)) and mode == "challenge" else 0, "pulses": int(run["pulses"])})
	var unlocked: Array = []
	for pass_number in 2:
		for a in Achievements.newly_unlocked(_achievement_stats(), data["achievements"]):
			data["achievements"][a[0]] = true
			data["xp"] = int(data["xp"]) + 15
			Inventory.add_coins(data, Achievements.reward(a[0]))
			unlocked.append(a)
	stats["level"] = level()
	clear_resume()
	save()
	changed.emit()
	return {"new_best": new_best, "xp": gained_xp, "coins": coins, "unlocked": unlocked, "level": level()}


func _achievement_stats() -> Dictionary:
	var s: Dictionary = data["stats"].duplicate()
	s["level"] = level()
	return s


# ---- resume an interrupted round ---------------------------------------------------------------------------

func store_resume(mode: String, opts: Dictionary, game_state: Dictionary, elapsed: float, time_left: float) -> void:
	data["resume"] = {"mode": mode, "opts": opts, "game": game_state, "elapsed": elapsed, "time_left": time_left}
	save()


func clear_resume() -> void:
	if not data["resume"].is_empty():
		data["resume"] = {}


func has_resume() -> bool:
	return not data["resume"].is_empty() and data["resume"].has("game")


# ---- merge helper ---------------------------------------------------------------------------------------------

static func _merge_into(target: Dictionary, source: Dictionary) -> void:
	for k in source:
		if target.has(k) and target[k] is Dictionary and source[k] is Dictionary:
			if target[k].is_empty() or k in ["owned", "daily_scores", "achievements", "challenges", "claimed", "resume", "products", "transactions"]:
				target[k] = source[k].duplicate(true)
			else:
				_merge_into(target[k], source[k])
		elif target.has(k) and typeof(target[k]) != typeof(source[k]):
			# JSON turns ints into floats; accept number <-> number, ignore other type changes.
			if typeof(target[k]) in [TYPE_INT, TYPE_FLOAT] and typeof(source[k]) in [TYPE_INT, TYPE_FLOAT]:
				target[k] = int(source[k]) if typeof(target[k]) == TYPE_INT else float(source[k])
		elif not target.has(k) and k in ["theme", "pulse_fx"]:
			target[k] = source[k]
		else:
			target[k] = source[k]
