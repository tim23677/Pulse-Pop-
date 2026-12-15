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
const MODES := [
	"classic",
	"daily",
	"time_attack",
	"endless",
	"zen",
	"survival",
	"challenge",
	"boss",
	"event"
]
## Same limit as the leaderboard, so that every round that can be submitted can also be watched again.
const MAX_REPLAY_TAPS := OnlineService.MAX_LOG_ENTRIES
## Only today's entry matters to the rules; the rest is history, kept for a good year.
const MAX_DAILY_SCORES := 400
## Owned products are stored separately; transaction ids only guard against applying one twice.
const MAX_TRANSACTIONS := 100

var path := "user://pulse_pop_save.dat"
var legacy_path := "user://pulse_pop_save.json"
var data: Dictionary = {}
## Describes what the last load did: "new", "ok", "migrated", "backup", "defaults", "future".
var last_load_result := "new"
## True while the file on disk comes from a newer version of the game. It is then never replaced.
var read_only := false


func _ready() -> void:
	load_data()


static func default_data() -> Dictionary:
	return {
		"version": FORMAT_VERSION,
		"settings":
		{
			"music": 0.5,
			"sfx": 0.8,
			"mute": false,
			"vibration": true,
			"low_fx": false,
			"move_preview": true,
			"chain_preview": false,
			"reduce_motion": false,
			"perf": "auto",
			"analytics_consent": false,
			"ads_consent": false,
			"crash_consent": false,
			"reminder": false,
			"age_group": "",
			"tutorial_done": false,
			"language": "auto",
			"colorblind": false,
			"high_contrast": false,
			"text_scale": 1.0
		},
		"stats":
		{
			"rounds": 0,
			"pulses": 0,
			"cleared": 0,
			"total_score": 0,
			"best_score": 0,
			"best_chain": 0,
			"total_time": 0.0,
			"longest_run": 0.0,
			"challenges_won": 0,
			"perfect_total": 0,
			"specials": 0,
			"daily_streak": 0,
			"best_streak": 0,
			"daily_played": 0,
			"last_daily": -1,
			"endless_best_pulses": 0,
			"time_best": 0,
			"level": 1,
			"best_pulse": 0,
			"zen_rounds": 0,
			"survival_best_pulses": 0,
			"bosses_won": 0,
			"great_pulses": 0,
		},
		"highscores": {"classic": 0, "time_attack": 0, "endless": 0, "zen": 0, "survival": 0},
		"bosses": {},
		"events": {},
		"replays": {},
		"chain_counts": {},
		"mastery_paid": 0,
		"daily_scores": {},
		"xp": 0,
		"achievements": {},
		"challenges": {},
		"inventory":
		{
			"coins": 0,
			"owned": {},
			"history": [],
			"equipped":
			{
				"theme": "neon",
				"skin": "classic",
				"background": "orbs",
				"pulse_fx": "classic_fx",
				"particles": "round",
				"frame": "none",
				"combo": "classic_combo"
			}
		},
		"quests": {"daily": {"day": -1, "items": []}, "weekly": {"week": -1, "items": []}},
		"rewards": {"last_claim_day": -1, "streak": 0, "freezes": 0, "max_day_seen": 0},
		"season": {"id": "", "xp": 0, "claimed": {}},
		"review": {"last_ask_day": -1},
		"resume": {},
		"daily_run": {},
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
	read_only = last_load_result == "future"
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


func _copy_file(from: String, to: String) -> bool:
	var src := FileAccess.open(from, FileAccess.READ)
	if src == null:
		return false
	var length := src.get_length()
	var bytes := src.get_buffer(length)
	src.close()
	if bytes.size() != length:
		return false
	var dst := FileAccess.open(to, FileAccess.WRITE)
	if dst == null:
		return false
	var written := dst.store_buffer(bytes)
	dst.close()
	return written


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
	_sanitize_numbers(d)
	_sanitize_settings(d["settings"])
	_sanitize_collections(d)
	_sanitize_quests(d)
	# older versions kept the daily round in the general slot
	if d.get("resume") is Dictionary and d["resume"].get("mode") == "daily":
		d["daily_run"] = d["resume"]
		d["resume"] = {}
	_sanitize_resume(d, "resume")
	_sanitize_resume(d, "daily_run")
	_sanitize_replays(d)
	d["review"] = {"last_ask_day": _int_of(d["review"].get("last_ask_day"), -1, -1, 10000000)}
	var rw: Dictionary = d["rewards"]
	for k in ["last_claim_day", "streak", "freezes", "max_day_seen"]:
		rw[k] = _int_of(
			rw.get(k),
			-1 if k == "last_claim_day" else 0,
			-1 if k == "last_claim_day" else 0,
			1000000
		)
	rw["freezes"] = clampi(int(rw["freezes"]), 0, Progression.MAX_FREEZES)
	var season: Dictionary = d["season"]
	season["id"] = season["id"] if season.get("id") is String else ""
	season["xp"] = _int_of(season.get("xp"), 0, 0, 100000000)
	var claimed: Dictionary = {}
	if season.get("claimed") is Dictionary:
		for key in season["claimed"]:
			var number := String(key).trim_prefix("p")
			if (
				number.is_valid_int()
				and int(number) >= 1
				and int(number) <= Progression.SEASON_TIERS
			):
				claimed[String(key)] = true
	season["claimed"] = claimed
	var ent: Dictionary = d["entitlements"]
	var products: Dictionary = {}
	if ent.get("products") is Dictionary:
		for key in ent["products"]:
			if PurchaseService.PRODUCTS.has(key):
				products[key] = true
	ent["products"] = products
	if not (ent.get("transactions") is Dictionary):
		ent["transactions"] = {}
	d["entitlements"] = {"products": products, "transactions": ent["transactions"]}


static func _int_of(v: Variant, fallback: int, lo: int, hi: int) -> int:
	if typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(v)):
		return clampi(int(v), lo, hi)
	return fallback


