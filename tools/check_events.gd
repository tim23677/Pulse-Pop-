extends SceneTree
## Proves with a beam search that every event of the coming periods can be won.
## Usage: godot --headless --path . -s tools/check_events.gd -- [weeks] [boss periods] [width]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var weeks := int(args[0]) if args.size() > 0 else 104
	var months := int(args[1]) if args.size() > 1 else 26
	var width := int(args[2]) if args.size() > 2 else 30
	var first := int(Time.get_unix_time_from_system()) / 86400
	var unsolved: Array = []
	for kind in Events.KINDS:
		var start := Events.period(kind, first)
		for number in range(start, start + (weeks if kind == "weekly" else months)):
			var level := Events.get_event(kind, number)
			var goal := func(g: PulseGame) -> bool: return Challenges.goal_met(level, g)
			var progress := func(g: PulseGame) -> float: return float(Challenges.progress(level, g))
			var log_found := PulseBots.search(int(level["seed"]), level["cfg"], goal, progress, width)
			if log_found.is_empty():
				unsolved.append("%s %s" % [level["id"], level["name"]])
	print("EVENTS checked %d weeks and %d boss periods, unsolved: %s" % [weeks, months, str(unsolved)])
	quit(1 if not unsolved.is_empty() else 0)
