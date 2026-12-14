class_name SuiteChallenges
extends RefCounted
## Every challenge must have a stored solution that, replayed on the real rules, meets the goal in time.


func run(t: Object) -> void:
	print("[challenge solutions]")
	var solved := 0
	for n in range(1, Challenges.COUNT + 1):
		var level := Challenges.get_level(n)
		if level["goal"]["type"] == "color":
			t.check(
				int(level["goal"]["color"]) < int(level["cfg"]["colors"]),
				"challenge %d: target colour is in play" % n
			)
		if not ChallengeSolutions.SOLUTIONS.has(n):
			t.check(false, "challenge %d has a stored solution" % n)
			continue
		var log: Array = ChallengeSolutions.SOLUTIONS[n]
		var g := PulseGame.new()
		g.setup(int(level["seed"]), level["cfg"])
		var ok := false
		var legal := true
		for tap in log:
			var res := g.apply_pulse(int(tap) / 7, int(tap) % 7)
			if not bool(res["valid"]):
				legal = false
				break
			if Challenges.goal_met(level, g):
				ok = true
				break
		t.check(
			legal and ok, "challenge %d: stored solution reaches the goal with legal pulses" % n
		)
		if legal and ok:
			solved += 1
		# Chains refund pulses, so a solution may use more taps than the starting budget. The real constraint is that
		# every tap was legal while the game was still running, which the loop above already enforces.
		t.check(
			g.pulses_left >= 0 and not log.is_empty(),
			"challenge %d: solution ends with a valid pulse count" % n
		)
	t.check(
		solved == Challenges.COUNT,
		"all %d challenges are solvable (%d)" % [Challenges.COUNT, solved]
	)