static func _sanitize_numbers(d: Dictionary) -> void:
	var defaults := default_data()
	for k in defaults["stats"]:
		var v: Variant = d["stats"].get(k)
		var is_float: bool = typeof(defaults["stats"][k]) == TYPE_FLOAT
		if not (typeof(v) in [TYPE_INT, TYPE_FLOAT]) or not is_finite(float(v)):
			d["stats"][k] = defaults["stats"][k]
		elif k == "last_daily":
			d["stats"][k] = clampi(int(v), -1, 10000000)
		elif is_float:
			d["stats"][k] = clampf(float(v), 0.0, 1.0e9)
		else:
			d["stats"][k] = clampi(int(v), 0, 2000000000)
	for m in defaults["highscores"]:
		d["highscores"][m] = _int_of(d["highscores"].get(m), 0, 0, PulseGame.MAX_SCORE)
	d["xp"] = _int_of(d.get("xp"), 0, 0, 1000000000)
	d["inventory"]["coins"] = _int_of(d["inventory"].get("coins"), 0, 0, 1000000000)


static func _sanitize_settings(s: Dictionary) -> void:
	var defaults: Dictionary = default_data()["settings"]
	for k in defaults:
		var v: Variant = s.get(k)
		match typeof(defaults[k]):
			TYPE_BOOL:
				s[k] = v if typeof(v) == TYPE_BOOL else defaults[k]
			TYPE_FLOAT:
				s[k] = (
					float(v)
					if typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(v))
					else defaults[k]
				)
			_:
				s[k] = v if v is String else defaults[k]
	s["music"] = clampf(float(s["music"]), 0.0, 1.0)
	s["sfx"] = clampf(float(s["sfx"]), 0.0, 1.0)
	s["text_scale"] = clampf(float(s["text_scale"]), 1.0, 1.5)
	if not (String(s["perf"]) in ["auto", "high", "low"]):
		s["perf"] = "auto"
	if not (String(s["language"]) in Loc.LANGUAGES):
		s["language"] = "auto"


