class_name Tutorial
extends RefCounted
## Data-driven tutorial. Board steps carry a hand-built position, the one cell the player has to tap and
## what that tap must cause. tests/suite_tutorial.gd replays every step with its scripted tap.

const SIZE := PulseGame.CELLS


static func _grid(cells: Dictionary) -> Array:
	var g: Array = []
	g.resize(SIZE)
	g.fill(-1)
	for k in cells:
		g[int(k)] = int(cells[k])
	return g


static func steps() -> Array:
	return [
		{
			"title": "Send a pulse",
			"text":
			"Tap the glowing empty cell. Stones in line with it slide towards it. Three connected stones of one colour pop.",
			"grid": _grid({3: 0, 27: 0, 45: 0, 8: 1, 40: 2, 36: 2}),
			"tap": Vector2i(3, 3),
			"expect": "pop"
		},
		{
			"title": "Chain reactions",
			"text":
			"Every popped cell pulls its neighbours in. If that makes a new group, it pops too. Chains multiply points and give pulses back.",
			"grid":
			[
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				2,
				-1,
				0,
				2,
				-1,
				-1,
				-1,
				-1,
				1,
				-1,
				-1,
				-1,
				-1,
				-1,
				1,
				-1,
				-1,
				-1,
				0,
				2,
				-1,
				-1,
				-1,
				-1,
				0,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				1,
				-1,
				-1,
				-1,
				-1
			],
			"tap": Vector2i(3, 2),
			"expect": "chain"
		},
		{
			"title": "Bomb stones",
			"text":
			"A stone with a bomb clears the 3 by 3 area around it when it pops. Tap the glowing cell.",
			"grid":
			[
				-1,
				-1,
				0,
				-1,
				1,
				-1,
				-1,
				0,
				1,
				0,
				-1,
				-1,
				-1,
				-1,
				-1,
				1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				2,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1,
				2,
				-1,
				-1,
				2,
				-1,
				-1,
				-1,
				-1,
				-1,
				-1
			],
			"special": {15: PulseGame.BOMB},
			"tap": Vector2i(0, 0),
			"expect": "blast"
		},
		{
			"title": "More special stones",
			"text":
			(
				"Arrow stones clear a whole row or column. The cross doubles into a multiplier. "
				+ "The ring changes colour after every pulse. The magnet never moves and pulls a stone of its colour next to it. "
				+ "Special stones appear after your first pulses."
			)
		},
		{
			"title": "Your tools",
			"text":
			(
				"You have a limited number of pulses. Chains give some back. Undo takes back your last pulse. "
				+ "Hint shows a good move. Pulses that move nothing cost nothing. Open How to play any time from the menu."
			)
		},
	]


static func make_game(step: Dictionary) -> PulseGame:
	var g := PulseGame.new()
	g.setup(1, {"fill": 0, "spawn": 0, "special_rate": 0, "colors": 3, "pulses": 99, "undo": 0})
	var cells: Array = step["grid"]
	var sp: Dictionary = step.get("special", {})
	for i in SIZE:
		if int(cells[i]) >= 0:
			g.set_cell(i / PulseGame.SIZE, i % PulseGame.SIZE, int(cells[i]), int(sp.get(i, 0)))
	return g


## True when the result of the scripted tap satisfies the step's expectation.
static func satisfied(step: Dictionary, events: Array) -> bool:
	match String(step["expect"]):
		"pop":
			for e in events:
				if e["type"] == "clear":
					return true
		"chain":
			for e in events:
				if e["type"] == "clear" and int(e["chain"]) >= 2:
					return true
		"blast":
			for e in events:
				if e["type"] == "blast" and not e["cells"].is_empty():
					return true
	return false
