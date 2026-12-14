class_name SuiteSpecials
extends RefCounted
## Special stones, undo, serialization, replay, preview.


static func blank(cfg: Dictionary = {}) -> PulseGame:
	var c := {"fill": 0, "spawn": 0, "special_rate": 0}
	c.merge(cfg, true)
	var g := PulseGame.new()
	g.setup(1, c)
	return g


func run(t: Object) -> void:
	_bomb(t)
	_bolts(t)
	_multiplier(t)
	_chameleon(t)
	_magnet(t)
	_special_chain(t)
	_special_config(t)
	_undo(t)
	_serialization(t)
	_replay(t)
	_preview_and_hint(t)
	_hint_sees_only_the_board(t)
	_preview_pops(t)
	_undo_counters(t)


func _bomb(t: Object) -> void:
	print("[bomb]")
	var g := blank()
	for c in 3:
		g.set_cell(3, c + 1, 0)
	g.set_cell(3, 2, 0, PulseGame.BOMB)
	g.set_cell(2, 2, 1)
	g.set_cell(4, 2, 2)
	g.set_cell(0, 0, 3)
	g.set_cell(5, 5, 4)
	g._resolve([])
	t.check(g.score == 30 + 20, "bomb: group 30 + two blasted stones 2x10 (got %d)" % g.score)
	t.check(g.get_cell(2, 2) == -1 and g.get_cell(4, 2) == -1, "bomb removes the stones around it")
	t.check(g.get_cell(0, 0) == 3 and g.get_cell(5, 5) == 4, "bomb leaves distant stones alone")
	t.check(g.total_cleared == 5 and g.specials_triggered == 1, "bomb counters")


func _bolts(t: Object) -> void:
	print("[bolts]")
	var g := blank()
	for c in 3:
		g.set_cell(3, c, 0)
	g.set_cell(3, 1, 0, PulseGame.BOLT_H)
	g.set_cell(3, 5, 2)
	g.set_cell(2, 5, 3)
	g._resolve([])
	(
		t
		. check(
			g.stone_count() == 1,
			(
				"horizontal bolt cleared the row stone, the other stone survived (echo moved it, %d left)"
				% g.stone_count()
			)
		)
	)
	t.check(
		g.get_cell(3, 5) == 3 or g.get_cell(2, 5) == 3,
		"the surviving stone is the one outside the row"
	)
	t.check(g.score == 40, "horizontal bolt score 30 + 10 (got %d)" % g.score)
	var v := blank()
	for r in 3:
		v.set_cell(r, 4, 1)
	v.set_cell(1, 4, 1, PulseGame.BOLT_V)
	v.set_cell(6, 4, 2)
	v.set_cell(6, 3, 3)
	v._resolve([])
	t.check(
		v.stone_count() == 1 and (v.get_cell(6, 3) == 3 or v.get_cell(6, 4) == 3),
		"vertical bolt clears its column only"
	)


func _multiplier(t: Object) -> void:
	print("[multiplier stone]")
	var g := blank()
	for c in 3:
		g.set_cell(3, c, 0)
	g.set_cell(3, 2, 0, PulseGame.MULT)
	g._resolve([])
	t.check(g.score == 60, "multiplier stone doubles the round: 30 x2 = 60 (got %d)" % g.score)


func _chameleon(t: Object) -> void:
	print("[chameleon]")
	var g := blank()
	g.set_cell(0, 0, 0, PulseGame.CHAMELEON)
	g.set_cell(3, 5, 1)
	var res := g.apply_pulse(3, 3)
	t.check(res["valid"], "pulse valid")
	t.check(
		g.get_cell(0, 0) == 1 and g.get_special(0, 0) == PulseGame.CHAMELEON,
		"chameleon steps to the next colour after the pulse"
	)
	var found := false
	for e in res["events"]:
		if e["type"] == "recolor":
			found = true
	t.check(found, "recolor event emitted")
	var w := blank({"colors": 3})
	w.set_cell(0, 0, 2, PulseGame.CHAMELEON)
	w.set_cell(3, 5, 1)
	w.apply_pulse(3, 3)
	t.check(w.get_cell(0, 0) == 0, "chameleon wraps around the colour count")


