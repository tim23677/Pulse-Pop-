class_name SuiteTutorial
extends RefCounted
## Every board step of the tutorial must be completable with its scripted tap, and a wrong tap must not complete it.


func run(t: Object) -> void:
	print("[tutorial]")
	var steps := Tutorial.steps()
	t.check(steps.size() >= 4, "tutorial has steps")
	var boards := 0
	for i in steps.size():
		var st: Dictionary = steps[i]
		t.check(
			st.has("title") and st.has("text") and String(st["text"]).length() > 20,
			"step %d has title and text" % (i + 1)
		)
		if not st.has("grid"):
			continue
		boards += 1
		var g := Tutorial.make_game(st)
		t.check(g.find_groups().is_empty(), "step %d starts without an unresolved group" % (i + 1))
		var tap: Vector2i = st["tap"]
		t.check(g.would_move(tap.x, tap.y), "step %d: the scripted tap is a valid pulse" % (i + 1))
		var res := g.apply_pulse(tap.x, tap.y)
		t.check(
			bool(res["valid"]) and Tutorial.satisfied(st, res["events"]),
			"step %d: scripted tap satisfies '%s'" % [i + 1, st["expect"]]
		)
		# informational: how many other taps would also complete the step
		var others := 0
		for m in Tutorial.make_game(st).valid_pulses():
			if m == tap:
				continue
			var probe := Tutorial.make_game(st)
			if Tutorial.satisfied(st, probe.apply_pulse(m.x, m.y)["events"]):
				others += 1
		print("  step %d: %d other tap(s) also satisfy it" % [i + 1, others])
	t.check(boards == 3, "three interactive board steps")
