class_name Bosses
extends RefCounted
## Five boss boards. Each one changes a rule of the board in a way the player has to plan around. The goals are
## checked like challenge goals. All five are available from the start.

const COUNT := 5
const NAMES := ["The Narrow Wave", "Stone Garden", "Mirror Court", "Storm Front", "The Last Pulse"]
const RULES := [
	"Pulses only reach 2 cells.",
	"Many special stones, few pulses.",
	"Only 3 colours, but each pulse is precious.",
	"Stones spawn fast: 5 per pulse.",
	"No undo, no refunds, high score target.",
]


static func get_level(number: int) -> Dictionary:
	var n := clampi(number, 1, COUNT)
	var cfg := {}
	var goal := {}
	match n:
		1:
			cfg = {"range": 2, "colors": 4, "pulses": 18, "fill": 24, "special_rate": 0}
			goal = {"type": "cleared", "value": 24}
		2:
			cfg = {
				"colors": 5,
				"pulses": 10,
				"fill": 26,
				"special_rate": 45,
				"special_after": 0,
				"special_weights2": PulseGame.NEW_SPECIAL_WEIGHTS.duplicate()
			}
			goal = {"type": "score", "value": 700}
		3:
			cfg = {"colors": 3, "pulses": 12, "fill": 22, "special_rate": 0}
			goal = {"type": "chain", "value": 3}
		4:
			cfg = {
				"colors": 5,
				"pulses": 12,
				"spawn": 5,
				"fill": 20,
				"special_rate": 10,
				"special_after": 1
			}
			goal = {"type": "cleared", "value": 40}
		_:
			cfg = {
				"colors": 5, "pulses": 12, "undo": 0, "bonus": false, "fill": 26, "special_rate": 8
			}
			goal = {"type": "score", "value": 900}
	return {
		"id": n,
		"name": NAMES[n - 1],
		"rule": RULES[n - 1],
		"seed": 9100 + n * 53,
		"cfg": cfg,
		"goal": goal
	}


static func goal_met(level: Dictionary, game: PulseGame) -> bool:
	return Challenges.goal_met(level, game)


static func describe(level: Dictionary) -> String:
	return "%s %s" % [Loc.t(String(level["rule"])), Challenges.describe(level)]


## Cosmetic trophy for the first win against a boss.
static func reward_item(n: int) -> String:
	var id := "boss_%d" % n
	return id if Cosmetics.ITEMS.has(id) else ""
