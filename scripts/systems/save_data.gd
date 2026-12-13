class_name SaveStore
extends Node
## Local persistence (autoload "Save"). Everything is stored in one JSON file, no account needed.
## Nothing here ever touches the network.

signal changed

const VERSION := 1
const MODES := ["classic", "daily", "time_attack", "endless", "challenge"]

var path := "user://pulse_pop_save.json"
var data: Dictionary = {}


func _ready() -> void:
	load_data()


static func default_data() -> Dictionary:
	return {
		"version": VERSION,
		"settings": {"music": 0.5, "sfx": 0.8, "mute": false, "vibration": true, "low_fx": false, "theme": "neon", "pulse_fx": "classic"},
		"stats": {
			"rounds": 0, "pulses": 0, "cleared": 0, "total_score": 0, "best_score": 0, "best_chain": 0,
			"total_time": 0.0, "longest_run": 0.0, "challenges_won": 0, "perfect_total": 0,
			"daily_streak": 0, "best_streak": 0, "daily_played": 0, "last_daily": -1,
			"endless_best_pulses": 0, "time_best": 0,
		},
		"highscores": {"classic": 0, "time_attack": 0, "endless": 0},
		"daily_scores": {},
		"xp": 0,
		"achievements": {},
		"challenges": {},
	}


func load_data() -> void:
	data = default_data()
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_merge_into(data, parsed)
	changed.emit()


func save() -> void:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Pulse Pop: could not write save file")
		return
	f.store_string(JSON.stringify(data))
	f.close()
	DirAccess.rename_absolute(tmp, path)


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


# ---- progression --------------------------------------------------------------------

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


## Records a finished run. `run` keys: mode, score, pulses, cleared, chain, duration, perfect,
## day (daily), challenge (id), won (bool), stars. Returns a summary for the Game Over screen.
func record_run(run: Dictionary) -> Dictionary:
	var stats: Dictionary = data["stats"]
	var mode: String = run["mode"]
	var score: int = int(run["score"])
	var gained_xp := 20 + score / 50 + int(run.get("chain", 0)) * 10
	var new_best := false
	stats["rounds"] += 1
	stats["pulses"] += int(run["pulses"])
	stats["cleared"] += int(run["cleared"])
	stats["total_score"] += score
	stats["total_time"] += float(run["duration"])
	stats["longest_run"] = maxf(float(stats["longest_run"]), float(run["duration"]))
	stats["perfect_total"] += int(run.get("perfect", 0))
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
			var prev: int = int(data["daily_scores"].get(key, 0))
			if score > prev:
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
				if stars > old_stars:
					data["challenges"][cid] = stars
				gained_xp += stars * 10
	data["xp"] = int(data["xp"]) + gained_xp
	stats["level"] = level()
	var unlocked: Array = Achievements.newly_unlocked(_achievement_stats(), data["achievements"])
	for a in unlocked:
		data["achievements"][a[0]] = true
		data["xp"] = int(data["xp"]) + 15
	stats["level"] = level()
	var more: Array = Achievements.newly_unlocked(_achievement_stats(), data["achievements"])
	for a in more:
		data["achievements"][a[0]] = true
		unlocked.append(a)
	save()
	changed.emit()
	return {"new_best": new_best, "xp": gained_xp, "unlocked": unlocked, "level": level()}


func _achievement_stats() -> Dictionary:
	var s: Dictionary = data["stats"].duplicate()
	s["level"] = level()
	return s


# ---- merge helper ---------------------------------------------------------------------

static func _merge_into(target: Dictionary, source: Dictionary) -> void:
	for k in source:
		if target.has(k) and target[k] is Dictionary and source[k] is Dictionary:
			_merge_into(target[k], source[k])
		elif target.has(k) and typeof(target[k]) != typeof(source[k]):
			# JSON turns ints into floats; accept number <-> number, ignore other type changes.
			if typeof(target[k]) in [TYPE_INT, TYPE_FLOAT] and typeof(source[k]) in [TYPE_INT, TYPE_FLOAT]:
				target[k] = int(source[k]) if typeof(target[k]) == TYPE_INT else float(source[k])
		else:
			target[k] = source[k]
