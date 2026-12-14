class_name Challenges
extends RefCounted
## 60 parameterised challenge levels in six chapters. Goals are checked after every pulse.

const COUNT := 60
## Levels whose generated goal had no solution in the solver search (tools/solve_challenges.gd). Value replaces the goal value.
const EASED := {32: 3, 42: 3, 52: 3, 57: 4, 58: 9}
## Colour goals are named by shape: the shape of a stone stays the same in every theme and colour-blind mode.
const SHAPE_NAMES := ["circle", "diamond", "square", "triangle", "hexagon", "star"]


static func all() -> Array:
	var list: Array = []
	for i in COUNT:
		list.append(get_level(i + 1))
	return list


## A level is open once the one before it is won. Levels solved earlier stay open.
static func unlocked(progress: Dictionary, number: int) -> bool:
	return number == 1 or progress.has(str(number - 1)) or progress.has(str(number))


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
			var target_color := (i / 5) % 6
			if target_color >= int(cfg["colors"]):
				target_color %= int(cfg["colors"])  # a colour that is not in play could never be popped
			goal = {"type": "color", "color": target_color, "value": 6 + tier * 2}
			cfg["pulses"] = 16
		3:
			goal = {"type": "cleared", "value": 14 + i / 2}
			cfg["pulses"] = 16
		4:
			goal = {"type": "score", "value": 180 + i * 12}
			cfg["pulses"] = maxi(6, 10 - tier)
			cfg["fill"] = 26
	if EASED.has(number):
		goal["value"] = EASED[number]
	return {"id": number, "seed": 7000 + number * 31, "cfg": cfg, "goal": goal}


## How far the goal is, in the unit of its value.
static func progress(level: Dictionary, game: PulseGame) -> int:
	var goal: Dictionary = level["goal"]
	match goal["type"]:
		"score":
			return game.score
		"chain":
			return game.best_chain
		"color":
			return game.cleared_by_color[int(goal["color"])]
		"cleared":
			return game.total_cleared
	return 0


static func goal_met(level: Dictionary, game: PulseGame) -> bool:
	return progress(level, game) >= int(level["goal"]["value"])


static func describe(level: Dictionary) -> String:
	var goal: Dictionary = level["goal"]
	var pulses: int = level["cfg"]["pulses"]
	match goal["type"]:
		"score":
			return Loc.t("Reach %d points, %d pulses to start") % [goal["value"], pulses]
		"chain":
			return Loc.t("Trigger a chain of %d, %d pulses to start") % [goal["value"], pulses]
		"color":
			return (
				Loc.t("Pop %d stones (shape: %s), %d pulses to start")
				% [goal["value"], Loc.t(String(SHAPE_NAMES[int(goal["color"])])), pulses]
			)
		"cleared":
			return Loc.t("Pop %d stones, %d pulses to start") % [goal["value"], pulses]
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