static func _sanitize_collections(d: Dictionary) -> void:
	var owned: Dictionary = {}
	if d["inventory"].get("owned") is Dictionary:
		for id in d["inventory"]["owned"]:
			if Cosmetics.ITEMS.has(id):
				owned[id] = true
	d["inventory"]["owned"] = owned
	if not (d["inventory"].get("equipped") is Dictionary):
		d["inventory"]["equipped"] = {}
	for cat in Cosmetics.CATEGORIES:
		var eq: String = (
			String(d["inventory"]["equipped"].get(cat, ""))
			if d["inventory"]["equipped"].get(cat) is String
			else ""
		)
		var it := Cosmetics.item(eq)
		if it.is_empty() or it["cat"] != cat:
			d["inventory"]["equipped"][cat] = Cosmetics.DEFAULTS[cat]
	var known := {}
	for a in Achievements.LIST:
		known[a[0]] = true
	var ach: Dictionary = {}
	if d.get("achievements") is Dictionary:
		for id in d["achievements"]:
			if known.has(id):
				ach[id] = true
	d["achievements"] = ach
	var ch: Dictionary = {}
	if d.get("challenges") is Dictionary:
		for id in d["challenges"]:
			if (
				String(id).is_valid_int()
				and int(String(id)) >= 1
				and int(String(id)) <= Challenges.COUNT
			):
				ch[String(id)] = _int_of(d["challenges"][id], 0, 0, 3)
	d["challenges"] = ch
	var bosses: Dictionary = {}
	if d.get("bosses") is Dictionary:
		for id in d["bosses"]:
			if (
				String(id).is_valid_int()
				and int(String(id)) >= 1
				and int(String(id)) <= Bosses.COUNT
			):
				bosses[String(id)] = _int_of(d["bosses"][id], 0, 0, 3)
	d["bosses"] = bosses
	var events: Dictionary = {}
	var key_format := RegEx.create_from_string("^[wms][0-9]{1,6}$")
	if d.get("events") is Dictionary:
		for id in d["events"]:
			if key_format.search(String(id)) != null:
				events[String(id)] = _int_of(d["events"][id], 0, 0, 3)
	d["events"] = events
	var history: Array = []
	if d["inventory"].get("history") is Array:
		for entry in d["inventory"]["history"]:
			if entry is Dictionary and entry.get("id") is String and Cosmetics.ITEMS.has(entry["id"]):
				history.append(
					{
						"id": entry["id"],
						"day": _int_of(entry.get("day"), 0, 0, 10000000),
						"price": _int_of(entry.get("price"), 0, 0, 1000000000)
					}
				)
	d["inventory"]["history"] = history.slice(-Inventory.MAX_HISTORY)
	var daily: Dictionary = {}
	if d.get("daily_scores") is Dictionary:
		for day in d["daily_scores"]:
			if String(day).is_valid_int():
				daily[String(day)] = _int_of(d["daily_scores"][day], 0, 0, PulseGame.MAX_SCORE)
	d["daily_scores"] = daily
	_trim(d)
	var chains: Dictionary = {}
	if d.get("chain_counts") is Dictionary:
		for length in range(2, 7):
			if d["chain_counts"].has(str(length)):
				chains[str(length)] = _int_of(d["chain_counts"][str(length)], 0, 0, 2000000000)
	d["chain_counts"] = chains
	d["mastery_paid"] = _int_of(d.get("mastery_paid"), 0, 0, Mastery.RANKS.size())


static func _trim(d: Dictionary) -> void:
	var days: Array = d["daily_scores"].keys()
	if days.size() > MAX_DAILY_SCORES:
		days.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
		for day in days.slice(0, days.size() - MAX_DAILY_SCORES):
			d["daily_scores"].erase(day)
	var seen: Dictionary = d["entitlements"]["transactions"]
	for tx in seen.keys().slice(0, maxi(0, seen.size() - MAX_TRANSACTIONS)):
		seen.erase(tx)


static func _sanitize_quests(d: Dictionary) -> void:
	var q: Dictionary = d["quests"]
	for scope in ["daily", "weekly"]:
		var key := "day" if scope == "daily" else "week"
		var block: Variant = q.get(scope)
		var valid: bool = (
			block is Dictionary
			and block.get("items") is Array
			and typeof(block.get(key)) in [TYPE_INT, TYPE_FLOAT]
		)
		var items: Array = []
		if valid:
			for it in block["items"]:
				if (
					it is Dictionary
					and it.get("id") is String
					and not Progression.quest_def(it["id"]).is_empty()
				):
					var def := Progression.quest_def(it["id"])
					items.append(
						{
							"id": it["id"],
							"progress": _int_of(it.get("progress"), 0, 0, int(def[4])),
							"claimed": typeof(it.get("claimed")) == TYPE_BOOL and it["claimed"]
						}
					)
		if valid and items.size() == 3:
			q[scope] = {key: int(block[key]), "items": items}
		else:
			q[scope] = {key: -1, "items": []}


