class_name GameScreen
extends Control
## One round of any mode: HUD, board, pause and result overlays.

var main: Control
var mode := "classic"
var opts: Dictionary = {}
var game: PulseGame
var board: BoardView
var score_label: Label
var best_label: Label
var pulses_label: Label
var chain_label: Label
var goal_label: Label
var time_label: Label
var overlay: Control
var shown_score := 0.0
var elapsed := 0.0
var time_left := 60.0
var started := false
var finished := false
var paused := false
var level_def: Dictionary = {}
var day := 0
var processing := false
var undo_btn: Button
var hint_btn: Button


func setup(m: Control, game_mode: String, options: Dictionary = {}) -> void:
	main = m
	mode = game_mode
	opts = options


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_start_game()
	_build()
	get_tree().set_auto_accept_quit(true)


func _start_game() -> void:
	game = PulseGame.new()
	if opts.has("resume"):
		var r: Dictionary = opts["resume"]
		if game.from_dict(r["game"]):
			elapsed = float(r.get("elapsed", 0.0))
			time_left = float(r.get("time_left", 60.0))
			started = true
			if mode == "daily":
				day = SaveStore.day_number()
			if mode == "challenge":
				level_def = Challenges.get_level(int(opts["level"]))
			return
		game = PulseGame.new()
	var seed_value := int(Time.get_ticks_usec() % 2147483647)
	var cfg := {}
	match mode:
		"daily":
			day = SaveStore.day_number()
			seed_value = SaveStore.daily_seed(day)
		"time_attack":
			cfg = {"pulses": 9999, "bonus": false}
			time_left = 60.0
		"endless":
			cfg = {"colors": 4, "ramp": true, "pulses": 12}
		"challenge":
			level_def = Challenges.get_level(int(opts["level"]))
			seed_value = int(level_def["seed"])
			cfg = level_def["cfg"]
	game.setup(seed_value, cfg)


func _build() -> void:
	var accent := UIKit.accent()
	var root := UIKit.vbox(18)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 14)
	add_child(root)

	var top := UIKit.hbox(16)
	var pause_btn := UIKit.btn("II", accent, 100, 44, _pause)
	pause_btn.custom_minimum_size = Vector2(120, 100)
	top.add_child(pause_btn)
	var titles := {"classic": "CLASSIC", "daily": "DAILY PULSE", "time_attack": "TIME ATTACK", "endless": "ENDLESS", "challenge": "CHALLENGE %s" % opts.get("level", "")}
	var title := UIKit.lbl(titles[mode], 40, Color(1, 1, 1, 0.8))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(120, 0)
	top.add_child(spacer)
	root.add_child(top)

	score_label = UIKit.lbl("0", 120, Color.WHITE)
	root.add_child(score_label)
	var hs := _highscore()
	best_label = UIKit.lbl("BEST %d" % hs if mode != "challenge" else "", 32, Color(1, 1, 1, 0.55))
	root.add_child(best_label)

	var stats := UIKit.hbox(12)
	pulses_label = UIKit.lbl("", 44, accent)
	pulses_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chain_label = UIKit.lbl("", 44, Color(1, 1, 1, 0.8))
	chain_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(pulses_label)
	stats.add_child(chain_label)
	root.add_child(stats)

	goal_label = UIKit.lbl("", 32, Color(1, 1, 1, 0.75))
	root.add_child(goal_label)
	time_label = UIKit.lbl("", 56, Color.WHITE)
	root.add_child(time_label)

	board = BoardView.new()
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.custom_minimum_size = Vector2(300, 300)
	board.theme_id = String(Save.equipped("theme"))
	board.pulse_fx = String(Save.equipped("pulse_fx"))
	board.low_fx = bool(Save.setting("low_fx"))
	root.add_child(board)
	board.bind(game)
	board.cell_tapped.connect(_on_tap)

	var bar := UIKit.hbox(14)
	undo_btn = UIKit.btn("", Color(1, 1, 1, 0.8), 90, 36, _undo)
	undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_btn = UIKit.btn("HINT", accent, 90, 36, _hint)
	hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(undo_btn)
	bar.add_child(hint_btn)
	root.add_child(bar)

	if mode == "challenge":
		goal_label.text = Challenges.describe(level_def)
	elif mode == "time_attack":
		goal_label.text = "Score as much as you can in 60 seconds"
	elif mode == "daily":
		goal_label.text = "Same board for everyone today"
	else:
		goal_label.text = "Tap a cell. Stones within reach slide towards it."
	_update_hud(false)