func _magnet(t: Object) -> void:
	print("[magnet]")
	var lone := blank()
	lone.set_cell(3, 3, 2, PulseGame.MAGNET)
	t.check(lone.valid_pulses().is_empty(), "a lone magnet never slides, so no pulse is valid")
	var g := blank()
	g.set_cell(3, 3, 2, PulseGame.MAGNET)
	g.set_cell(3, 5, 2)
	g.set_cell(0, 0, 1)
	var res := g.apply_pulse(0, 3)
	t.check(res["valid"], "pulse valid")
	t.check(
		g.get_cell(3, 3) == 2 and g.get_special(3, 3) == PulseGame.MAGNET, "magnet did not move"
	)
	t.check(
		g.get_cell(3, 4) == 2 and g.get_cell(3, 5) == -1,
		"magnet pulled the same-colour stone two cells away next to it"
	)
	var other := blank()
	other.set_cell(3, 3, 2, PulseGame.MAGNET)
	other.set_cell(3, 5, 4)
	other.set_cell(0, 0, 1)
	other.apply_pulse(0, 3)
	t.check(other.get_cell(3, 5) == 4, "magnet ignores other colours")
	# stones stop against a magnet
	var s := blank()
	s.set_cell(3, 3, 2, PulseGame.MAGNET)
	s.set_cell(3, 6, 0)
	s.apply_pulse(3, 2)
	t.check(
		s.get_cell(3, 4) == 0 or s.get_cell(3, 5) == 0, "magnet blocks sliding stones like a wall"
	)


func _special_chain(t: Object) -> void:
	print("[special chain]")
	# A bomb blast removes a second bomb which fires too; each cell is only cleared once.
	var g := blank()
	for c in 3:
		g.set_cell(1, c, 0)
	g.set_cell(1, 1, 0, PulseGame.BOMB)
	g.set_cell(3, 1, 4, PulseGame.BOMB)  # not adjacent to the first bomb
	g.set_cell(2, 1, 5, PulseGame.BOMB)  # adjacent: removed by blast, fires its own blast
	g.set_cell(3, 2, 1)
	g._resolve([])
	t.check(
		g.get_cell(3, 1) == -1 and g.get_cell(3, 2) == -1,
		"second bomb was triggered by the first blast"
	)
	t.check(
		g.specials_triggered == 3,
		"three specials fired exactly once (got %d)" % g.specials_triggered
	)
	t.check(g.score >= 30, "score counted")


func _special_config(t: Object) -> void:
	print("[special config]")
	var none := 0
	var some := 0
	for s in 200:
		var a := PulseBots.play_random(s, {"special_rate": 0})
		for v in a.special:
			if v != 0:
				none += 1
		var b := PulseBots.play_random(s, {"special_rate": 100, "special_after": 0})
		for v in b.special:
			if v != 0:
				some += 1
	t.check(none == 0, "special_rate 0 never produces specials")
	t.check(some > 0, "special_rate 100 produces specials")
	var kinds := {}
	for s in 100:
		var g := PulseBots.play_random(s, {"special_rate": 100, "special_after": 0, "pulses": 6})
		for v in g.special:
			kinds[v] = true
	t.check(kinds.size() >= 4, "several special kinds occur (%s)" % [kinds.keys()])
	var late := PulseGame.new()
	late.setup(5, {"special_rate": 100, "special_after": 3})
	var early_specials := 0
	for i in 3:
		var m := late.valid_pulses()[0]
		var res := late.apply_pulse(m.x, m.y)
		for e in res["events"]:
			if e["type"] == "spawn" and e["special"] != 0:
				early_specials += 1
	t.check(early_specials == 0, "no specials during the first special_after pulses")


