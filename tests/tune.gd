extends SceneTree


func _init() -> void:
	for cfg in [
		{"fill": 20, "colors": 5, "range": 3, "spawn": 2},
		{"fill": 26, "colors": 5, "range": 3, "spawn": 2},
		{"fill": 26, "colors": 4, "range": 3, "spawn": 2},
		{"fill": 28, "colors": 4, "range": 3, "spawn": 3},
		{"fill": 24, "colors": 4, "range": 4, "spawn": 3},
		{"fill": 26, "colors": 5, "range": 4, "spawn": 3},
	]:
		var tot := 0
		var ch := [0, 0, 0, 0, 0, 0, 0]
		var n := 60
		var pul := 0
		var rtot := 0
		for s in n:
			var g := PulseBots.play_greedy(s + 1, cfg)
			tot += g.score
			ch[mini(g.best_chain, 6)] += 1
			pul += g.pulses_used
			rtot += PulseBots.play_random(s + 1, cfg).score
		print(
			cfg,
			" greedy avg ",
			tot / n,
			" random avg ",
			rtot / n,
			" pulses ",
			pul / n,
			" chains ",
			ch
		)
	quit()