func _highscore() -> int:
	match mode:
		"daily":
			return int(Save.data["daily_scores"].get(str(day), 0))
		"classic", "time_attack", "endless":
			return int(Save.data["highscores"][mode])
	return 0


func _process(delta: float) -> void:
	if finished or paused:
		return
	if started:
		elapsed += delta
		if mode == "time_attack":
			time_left = maxf(0.0, time_left - delta)
			time_label.text = "%d" % ceili(time_left)
			time_label.modulate = Color(1, 0.4, 0.4) if time_left < 10.0 else Color.WHITE
			if time_left <= 0.0 and not board.busy:
				_finish("TIME UP")
	if absf(shown_score - game.score) > 0.5:
		shown_score = move_toward(shown_score, game.score, maxf(8.0, absf(game.score - shown_score) * 8.0 * delta))
		score_label.text = _fmt(int(shown_score))


static func _fmt(n: int) -> String:
	var s := str(n)
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += ","
		out += s[i]
	return out


func _update_hud(animate: bool = true) -> void:
	if not animate:
		shown_score = game.score
		score_label.text = _fmt(game.score)
	if mode == "time_attack":
		pulses_label.text = "PULSES %d" % game.pulses_used
		time_label.text = "%d" % ceili(time_left)
	else:
		pulses_label.text = "PULSES %d" % game.pulses_left
		time_label.text = ""
	chain_label.text = "BEST CHAIN x%d" % game.best_chain if game.best_chain > 0 else ""
	if undo_btn != null:
		undo_btn.text = "UNDO (%d)" % game.undo_charges
		undo_btn.disabled = not game.can_undo()


func _undo() -> void:
	if finished or paused or processing or board.busy or overlay != null:
		return
	if game.undo():
		board.sync_all()
		Sfx.play("charge")
		_update_hud(false)
		goal_label.text = "Undone"


func _hint() -> void:
	if finished or paused or processing or board.busy or overlay != null:
		return
	var cell := game.suggest()
	if cell.x >= 0:
		board.show_hint(cell)
		Sfx.play("tap", 1.2)


func _on_tap(row: int, col: int) -> void:
	if finished or paused or overlay != null or processing or board.busy:
		return
	var res := game.apply_pulse(row, col)
	if not res["valid"]:
		Sfx.play("tap", 0.8)
		return
	processing = true
	started = true
	if mode == "time_attack":
		var sm := TimeBonus.summarize(res["events"])
		var gain := TimeBonus.seconds_for(int(sm["chain"]), bool(sm["perfect"]))
		if gain > 0.0:
			time_left = TimeBonus.add(time_left, int(sm["chain"]), bool(sm["perfect"]))
			board.float_note("+%d s" % int(gain), Color(0.5, 1, 0.8))
	var pulse_tw := create_tween()
	score_label.pivot_offset = score_label.size / 2.0
	pulse_tw.tween_property(score_label, "scale", Vector2(1.06, 1.06), 0.08)
	pulse_tw.tween_property(score_label, "scale", Vector2.ONE, 0.12)
	await board.play(res["events"])
	if not is_inside_tree():
		return
	processing = false
	_update_hud()
	if mode == "challenge" and Challenges.goal_met(level_def, game):
		_finish("CHALLENGE COMPLETE", true)
	elif game.game_over:
		_finish("NO MOVES LEFT" if game.over_reason == "stuck" else "GAME OVER")
	elif mode == "time_attack" and time_left <= 0.0:
		_finish("TIME UP")


func _finish(title: String, won: bool = false) -> void:
	if finished:
		return
	finished = true
	var stars := Challenges.stars_for(level_def, game) if won else 0
	var run := {
		"mode": mode, "score": game.score, "pulses": game.pulses_used, "cleared": game.total_cleared,
		"chain": game.best_chain, "duration": elapsed, "perfect": game.perfect_clears, "specials": game.specials_triggered,
		"day": day, "challenge": opts.get("level", 0), "won": won, "stars": stars,
	}
	var summary: Dictionary = Save.record_run(run)
	if mode == "challenge" and not won:
		title = "NOT QUITE"
	Sfx.play("highscore" if summary["new_best"] or won else "gameover")
	await get_tree().create_timer(0.5).timeout
	if is_inside_tree():
		_show_result(title, summary, won, stars)