func _undo(t: Object) -> void:
	print("[undo]")
	var g := PulseGame.new()
	g.setup(11)
	var before := g.to_dict()
	var m := g.valid_pulses()[0]
	g.apply_pulse(m.x, m.y)
	t.check(g.can_undo(), "undo available after a pulse")
	t.check(g.undo(), "undo succeeds")
	var after := g.to_dict()
	t.check(
		after["grid"] == before["grid"] and after["special"] == before["special"],
		"undo restores the board"
	)
	t.check(
		after["score"] == before["score"] and after["pulses_left"] == before["pulses_left"],
		"undo restores score and pulses"
	)
	t.check(after["rng"] == before["rng"], "undo restores the random generator (same future)")
	t.check(g.undo_charges == 0, "undo spends a charge")
	t.check(not g.undo(), "no undo without charges or history")
	t.check(g.tap_log == [m.x * 7 + m.y, -1], "tap log records the pulse and the undo")
	g.apply_pulse(m.x, m.y)
	var again := g.to_dict()
	var h := PulseGame.new()
	h.setup(11)
	h.apply_pulse(m.x, m.y)
	t.check(
		h.to_dict()["grid"] == again["grid"],
		"pulse after undo gives the same result as without undo"
	)
	g.add_undo_charges(2)
	t.check(g.undo_charges == 2, "bonus undo charges")


func _serialization(t: Object) -> void:
	print("[serialization]")
	var a := PulseGame.new()
	a.setup(77, {"special_rate": 30, "special_after": 0})
	for i in 4:
		var m := a.valid_pulses()[i % a.valid_pulses().size()]
		a.apply_pulse(m.x, m.y)
	var text := JSON.stringify(a.to_dict())
	var parsed: Variant = JSON.parse_string(text)
	var b := PulseGame.new()
	t.check(parsed is Dictionary and b.from_dict(parsed), "state survives a JSON round trip")
	t.check(
		(
			a.grid == b.grid
			and a.special == b.special
			and a.score == b.score
			and a.rng.state == b.rng.state
		),
		"restored state identical (incl. rng)"
	)
	for i in 5:
		var moves := a.valid_pulses()
		if moves.is_empty():
			break
		var m := moves[(i * 3) % moves.size()]
		a.apply_pulse(m.x, m.y)
		b.apply_pulse(m.x, m.y)
	t.check(a.grid == b.grid and a.score == b.score, "restored game continues identically")
	var bad := PulseGame.new()
	bad.setup(1)
	var snapshot := bad.to_dict()
	t.check(not bad.from_dict({}), "empty dictionary rejected")
	var corrupt := a.to_dict()
	corrupt["grid"][3] = 99
	t.check(not bad.from_dict(corrupt), "invalid colour rejected")
	var corrupt2 := a.to_dict()
	corrupt2["special"][corrupt2["grid"].find(-1)] = 2
	t.check(not bad.from_dict(corrupt2), "special on an empty cell rejected")
	var corrupt3 := a.to_dict()
	corrupt3["rng"] = "abc"
	t.check(not bad.from_dict(corrupt3), "bad rng state rejected")
	t.check(bad.to_dict()["grid"] == snapshot["grid"], "failed restore leaves the game untouched")


func _replay(t: Object) -> void:
	_clone_keeps_log(t)
	print("[replay]")
	var ok := 0
	for s in 40:
		var a := PulseBots.play_random(s + 500, {"special_rate": 20, "special_after": 0})
		var b := PulseGame.replay(s + 500, {"special_rate": 20, "special_after": 0}, a.tap_log)
		if a.score == b.score and a.grid == b.grid and a.pulses_used == b.pulses_used:
			ok += 1
	t.check(ok == 40, "replaying the tap log reproduces the exact result (%d/40)" % ok)
	var g := PulseGame.new()
	g.setup(3)
	var m := g.valid_pulses()[0]
	g.apply_pulse(m.x, m.y)
	g.undo()
	var m2 := g.valid_pulses()[1]
	g.apply_pulse(m2.x, m2.y)
	var r := PulseGame.replay(3, {}, g.tap_log)
	t.check(r.grid == g.grid and r.score == g.score, "replay handles undo entries")


