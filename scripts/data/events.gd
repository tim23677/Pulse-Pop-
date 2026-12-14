class_name Events
extends RefCounted
## Time limited events, fully offline: a weekly event with its own board rules and a boss event that changes
## every 28 days. Everything is derived from the day number, so there is nothing to download. A reward is paid
## once per event (see SaveStore.record_run). The rules core is used unchanged, only its configuration differs.

const KINDS := ["weekly", "monthly", "seasonal"]
const MONTH_DAYS := 28
const REWARDS := {"weekly": {"coins": 150, "xp": 60}, "monthly": {"coins": 300, "xp": 120}, "seasonal": {"coins": 200, "xp": 100}}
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

## Time of year events. from/to are [month, day], both inclusive. `item` is the exclusive cosmetic.
const SEASONAL: Array = [
	{
		"name": "Winter Lights",
		"rule": "Freeze stones appear often.",
		"from": [12, 1],
		"to": [1, 6],
		"item": "event_winter",
		"cfg":
		{
			"pulses": 16,
			"special_rate": 30,
			"special_after": 0,
			"special_weights": [0, 0, 0, 0, 0],
			"special_weights2": [0, 0, 0, 1, 0]
		},
		"goal": {"type": "score", "value": 600}
	},
	{
		"name": "Spring Bloom",
		"rule": "Prisms appear often.",
		"from": [3, 20],
		"to": [4, 20],
		"item": "event_spring",
		"cfg":
		{
			"pulses": 14,
			"special_rate": 30,
			"special_after": 0,
			"special_weights": [0, 0, 0, 0, 0],
			"special_weights2": [1, 0, 0, 0, 0]
		},
		"goal": {"type": "cleared", "value": 40}
	},
	{
		"name": "Summer Heat",
		"rule": "Novas appear often.",
		"from": [6, 21],
		"to": [7, 31],
		"item": "event_summer",
		"cfg":
		{
			"pulses": 14,
			"special_rate": 25,
			"special_after": 0,
			"special_weights": [0, 0, 0, 0, 0],
			"special_weights2": [0, 1, 0, 0, 0]
		},
		"goal": {"type": "score", "value": 900}
	},
	{
		"name": "Autumn Harvest",
		"rule": "Gravity stones appear often.",
		"from": [10, 15],
		"to": [11, 5],
		"item": "event_autumn",
		"cfg":
		{
			"pulses": 14,
			"special_rate": 30,
			"special_after": 0,
			"special_weights": [0, 0, 0, 0, 0],
			"special_weights2": [0, 0, 0, 0, 1]
		},
		"goal": {"type": "cleared", "value": 45}
	},
]


static func _date(day: int) -> Dictionary:
	return Time.get_date_dict_from_unix_time(day * 86400)


## Index into SEASONAL of the event running on `day`, or -1.
static func seasonal_index(day: int) -> int:
	var d := _date(day)
	var md := int(d["month"]) * 100 + int(d["day"])
	for i in SEASONAL.size():
		var from: int = SEASONAL[i]["from"][0] * 100 + SEASONAL[i]["from"][1]
		var to: int = SEASONAL[i]["to"][0] * 100 + SEASONAL[i]["to"][1]
		var inside := md >= from and md <= to if from <= to else md >= from or md <= to
		if inside:
			return i
	return -1


## The kinds that have an event on `day` (the seasonal one only at its time of year).
static func active_kinds(day: int) -> Array:
	return KINDS.filter(func(k: String) -> bool: return k != "seasonal" or seasonal_index(day) >= 0)


static func reward_item(kind: String, day: int) -> String:
	if kind != "seasonal":
		return ""
	var i := seasonal_index(day)
	return String(SEASONAL[i]["item"]) if i >= 0 else ""


## Number of the running week or boss period on `day`.
static func period(kind: String, day: int) -> int:
	if kind == "seasonal":
		# one number per year and season; a winter that runs into January keeps the year it started in
		var d := _date(day)
		var i := seasonal_index(day)
		var year := int(d["year"])
		if i >= 0 and int(d["month"]) < int(SEASONAL[i]["from"][0]):
			year -= 1
		return year * 10 + maxi(0, i)
	if kind == "weekly":
		return maxi(0, Progression.week_number(day))
	return maxi(0, (day - Progression.EPOCH_DAY) / MONTH_DAYS)


static func days_left(kind: String, day: int) -> int:
	if kind == "seasonal":
		var current_index := seasonal_index(day)
		var n := 0
		while current_index >= 0 and n < 100 and seasonal_index(day + n) == current_index:
			n += 1
		return n
	var length := 7 if kind == "weekly" else MONTH_DAYS
	return length - posmod(day - Progression.EPOCH_DAY, length)


static func id_of(kind: String, number: int) -> String:
	return String({"weekly": "w%d", "monthly": "m%d", "seasonal": "s%d"}[kind]) % number


## The level of one event, in the same shape as a challenge or boss level.
static func get_event(kind: String, number: int) -> Dictionary:
	if kind == "weekly":
		var def: Dictionary = WEEKLY[posmod(number, WEEKLY.size())].duplicate(true)
		def["kind"] = kind
		def["id"] = id_of(kind, number)
		def["seed"] = 31000 + number * 97
		return def
	if kind == "seasonal":
		var def: Dictionary = SEASONAL[posmod(number % 10, SEASONAL.size())].duplicate(true)
		def["kind"] = kind
		def["id"] = id_of(kind, number)
		def["seed"] = 77000 + number * 53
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