static func _sanitize_resume(d: Dictionary, slot: String) -> void:
	var r: Variant = d.get(slot)
	if not (r is Dictionary) or r.is_empty():
		d[slot] = {}
		return
	var ok: bool = (
		r.get("mode") is String
		and String(r["mode"]) in MODES
		and r.get("game") is Dictionary
		and r.get("opts", {}) is Dictionary
	)
	if ok:
		var probe := PulseGame.new()
		ok = probe.from_dict(r["game"])
	if not ok:
		d[slot] = {}
		return
	var opts: Dictionary = {}
	for k in ["level", "day", "great", "ad_used"]:
		if r.get("opts", {}).has(k):
			opts[k] = _int_of(r["opts"][k], 0, 0, 10000000)
	for k in ["duel_seed", "duel_target"]:
		if r.get("opts", {}).has(k):
			opts[k] = _int_of(r["opts"][k], 0, 0, 0x7fffffff)
	d[slot] = {
		"mode": r["mode"],
		"id": _int_of(r.get("id"), 0, 0, 2147483647),
		"opts": opts,
		"game": r["game"],
		"elapsed": float(_int_of(r.get("elapsed"), 0, 0, 100000000)),
		"time_left":
		clampf(
			(
				float(r.get("time_left", 60.0))
				if typeof(r.get("time_left")) in [TYPE_INT, TYPE_FLOAT]
				else 60.0
			),
			0.0,
			600.0
		)
	}


static func _sanitize_replays(d: Dictionary) -> void:
	var out: Dictionary = {}
	if d.get("replays") is Dictionary:
		for mode in d["replays"]:
			var r: Variant = d["replays"][mode]
			if not (
				mode in MODES
				and r is Dictionary
				and r.get("taps") is Array
				and r["taps"].size() <= MAX_REPLAY_TAPS
			):
				continue
			var taps: Array = []
			var ok := true
			for t in r["taps"]:
				if (
					typeof(t) in [TYPE_INT, TYPE_FLOAT]
					and int(t) >= -1
					and int(t) < PulseGame.CELLS
				):
					taps.append(int(t))
				else:
					ok = false
			if ok:
				out[mode] = {
					"seed": _int_of(r.get("seed"), 0, 0, 2147483647),
					"level": _int_of(r.get("level"), 0, 0, 1000),
					"score": _int_of(r.get("score"), 0, 0, PulseGame.MAX_SCORE),
					"taps": taps
				}
	d["replays"] = out


# ---- saving ----------------------------------------------------------------------------------------------


## Writes atomically: temp file, verified read-back, previous file kept as .bak, then rename.
## Returns false if the write could not be completed (the old file is then still intact).
func save() -> bool:
	if read_only:
		push_warning("Pulse Pop: the save file is from a newer version and is left untouched")
		return false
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
	# only a readable file may replace the backup, otherwise a damaged file would destroy it
	if _read_file(path).has("data") and not _rotate_backup():
		push_warning("Pulse Pop: backup failed, keeping previous save")
		DirAccess.remove_absolute(tmp)
		return false
	return DirAccess.rename_absolute(tmp, path) == OK


## Never truncate the last backup if storage runs out during rotation.
func _rotate_backup() -> bool:
	var backup := path + ".bak"
	var staging := backup + ".tmp"
	if _copy_file(path, staging) and _read_file(staging).has("data"):
		if DirAccess.rename_absolute(staging, backup) == OK:
			return true
	if FileAccess.file_exists(staging):
		DirAccess.remove_absolute(staging)
	return false


func reset_all() -> void:
	read_only = false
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