func _preview_and_hint(t: Object) -> void:
	print("[preview + hint]")
	var g := PulseGame.new()
	g.setup(21)
	var m := g.valid_pulses()[0]
	var snap := g.grid.duplicate()
	var pv := g.preview_moves(m.x, m.y)
	t.check(g.grid == snap, "preview does not change the board")
	t.check(not pv.is_empty(), "preview lists the stones that would move")
	var h := g.suggest()
	t.check(h.x >= 0 and g.would_move(h.x, h.y), "hint is a valid pulse")
	var done := blank()
	t.check(done.suggest() == Vector2i(-1, -1), "no hint on a board without moves")


## The hint must not know which stones will spawn: two games that look the same get the same hint.
func _hint_sees_only_the_board(t: Object) -> void:
	print("[hint without future knowledge]")
	var differs := 0
	for s in 150:
		var g := PulseGame.new()
		g.setup(s, {"special_after": 0, "special_rate": 30})
		var other := g.clone()
		other.rng.state = PulseRng.new(s + 9999).state
		if g.suggest() != other.suggest():
			differs += 1
	t.check(differs == 0, "hint ignores the random state (%d of 150 boards differ)" % differs)
	var h := PulseGame.new()
	h.setup(21)
	var state := h.rng.state
	h.suggest()
	t.check(h.rng.state == state and h.tap_log.is_empty(), "asking for a hint changes nothing")


func _clone_keeps_log(t: Object) -> void:
	var g := PulseGame.new()
	g.setup(5, {})
	var m := g.valid_pulses()[0]
	g.apply_pulse(m.x, m.y)
	var c := g.clone()
	var m2 := c.valid_pulses()[0]
	c.apply_pulse(m2.x, m2.y)
	t.check(
		c.tap_log.size() == 2 and g.tap_log.size() == 1,
		"clone keeps the tap log and does not share it"
	)
	var r := PulseGame.replay(5, {}, c.tap_log)
	t.check(
		r.score == c.score and r.grid == c.grid,
		"tap log of a cloned game replays to the same state"
	)


## The highlight shown while a finger rests on a cell must match what the pulse then really pops first.
func _preview_pops(t: Object) -> void:
	print("[preview pops]")
	var wrong := 0
	var checked := 0
	for s in 150:
		var g := PulseGame.new()
		g.setup(9000 + s, {"special_rate": 30, "special_after": 0})
		for m in g.valid_pulses():
			var predicted := Array(PulsePreview.pops(g, m.x, m.y))
			var before := g.grid.duplicate()
			var actual := {}
			var probe := g.clone()
			for e in probe.apply_pulse(m.x, m.y)["events"]:
				if e["type"] == "spawn":
					break
				if e["type"] == "clear" and int(e["chain"]) == 1:
					for c in e["cells"]:
						actual[PulseGame.cell_index(c.x, c.y)] = true
			var keys := actual.keys()
			keys.sort()
			checked += 1
			if predicted != keys or g.grid != before:
				wrong += 1
	t.check(checked > 500 and wrong == 0, "preview matches the first pop (%d of %d wrong)" % [wrong, checked])


## Colour goals and chain statistics must go back with an undo, not keep the undone pulse.
func _undo_counters(t: Object) -> void:
	var stale := 0
	for s in 60:
		var g := PulseGame.new()
		g.setup(400 + s)
		for m in g.valid_pulses():
			var colors: Array = g.cleared_by_color.duplicate()
			var hist: Array = g.chain_hist.duplicate()
			g.apply_pulse(m.x, m.y)
			if not g.can_undo():
				break
			g.undo()
			if g.cleared_by_color != colors or g.chain_hist != hist:
				stale += 1
			break
	t.check(stale == 0, "undo restores colour and chain counters (%d stale)" % stale)
