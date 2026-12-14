extends SceneTree
## Finds a reference solution for every boss board with the beam search.  godot --headless --path . -s tools/solve_bosses.gd


func _init() -> void:
	var out := "const SOLUTIONS := {\n"
	for n in range(1, Bosses.COUNT + 1):
		var lv := Bosses.get_level(n)
		var goal: Dictionary = lv["goal"]
		var met := func(g: PulseGame) -> bool: return Bosses.goal_met(lv, g)
		var prog := func(g: PulseGame) -> float:
			match goal["type"]:
				"score":
					return float(g.score)
				"chain":
					return float(g.best_chain) * 100.0 + float(g.score) * 0.2
				_:
					return float(g.total_cleared) * 10.0 + float(g.score) * 0.1
		var sol: Array = []
		for width in [40, 120, 300]:
			sol = PulseBots.search(int(lv["seed"]), lv["cfg"], met, prog, width)
			if not sol.is_empty():
				break
		print(
			(
				"boss %d: %s"
				% [n, "solved in %d taps" % sol.size() if not sol.is_empty() else "NO SOLUTION"]
			)
		)
		out += "\t%d: %s,\n" % [n, str(sol)]
	out += "}\n"
	print(out)
	quit(0)
