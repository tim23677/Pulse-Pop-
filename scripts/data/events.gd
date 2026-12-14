class_name Events
extends RefCounted
## Time limited events, fully offline: a weekly event with its own board rules and a boss event that changes
## every 28 days. Everything is derived from the day number, so there is nothing to download. A reward is paid
## once per event (see SaveStore.record_run). The rules core is used unchanged, only its configuration differs.

const KINDS := ["weekly", "monthly"]
const MONTH_DAYS := 28
const REWARDS := {"weekly": {"coins": 150, "xp": 60}, "monthly": {"coins": 300, "xp": 120}}
const WEEKLY: Array = [
	{
		"name": "Bomb Week",
		"rule": "Many bombs on the board.",
		"cfg": {"pulses": 14, "special_rate": 35, "special_after": 0, "special_weights": [1, 0, 0, 0, 0]},
		"goal": {"type": "score", "value": 900}
	},
	{
		"name": "Long Wave",
		"rule": "Pulses reach 6 cells.",
		"cfg": {"pulses": 14, "range": 6},
		"goal": {"type": "cleared", "value": 45}
	},
	{
		"name": "Three Colours",
		"rule": "Only 3 colours and 10 pulses.",
		"cfg": {"pulses": 10, "colors": 3},
		"goal": {"type": "chain", "value": 3}
	},
	{
		"name": "Frost Days",
		"rule": "Time and freeze stones appear often.",
		"cfg":
		{
			"pulses": 14,
			"special_rate": 30,
			"special_after": 0,
			"special_weights": [0, 0, 0, 0, 0],
			"special_weights2": [0, 0, 2, 3, 0]
		},
		"goal": {"type": "score", "value": 600}
	},
]


## Number of the running week or boss period on `day`.
static func period(kind: String, day: int) -> int:
	if kind == "weekly":
		return maxi(0, Progression.week_number(day))
	return maxi(0, (day - Progression.EPOCH_DAY) / MONTH_DAYS)


static func days_left(kind: String, day: int) -> int:
	var length := 7 if kind == "weekly" else MONTH_DAYS
	return length - posmod(day - Progression.EPOCH_DAY, length)


static func id_of(kind: String, number: int) -> String:
	return ("w%d" if kind == "weekly" else "m%d") % number


## The level of one event, in the same shape as a challenge or boss level.
static func get_event(kind: String, number: int) -> Dictionary:
	if kind == "weekly":
		var def: Dictionary = WEEKLY[posmod(number, WEEKLY.size())].duplicate(true)
		def["kind"] = kind
		def["id"] = id_of(kind, number)
		def["seed"] = 31000 + number * 97
		return def
	var boss := Bosses.get_level(posmod(number, Bosses.COUNT) + 1)
	return {
		"kind": "monthly",
		"id": id_of("monthly", number),
		"name": boss["name"],
		"rule": boss["rule"],
		"seed": 52000 + number * 131,
		"cfg": boss["cfg"],
		"goal": boss["goal"]
	}


static func current(kind: String, day: int) -> Dictionary:
	return get_event(kind, period(kind, day))


static func describe(level: Dictionary) -> String:
	return "%s %s" % [Loc.t(String(level["rule"])), Challenges.describe(level)]
