class_name SaveMerge
extends RefCounted
## Conflict handling for cloud saves. Pure functions on save dictionaries.
## Rule: the save with more XP is the base (so coins and settings are never added together, which would
## duplicate currency). Records, unlocks and ownership are then merged in from the other side so no progress is lost.
##
## Per field:
##   coins            base, minus the price of looks only the other side bought (never below 0)
##   inventory.history union, one entry per item, ordered by day
##   equipped, settings base
##   rewards          later claim day; a series continued without knowing the older one is joined;
##                    same day: longer streak, fewer freezes; max_day_seen is the later one
##   daily_streak     same joining rule with last_daily
##   quests           newer day/week wins; same period: best progress, claimed stays claimed
##   replays          per mode the one with the higher score


static func merge(local: Dictionary, remote: Dictionary) -> Dictionary:
	var base: Dictionary = local if int(local["xp"]) >= int(remote["xp"]) else remote
	var other: Dictionary = remote if base == local else local
	var out: Dictionary = base.duplicate(true)
	for m in out["highscores"]:
		out["highscores"][m] = maxi(int(out["highscores"][m]), int(other["highscores"].get(m, 0)))
	for day in other["daily_scores"]:
		out["daily_scores"][day] = maxi(
			int(out["daily_scores"].get(day, 0)), int(other["daily_scores"][day])
		)
	for id in other["achievements"]:
		out["achievements"][id] = true
	for id in other["challenges"]:
		out["challenges"][id] = maxi(
			int(out["challenges"].get(id, 0)), int(other["challenges"][id])
		)
	for id in other["bosses"]:
		out["bosses"][id] = maxi(int(out["bosses"].get(id, 0)), int(other["bosses"][id]))
	for id in other.get("events", {}):
		out["events"][id] = maxi(int(out["events"].get(id, 0)), int(other["events"][id]))
	for length in other.get("chain_counts", {}):
		out["chain_counts"][length] = maxi(
			int(out["chain_counts"].get(length, 0)), int(other["chain_counts"][length])
		)
	out["mastery_paid"] = maxi(int(out.get("mastery_paid", 0)), int(other.get("mastery_paid", 0)))
	# before ownership is united: what the other side paid for and the base does not have yet
	_charge_purchases(out, other)
	for id in other["inventory"]["owned"]:
		out["inventory"]["owned"][id] = true
	out["rewards"] = _merge_rewards(base["rewards"], other["rewards"])
	_merge_daily_streak(out["stats"], other["stats"])
	for scope in ["daily", "weekly"]:
		var key := "day" if scope == "daily" else "week"
		out["quests"][scope] = _merge_quests(base["quests"][scope], other["quests"][scope], key)
	for mode in other.get("replays", {}):
		var theirs: Dictionary = other["replays"][mode]
		if not out["replays"].has(mode) or int(theirs["score"]) > int(out["replays"][mode]["score"]):
			out["replays"][mode] = theirs.duplicate(true)
	for key in [
		"best_score",
		"best_chain",
		"endless_best_pulses",
		"time_best",
		"challenges_won"
	]:
		out["stats"][key] = maxi(int(out["stats"][key]), int(other["stats"][key]))
	for id in other["entitlements"]["products"]:
		out["entitlements"]["products"][id] = true
	for tx in other["entitlements"]["transactions"]:
		out["entitlements"]["transactions"][tx] = other["entitlements"]["transactions"][tx]
	# counters follow the merged records, so that "win all" stays reachable
	for pair in [["challenges", "challenges_won"], ["bosses", "bosses_won"]]:
		var won := 0
		for id in out[pair[0]]:
			if int(out[pair[0]][id]) > 0:
				won += 1
		out["stats"][pair[1]] = maxi(int(out["stats"][pair[1]]), won)
	out["season"] = _merge_season(base.get("season", {}), other.get("season", {}))
	out["resume"] = {}
	out["daily_run"] = {}
	return out


