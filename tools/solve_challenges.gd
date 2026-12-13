extends SceneTree
## Finds reference solutions with beam search and merges them into scripts/data/challenge_solutions.gd.
## Usage: godot --headless --path . -s tools/solve_challenges.gd -- <width> [id,id,...]
## Ids that are not given are kept as they are. Entries whose stored solution no longer satisfies the goal are dropped.

const OUT := "res://scripts/data/challenge_solutions.gd"


func _init() -> void:
	var width := 40
	var only: Array = []
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		width = int(args[0])
	if args.size() > 1:
		for p in args[1].split(","):
			only.append(int(p))
	var solutions: Dictionary = {}
	for k in ChallengeSolutions.SOLUTIONS:
		solutions[int(k)] = ChallengeSolutions.SOLUTIONS[k]
	var unsolved: Array = []
	for n in range(1, Challenges.COUNT + 1):
		if not only.is_empty() and not only.has(n):
			continue
		var level := Challenges.get_level(n)
		if only.is_empty() and solutions.has(n) and _valid(level, solutions[n]):
			continue
		solutions.erase(n)
		var goal := func(g: PulseGame) -> bool: return Challenges.goal_met(level, g)
		var progress := func(g: PulseGame) -> float: return _progress(level, g)
		var tap_log := PulseBots.search(int(level["seed"]), level["cfg"], goal, progress, width)
		if tap_log.is_empty():
			unsolved.append(n)
		else:
			solutions[n] = tap_log
	var keys := solutions.keys()
	keys.sort()
	var text := "class_name ChallengeSolutions\nextends RefCounted\n"
	text += "## Reference solutions (tap logs) found by tools/solve_challenges.gd. A test replays each of them and checks the goal.\n\n"
	text += "const SOLUTIONS := {\n"
	for k in keys:
		text += "\t%d: %s,\n" % [k, str(solutions[k])]
	text += "}\n"
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	print("SOLVED %d UNSOLVED %s" % [solutions.size(), str(unsolved)])
	quit()


func _valid(level: Dictionary, tap_log: Array) -> bool:
	var g := PulseGame.replay(int(level["seed"]), level["cfg"], tap_log)
	return Challenges.goal_met(level, g)


func _progress(level: Dictionary, g: PulseGame) -> float:
	var goal: Dictionary = level["goal"]
	match goal["type"]:
		"score":
			return float(g.score)
		"chain":
			return float(g.best_chain) * 300.0 + float(g.score) * 0.2
		"color":
			return float(g.cleared_by_color[int(goal["color"])]) * 60.0 + float(g.score) * 0.1
		"cleared":
			return float(g.total_cleared) * 20.0 + float(g.score) * 0.1
	return 0.0
