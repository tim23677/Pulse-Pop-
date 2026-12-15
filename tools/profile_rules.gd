extends SceneTree
## Fixed inputs. Run this same file against both revisions with an isolated user directory.

var samples := {}


func record(label: String, start: int) -> void:
	var elapsed := Time.get_ticks_usec() - start
	if not samples.has(label):
		samples[label] = []
	samples[label].append(elapsed)


func _init() -> void:
	var store := SaveStore.new()
	store.path = "user://profile_%d.dat" % OS.get_process_id()
	store.data = SaveStore.default_data()
	var chains := 0
	var score_sum := 0
	for seed_id in range(1, 101):
		var g := PulseGame.new()
		var start := Time.get_ticks_usec()
		g.setup(seed_id)
		record("setup", start)
		start = Time.get_ticks_usec()
		var m := g.suggest()
		record("suggest", start)
		start = Time.get_ticks_usec()
		g.apply_pulse(m.x, m.y)
		record("pulse", start)
		if g.best_chain > 1:
			chains += 1
			samples.get_or_add("chain", []).append(samples.pulse.back())
		score_sum += g.score
		start = Time.get_ticks_usec()
		var replay := PulseGame.replay(seed_id, {}, g.tap_log)
		record("replay", start)
		if replay.grid != g.grid or replay.score != g.score or g.tap_log.size() != 1:
			quit(1)
			return
		start = Time.get_ticks_usec()
		if not store.save():
			quit(1)
			return
		record("save", start)
	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(store.path + suffix)
	store.free()
	for label in samples:
		var values: Array = samples[label]
		values.sort()
		var n := values.size()
		print("PROFILE %s n=%d min_us=%d p50_us=%d p95_us=%d max_us=%d" % [
			label, n, values[0], values[ceili(n * 0.5) - 1], values[ceili(n * 0.95) - 1], values[-1]
		])
	print("PROFILE chains=%d score_sum=%d" % [chains, score_sum])
	quit()