## The newer season wins, whichever save has more XP overall. Within one season nothing is lost or paid twice.
static func _merge_season(a: Dictionary, b: Dictionary) -> Dictionary:
	var ia := _season_number(a)
	var ib := _season_number(b)
	if ia != ib:
		return (a if ia > ib else b).duplicate(true)
	var out := a.duplicate(true)
	if out.is_empty():
		return out
	out["xp"] = maxi(int(a.get("xp", 0)), int(b.get("xp", 0)))
	var claimed: Dictionary = out.get("claimed", {})
	claimed.merge(b.get("claimed", {}))
	out["claimed"] = claimed
	return out


static func _season_number(season: Dictionary) -> int:
	var text := String(season.get("id", "")).trim_prefix("s")
	return int(text) if text.is_valid_int() else -1


static func _charge_purchases(out: Dictionary, other: Dictionary) -> void:
	var inventory: Dictionary = out["inventory"]
	var history: Array = inventory["history"]
	var listed := {}
	for entry in history:
		listed[entry["id"]] = true
	for entry in other["inventory"]["history"]:
		var id: String = entry["id"]
		if not inventory["owned"].has(id) and other["inventory"]["owned"].has(id):
			inventory["coins"] = maxi(0, int(inventory["coins"]) - int(entry["price"]))
		if not listed.has(id):
			listed[id] = true
			history.append(entry.duplicate())
	history.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["day"]) < int(y["day"]))
	inventory["history"] = history.slice(-Inventory.MAX_HISTORY)


## Joins two views of a day series. `newer` is the one with the later day. A longer count there means it already
## builds on the older one. A shorter count that starts no later than the day after the older one ended is the same
## series continued on a device that did not know it, so the older count carries on.
## Returns [count, true if the older series was carried on].
static func _join_series(older_day: int, older_count: int, newer_day: int, newer_count: int) -> Array:
	var contiguous := older_day >= 0 and newer_day - newer_count + 1 <= older_day + 1
	if newer_count < older_count and contiguous:
		return [older_count + (newer_day - older_day), true]
	return [newer_count, false]


static func _merge_rewards(a: Dictionary, b: Dictionary) -> Dictionary:
	var newer := a if int(a["last_claim_day"]) >= int(b["last_claim_day"]) else b
	var older := b if is_same(newer, a) else a
	var out := newer.duplicate(true)
	out["max_day_seen"] = maxi(int(a["max_day_seen"]), int(b["max_day_seen"]))
	if int(a["last_claim_day"]) == int(b["last_claim_day"]):
		out["streak"] = maxi(int(a["streak"]), int(b["streak"]))
		out["freezes"] = mini(int(a["freezes"]), int(b["freezes"]))
		return out
	var joined := _join_series(
		int(older["last_claim_day"]), int(older["streak"]), int(newer["last_claim_day"]), int(newer["streak"])
	)
	out["streak"] = joined[0]
	if joined[1]:
		out["freezes"] = older["freezes"]
	return out


static func _merge_daily_streak(stats: Dictionary, other: Dictionary) -> void:
	var mine := int(stats["last_daily"])
	var theirs := int(other["last_daily"])
	if mine == theirs:
		stats["daily_streak"] = maxi(int(stats["daily_streak"]), int(other["daily_streak"]))
	else:
		var older: Dictionary = stats if mine < theirs else other
		var newer: Dictionary = other if mine < theirs else stats
		var joined := _join_series(
			int(older["last_daily"]), int(older["daily_streak"]), int(newer["last_daily"]), int(newer["daily_streak"])
		)
		stats["daily_streak"] = joined[0]
		stats["last_daily"] = maxi(mine, theirs)
	stats["daily_played"] = maxi(int(stats["daily_played"]), int(other["daily_played"]))
	stats["best_streak"] = maxi(
		maxi(int(stats["best_streak"]), int(other["best_streak"])), int(stats["daily_streak"])
	)


static func _merge_quests(a: Dictionary, b: Dictionary, key: String) -> Dictionary:
	if int(a[key]) != int(b[key]):
		return (a if int(a[key]) > int(b[key]) else b).duplicate(true)
	var out := a.duplicate(true)
	for item in out["items"]:
		for theirs in b["items"]:
			if theirs["id"] == item["id"]:
				item["progress"] = maxi(int(item["progress"]), int(theirs["progress"]))
				item["claimed"] = bool(item["claimed"]) or bool(theirs["claimed"])
	return out
