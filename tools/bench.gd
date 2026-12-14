extends SceneTree
## Rules-engine micro benchmark (headless, CPU only). It says nothing about frame rate on a phone.


func _init() -> void:
	var t0 := Time.get_ticks_usec()
	var pulses := 0
	var games := 300
	for s in games:
		var g := PulseBots.play_random(s + 1)
		pulses += g.pulses_used
	var dt := float(Time.get_ticks_usec() - t0) / 1000.0
	print(
		(
			"BENCH games=%d pulses=%d total_ms=%.0f ms_per_pulse=%.3f"
			% [games, pulses, dt, dt / pulses]
		)
	)
	var g2 := PulseGame.new()
	g2.setup(3)
	var t1 := Time.get_ticks_usec()
	var n := 0
	for i in 200:
		g2.suggest()
		n += 1
	print("BENCH suggest_ms=%.2f" % (float(Time.get_ticks_usec() - t1) / 1000.0 / n))
	var t2 := Time.get_ticks_usec()
	for i in 2000:
		g2.valid_pulses()
	print("BENCH valid_pulses_us=%.1f" % (float(Time.get_ticks_usec() - t2) / 2000.0))
	quit()
