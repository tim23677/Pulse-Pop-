class_name GameModes
extends RefCounted
## Single source of truth for the rules configuration of every mode. The game, the bots, the tests and the
## server-side replay all derive the configuration from the mode name, so a client never has to be trusted
## to say which rules a score was made under.

const ALL := ["classic", "daily", "time_attack", "endless", "zen", "survival", "challenge", "boss"]
## Modes that keep a personal best in `highscores`.
const SCORED := ["classic", "time_attack", "endless", "zen", "survival"]
## Modes whose rounds can be submitted to online leaderboards (same seed derivation on the server).
const RANKED := ["classic", "daily", "time_attack", "endless", "survival"]
const BOSS_COUNT := 5

const TITLES := {
	"classic": "Classic",
	"daily": "Daily Pulse",
	"time_attack": "Time Attack",
	"endless": "Endless",
	"zen": "Zen",
	"survival": "Survival",
	"challenge": "Challenge",
	"boss": "Boss",
}
const INFO := {
	"classic": "14 pulses. Chains refund pulses.",
	"daily": "One board for everyone, one try per day counts.",
	"time_attack": "60 seconds. Chains add time.",
	"endless": "More colours and stones the longer you last.",
	"zen": "No pressure. Plenty of undo. Plays until no move is left.",
	"survival": "Few pulses, fast ramp. How long do you last?",
	"boss": "Five special boards with their own rules.",
}


static func config(mode: String, level: int = 0) -> Dictionary:
	var new_specials := PulseGame.NEW_SPECIAL_WEIGHTS.duplicate()
	match mode:
		"classic", "daily":
			return {"special_weights2": new_specials}
		"time_attack":
			return {"pulses": 9999, "bonus": false, "special_weights2": new_specials}
		"endless":
			return {"colors": 4, "ramp": true, "pulses": 12, "special_weights2": new_specials}
		"zen":
			return {
				"pulses": 9999,
				"bonus": false,
				"spawn": 2,
				"colors": 4,
				"undo": 9,
				"special_rate": 10,
				"special_weights2": new_specials
			}
		"survival":
			return {
				"colors": 4,
				"ramp": true,
				"ramp_speed": 2,
				"pulses": 8,
				"undo": 0,
				"special_weights2": new_specials
			}
		"challenge":
			return Challenges.get_level(level)["cfg"]
		"boss":
			return Bosses.get_level(level)["cfg"]
	return {}


static func seed_for(mode: String, day: int = 0, level: int = 0, random_seed: int = 0) -> int:
	match mode:
		"daily":
			return SaveStore.daily_seed(day)
		"challenge":
			return int(Challenges.get_level(level)["seed"])
		"boss":
			return int(Bosses.get_level(level)["seed"])
	return random_seed


static func uses_clock(mode: String) -> bool:
	return mode == "time_attack"


static func title(mode: String) -> String:
	return String(TITLES.get(mode, mode))