func _show_result(title: String, summary: Dictionary, won: bool, stars: int) -> void:
	var accent := UIKit.accent()
	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.78)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var box := UIKit.vbox(22)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	overlay.add_child(box)
	box.add_child(UIKit.lbl(title, 72, accent))
	box.add_child(UIKit.lbl(_fmt(game.score), 140, Color.WHITE))
	if summary["new_best"]:
		var nb := UIKit.lbl("NEW RECORD", 56, Color(1, 0.9, 0.3))
		box.add_child(nb)
		nb.pivot_offset = Vector2(400, 30)
		var tw := nb.create_tween().set_loops()
		tw.tween_property(nb, "scale", Vector2(1.08, 1.08), 0.5)
		tw.tween_property(nb, "scale", Vector2.ONE, 0.5)
	if won:
		box.add_child(UIKit.lbl("*".repeat(stars) + "-".repeat(3 - stars), 80, Color(1, 0.85, 0.2)))
	box.add_child(UIKit.lbl("+%d XP   LEVEL %d" % [summary["xp"], summary["level"]], 38, Color(1, 1, 1, 0.8)))
	box.add_child(UIKit.lbl("Pulses %d   Popped %d   Best chain x%d" % [game.pulses_used, game.total_cleared, game.best_chain], 32, Color(1, 1, 1, 0.6)))
	for a in summary["unlocked"]:
		box.add_child(UIKit.lbl("Achievement: %s" % a[1], 36, Color(0.6, 1, 0.7)))
	if not summary["unlocked"].is_empty():
		Sfx.play("unlock")
	var buttons := UIKit.vbox(16)
	buttons.custom_minimum_size = Vector2(700, 0)
	var wrap := CenterContainer.new()
	wrap.add_child(buttons)
	box.add_child(wrap)
	if mode == "challenge" and won and int(opts["level"]) < Challenges.COUNT:
		buttons.add_child(UIKit.btn("NEXT CHALLENGE", accent, 120, 44, func() -> void: main.start_game("challenge", {"level": int(opts["level"]) + 1})))
	var again := "TRY AGAIN" if mode == "challenge" and not won else "PLAY AGAIN"
	if mode != "daily":
		buttons.add_child(UIKit.btn(again, accent, 120, 44, func() -> void: main.start_game(mode, opts)))
	else:
		buttons.add_child(UIKit.btn("SHARE RESULT", accent, 120, 44, _share))
	buttons.add_child(UIKit.btn("MENU", Color(1, 1, 1, 0.8), 110, 40, func() -> void: main.show_menu()))


func _share() -> void:
	var text := "Pulse Pop Daily #%d: %d points, best chain x%d" % [day, game.score, game.best_chain]
	DisplayServer.clipboard_set(text)
	Sfx.play("unlock")
	goal_label.text = "Result copied to clipboard"


# ---- pause ---------------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not finished and not paused and is_inside_tree():
			if not processing and started and not game.game_over:
				Save.store_resume(mode, _resume_opts(), game.to_dict(), elapsed, time_left)
			_pause()


func _pause() -> void:
	if finished or paused:
		return
	paused = true
	var accent := UIKit.accent()
	overlay = ColorRect.new()
	(overlay as ColorRect).color = Color(0, 0, 0, 0.8)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var box := UIKit.vbox(24)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	overlay.add_child(box)
	box.add_child(UIKit.lbl("PAUSED", 90, accent))
	var wrap := CenterContainer.new()
	var buttons := UIKit.vbox(18)
	buttons.custom_minimum_size = Vector2(700, 0)
	wrap.add_child(buttons)
	box.add_child(wrap)
	buttons.add_child(UIKit.btn("RESUME", accent, 120, 46, _resume))
	if mode != "daily":
		buttons.add_child(UIKit.btn("RESTART", accent, 110, 42, func() -> void: main.start_game(mode, opts)))
	buttons.add_child(UIKit.btn("SAVE AND LEAVE", Color(1, 1, 1, 0.8), 110, 42, _save_and_leave))


func _save_and_leave() -> void:
	if not processing and not finished and started and not game.game_over:
		Save.store_resume(mode, _resume_opts(), game.to_dict(), elapsed, time_left)
	main.show_menu()


func _resume_opts() -> Dictionary:
	var o := {}
	if opts.has("level"):
		o["level"] = int(opts["level"])
	return o


func _resume() -> void:
	paused = false
	if overlay != null:
		overlay.queue_free()
		overlay = null
