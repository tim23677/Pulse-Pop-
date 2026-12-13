class_name Challenges
extends RefCounted
## 50 hand-parameterised challenge levels. Goals are checked after every pulse.

const COUNT := 50
const COLOR_NAMES := ["Cyan", "Pink", "Orange", "Purple", "Yellow", "Green"]


static func all() -> Array:
	var list: Array = []
	for i in COUNT:
		list.append(get_level(i + 1))
	return list


static func get_level(number: int) -> Dictionary:
	var i := number - 1
	var tier := i / 10
	var cfg := {"colors": 4 + mini(1, tier / 2), "fill": 24 + tier}
	var goal := {}
	match i % 5:
		0:
			goal = {"type": "score", "value": 250 + i * 20}
			cfg["pulses"] = 14
		1:
			goal = {"type": "chain", "value": 2 + (tier + 1) / 2}
			cfg["pulses"] = 16
		2:
			goal = {"type": "color", "color": (i / 5) % 6, "value": 6 + tier * 2}
			cfg["pulses"] = 16
		3:
			goal = {"type": "cleared", "value": 14 + i / 2}
			cfg["pulses"] = 16
		4:
			goal = {"type": "score", "value": 180 + i * 12}
			cfg["pulses"] = maxi(6, 10 - tier)
			cfg["fill"] = 26
	return {"id": number, "seed": 7000 + number * 31, "cfg": cfg, "goal": goal}


static func goal_met(level: Dictionary, game: PulseGame) -> bool:
	var goal: Dictionary = level["goal"]
	match goal["type"]:
		"score":
			return game.score >= int(goal["value"])
		"chain":
			return game.best_chain >= int(goal["value"])
		"color":
			return game.cleared_by_color[int(goal["color"])] >= int(goal["value"])
		"cleared":
			return game.total_cleared >= int(goal["value"])
	return false


static func describe(level: Dictionary) -> String:
	var goal: Dictionary = level["goal"]
	var pulses: int = level["cfg"]["pulses"]
	match goal["type"]:
		"score":
			return "Reach %d points in %d pulses" % [goal["value"], pulses]
		"chain":
			return "Trigger a chain of %d within %d pulses" % [goal["value"], pulses]
		"color":
			return "Pop %d %s stones within %d pulses" % [goal["value"], COLOR_NAMES[int(goal["color"])], pulses]
		"cleared":
			return "Pop %d stones within %d pulses" % [goal["value"], pulses]
	return ""


## 3 stars for finishing with at least half the pulses left, 2 for a quarter, otherwise 1.
static func stars_for(level: Dictionary, game: PulseGame) -> int:
	var total: int = level["cfg"]["pulses"]
	var left := game.pulses_left
	if left * 2 >= total:
		return 3
	if left * 4 >= total:
		return 2
	return 1