## Local clock time at which the UTC day (Daily board and streak) changes; `bias_minutes` is the offset to UTC.
static func day_change_clock(bias_minutes: int) -> String:
	var minute := posmod(bias_minutes, 1440)
	return "%02d:%02d" % [minute / 60, minute % 60]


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
	# the seed of a duel is known in advance, so it sets no record
	var duel := bool(run.get("duel", false))
	var event_coins := 0
	var items: Array = []
	# Daily Pulse: one try per day counts, later rounds on the same board are practice
	var practice: bool = mode == "daily" and data["daily_scores"].has(str(int(run["day"])))
	stats["rounds"] += 1
	stats["pulses"] += int(run["pulses"])
	stats["cleared"] += int(run["cleared"])
	stats["total_score"] += score
	stats["total_time"] += float(run["duration"])
	stats["longest_run"] = maxf(float(stats["longest_run"]), float(run["duration"]))
	stats["perfect_total"] += int(run.get("perfect", 0))
	stats["specials"] += int(run.get("specials", 0))
	if score > int(stats["best_score"]) and not duel:
		stats["best_score"] = score
	if int(run.get("chain", 0)) > int(stats["best_chain"]) and not duel:
		stats["best_chain"] = int(run["chain"])
	stats["best_pulse"] = maxi(int(stats["best_pulse"]), 0 if duel else int(run.get("best_pulse", 0)))
	stats["great_pulses"] += int(run.get("great_pulses", 0))
	match "duel" if duel else mode:
		"classic", "time_attack", "endless", "zen", "survival":
			if score > int(data["highscores"][mode]):
				data["highscores"][mode] = score
				new_best = true
				gained_xp += 25
				_store_replay(mode, run)
			if mode == "zen":
				stats["zen_rounds"] += 1
			if mode == "survival":
				# 5 coins for every ten pulses survived
				coins += mini(50, int(run["pulses"]) / 10 * 5)
				stats["survival_best_pulses"] = maxi(
					int(stats["survival_best_pulses"]), int(run["pulses"])
				)
			if mode == "endless":
				stats["endless_best_pulses"] = maxi(
					int(stats["endless_best_pulses"]), int(run["pulses"])
				)
			if mode == "time_attack":
				stats["time_best"] = maxi(int(stats["time_best"]), score)
		"daily":
			if not practice:
				var day: int = int(run["day"])
				data["daily_scores"][str(day)] = score
				_trim(data)
				new_best = score > 0
				stats["daily_played"] += 1
				gained_xp += 50
				var last: int = int(stats["last_daily"])
				# an older board finished late must not move the streak back
				if day > last:
					stats["daily_streak"] = int(stats["daily_streak"]) + 1 if last == day - 1 else 1
					stats["last_daily"] = day
				stats["best_streak"] = maxi(int(stats["best_streak"]), int(stats["daily_streak"]))
		"event":
			if bool(run.get("won", false)):
				var kind := String(run.get("event_kind", "weekly"))
				var id := String(run.get("event", ""))
				# only the running event pays, and only the first win
				if Events.KINDS.has(kind) and id == Events.current(kind, today)["id"]:
					if not data["events"].has(id):
						event_coins = int(Events.REWARDS[kind]["coins"])
						coins += event_coins
						gained_xp += int(Events.REWARDS[kind]["xp"])
					data["events"][id] = maxi(int(data["events"].get(id, 0)), int(run["stars"]))
					var item := Events.reward_item(kind, today)
					if item != "" and Inventory.grant(data, item):
						items.append(item)
		"boss":
			if bool(run.get("won", false)):
				var bid := str(int(run["challenge"]))
				var old_boss: int = int(data["bosses"].get(bid, 0))
				if old_boss == 0:
					stats["bosses_won"] += 1
					gained_xp += 60
					coins += 40
				data["bosses"][bid] = maxi(old_boss, int(run["stars"]))
				var trophy := Bosses.reward_item(int(run["challenge"]))
				if trophy != "" and Inventory.grant(data, trophy):
					items.append(trophy)
				gained_xp += int(run["stars"]) * 15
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
	var ranks := Mastery.record(data, run.get("chain_hist", []))
	var level_before := level()
	Inventory.add_coins(data, coins)
	data["xp"] = int(data["xp"]) + gained_xp
	Progression.add_season_xp(data, today, gained_xp)
	Progression.apply_run(
		data,
		{
			"rounds": 1,
			"score": score,
			"cleared": int(run["cleared"]),
			"chain": int(run.get("chain", 0)),
			"specials": int(run.get("specials", 0)),
			"perfect": int(run.get("perfect", 0)),
			"daily": 1 if mode == "daily" and not practice else 0,
			"challenge": 1 if bool(run.get("won", false)) and mode == "challenge" else 0,
			"pulses": int(run["pulses"])
		}
	)
	var unlocked: Array = []
	for pass_number in 2:
		for a in Achievements.newly_unlocked(achievement_stats(), data["achievements"]):
			data["achievements"][a[0]] = true
			data["xp"] = int(data["xp"]) + 15
			Inventory.add_coins(data, Achievements.reward(a[0]))
			unlocked.append(a)
	stats["level"] = level()
	drop_round(mode, int(run.get("resume_id", 0)))
	save()
	changed.emit()
	return {
		"new_best": new_best,
		"xp": gained_xp,
		"coins": coins,
		"unlocked": unlocked,
		"level": level(),
		"practice": practice,
		"event_coins": event_coins,
		"leveled_up": level() > level_before,
		"mastery_ranks": ranks,
		"items": items
	}


