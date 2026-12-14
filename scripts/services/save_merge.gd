class_name SaveMerge
extends RefCounted
## Conflict handling for cloud saves. Pure functions on save dictionaries.
## Rule: the save with more XP is the base (so coins and settings are never added together, which would
## duplicate currency). Records, unlocks and ownership are then merged in from the other side so no progress is lost.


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
	for id in other["inventory"]["owned"]:
		out["inventory"]["owned"][id] = true
	for key in [
		"best_score",
		"best_chain",
		"best_streak",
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
