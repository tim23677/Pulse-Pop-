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
	out["resume"] = {}
	return out