## Keeps the tap list of a personal best so that it can be watched again (up to MAX_REPLAY_TAPS moves).
func _store_replay(mode: String, run: Dictionary) -> void:
	var taps: Variant = run.get("taps")
	if taps is Array and not taps.is_empty() and taps.size() <= MAX_REPLAY_TAPS:
		data["replays"][mode] = {
			"seed": int(run.get("seed", 0)),
			"level": int(run.get("challenge", 0)),
			"score": int(run["score"]),
			"taps": taps.duplicate()
		}


## Stats as the achievements see them (the level is derived from XP).
func achievement_stats() -> Dictionary:
	var s: Dictionary = data["stats"].duplicate()
	s["level"] = level()
	return s


# ---- resume an interrupted round ---------------------------------------------------------------------------
# Two slots: "resume" for the one saved round offered in the menu, "daily_run" for the ranked daily try, so that
# playing something else can never reset it. A round is identified by the id it was started with.


static func _slot_of(mode: String) -> String:
	return "daily_run" if mode == "daily" else "resume"


func store_resume(
	mode: String,
	opts: Dictionary,
	game_state: Dictionary,
	elapsed: float,
	time_left: float,
	id: int = 0
) -> void:
	data[_slot_of(mode)] = {
		"mode": mode,
		"id": id,
		"opts": opts,
		"game": game_state,
		"elapsed": elapsed,
		"time_left": time_left
	}
	save()


## Stores the running round after every move, so that a killed app loses nothing. A saved round that belongs to
## another game is left alone; only leaving the app or SAVE AND LEAVE replaces it.
func autosave_resume(
	mode: String,
	opts: Dictionary,
	game_state: Dictionary,
	elapsed: float,
	time_left: float,
	id: int = 0
) -> void:
	if mode != "daily" and has_resume() and int(data["resume"].get("id", 0)) != id:
		return
	store_resume(mode, opts, game_state, elapsed, time_left, id)


## Forgets the stored round with this id. Returns true if there was one.
func drop_round(mode: String, id: int) -> bool:
	var slot := _slot_of(mode)
	var r: Dictionary = data[slot]
	if r.is_empty() or String(r.get("mode", "")) != mode or int(r.get("id", 0)) != id:
		return false
	data[slot] = {}
	return true


## The interrupted daily round of `day`, or {}.
func daily_round(day: int) -> Dictionary:
	var r: Dictionary = data["daily_run"]
	if r.is_empty() or not r.has("game") or int(r.get("opts", {}).get("day", -1)) != day:
		return {}
	return r


func has_resume() -> bool:
	return not data["resume"].is_empty() and data["resume"].has("game")


# ---- merge helper ---------------------------------------------------------------------------------------------


static func _merge_into(target: Dictionary, source: Dictionary) -> void:
	for k in source:
		if target.has(k) and target[k] is Dictionary and source[k] is Dictionary:
			if (
				target[k].is_empty()
				or (
					k
					in [
						"owned",
						"daily_scores",
						"achievements",
						"challenges",
						"claimed",
						"resume",
						"daily_run",
						"products",
						"transactions",
						"bosses",
						"events",
						"replays",
						"chain_counts"
					]
				)
			):
				target[k] = source[k].duplicate(true)
			else:
				_merge_into(target[k], source[k])
		elif target.has(k) and typeof(target[k]) != typeof(source[k]):
			# JSON turns ints into floats; accept number <-> number, ignore other type changes.
			if (
				typeof(target[k]) in [TYPE_INT, TYPE_FLOAT]
				and typeof(source[k]) in [TYPE_INT, TYPE_FLOAT]
			):
				target[k] = int(source[k]) if typeof(target[k]) == TYPE_INT else float(source[k])
		elif not target.has(k) and k in ["theme", "pulse_fx"]:
			target[k] = source[k]
		else:
			target[k] = source[k]
