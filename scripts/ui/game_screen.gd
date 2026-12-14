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
## One tap made while the board was still animating, fired right after. (-1, -1) if none.
var queued_tap := Vector2i(-1, -1)
var undo_btn: Button
var hint_btn: Button
var ad_btn: Button
var _ad_used := false
var great_pulses := 0
## One entry per pulse that can still be undone: what it added outside the rules state.
var _undo_extras: Array = []
var replaying := false
var replay_paused := false
var replay_speed := 1.0
var replay_index := 0
var _replay_steps := 0
var _last_tick := 0
var run_id := 0
## Set as soon as the outcome is decided and recorded, which can be before the last animation ends.
var _summary: Dictionary = {}


func setup(m: Control, game_mode: String, options: Dictionary = {}) -> void:
	main = m
	mode = game_mode
	opts = options


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_start_game()
	_build()
	if replaying:
		_run_replay()
	get_tree().set_auto_accept_quit(true)


func _start_game() -> void:
	game = PulseGame.new()
	run_id = (randi() & 0x7fffffff) | 1
	if opts.has("replay"):
		var rp: Dictionary = opts["replay"]
		replaying = true
		level_def = Bosses.get_level(int(rp.get("level", 1))) if mode == "boss" else {}
		game.setup(int(rp["seed"]), GameModes.config(mode, int(rp.get("level", 0))))
		return
	if opts.has("resume"):
		var r: Dictionary = opts["resume"]
		if game.from_dict(r["game"]):
			run_id = int(r.get("id", 0))
			elapsed = float(r.get("elapsed", 0.0))
			time_left = float(r.get("time_left", 60.0))
			started = true
			great_pulses = int(opts.get("great", 0))
			_ad_used = int(opts.get("ad_used", 0)) == 1
			if mode == "daily":
				day = int(opts.get("day", SaveStore.day_number()))
			if mode == "challenge":
				level_def = Challenges.get_level(int(opts["level"]))
			if mode == "boss":
				level_def = Bosses.get_level(int(opts["level"]))
			if mode == "event":
				day = int(opts.get("day", 0))
				level_def = _event_level()
			return
		game = PulseGame.new()
	var level := int(opts.get("level", 0))
	if mode == "event":
		day = int(opts.get("day", 0))
		level_def = _event_level()
		game.setup(int(level_def["seed"]), level_def["cfg"])
		return
	var cfg := GameModes.config(mode, level)
	match mode:
		"daily":
			day = SaveStore.day_number()
		"time_attack":
			time_left = 60.0
		"challenge":
			level_def = Challenges.get_level(level)
		"boss":
			level_def = Bosses.get_level(level)
	var local_seed := int(Time.get_ticks_usec() % 2147483647)
	var seed_value := GameModes.seed_for(mode, day, level, int(opts.get("ranked_seed", local_seed)))
	game.setup(seed_value, cfg)


## Events are addressed by kind (opts.level: 1 weekly, 2 boss) and period (opts.day).
func _event_level() -> Dictionary:
	var kind: String = Events.KINDS[clampi(int(opts.get("level", 1)) - 1, 0, Events.KINDS.size() - 1)]
	return Events.get_event(kind, int(opts.get("day", 0)))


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
	var title_text := Loc.t(GameModes.title(mode)).to_upper()
	if mode == "challenge":
		title_text = Loc.t("CHALLENGE %s") % opts.get("level", "")
	elif mode == "boss" or mode == "event":
		title_text = Loc.t(String(level_def["name"])).to_upper()
	var title := UIKit.lbl(title_text, 40, Color(1, 1, 1, 0.8))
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
	best_label = UIKit.lbl(
		Loc.t("BEST %d") % hs if not _has_goal() and not replaying else "",
		32,
		Color(1, 1, 1, 0.55)
	)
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
	board.skin_id = String(Save.equipped("skin"))
	board.particle_id = String(Save.equipped("particles"))
	board.combo_id = String(Save.equipped("combo"))
	board.low_fx = bool(Save.setting("low_fx")) or bool(Save.setting("reduce_motion"))
	root.add_child(board)
	board.show_moves = bool(Save.setting("move_preview"))
	board.show_chain = bool(Save.setting("chain_preview"))
	board.bind(game)
	board.cell_tapped.connect(_on_tap)

	if replaying:
		root.add_child(_replay_bar(accent))
	var bar := UIKit.hbox(14)
	bar.visible = not replaying
	undo_btn = UIKit.btn("", Color(1, 1, 1, 0.8), 90, 36, _undo)
	undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_btn = UIKit.btn("HINT", accent, 90, 36, _hint)
	hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(undo_btn)
	bar.add_child(hint_btn)
	if can_offer_rewarded_undo():
		ad_btn = UIKit.btn("UNDO FOR AD", Color("ffb938"), 90, 30, _rewarded_undo)
		ad_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(ad_btn)
	root.add_child(bar)

	if _has_goal():
		goal_label.text = _goal_text()
		# the name of the board appears once the board has its size
		var intro := create_tween()
		intro.tween_interval(0.35)
		intro.tween_callback(board.float_note.bind(Loc.t(String(level_def.get("name", "Challenge"))), accent))
	elif mode == "time_attack":
		goal_label.text = Loc.t("Score as much as you can in 60 seconds")
	elif mode == "daily":
		goal_label.text = Loc.t("Same board for everyone today")
	else:
		goal_label.text = Loc.t("Tap a cell. Stones within reach slide towards it.")
	_update_hud(false)


func _has_goal() -> bool:
	return mode == "challenge" or mode == "boss" or mode == "event"


## The goal of a level and how far the round has come.
func _goal_text() -> String:
	var text := ""
	match mode:
		"challenge":
			text = Challenges.describe(level_def)
		"boss":
			text = Bosses.describe(level_def)
		"event":
			text = Events.describe(level_def)
	var value := int(level_def["goal"]["value"])
	return text + "\n" + Loc.t("Progress: %d / %d") % [mini(Challenges.progress(level_def, game), value), value]


func _run_replay() -> void:
	goal_label.text = Loc.t("REPLAY")
	var taps: Array = opts["replay"]["taps"]
	var waited := 0.0
	while replay_index < taps.size():
		await get_tree().process_frame
		if not is_inside_tree():
			return
		waited += get_process_delta_time() * replay_speed
		if _replay_steps == 0 and (replay_paused or waited < 0.8):
			continue
		waited = 0.0
		_replay_steps = maxi(0, _replay_steps - 1)
		var cell := int(taps[replay_index])
		replay_index += 1
		if cell < 0:
			if game.undo():
				board.sync_all()
				_update_hud(false)
			continue
		var res := game.apply_pulse(cell / PulseGame.SIZE, cell % PulseGame.SIZE)
		if bool(res["valid"]):
			await board.play(res["events"])
			if not is_inside_tree():
				return
			_update_hud()
	goal_label.text = Loc.t("Replay finished")


func _replay_bar(accent: Color) -> HBoxContainer:
	var bar := UIKit.hbox(14)
	var pause_replay := UIKit.btn("PAUSE", accent, 90, 36)
	pause_replay.pressed.connect(
		func() -> void:
			replay_paused = not replay_paused
			pause_replay.text = "PLAY ON" if replay_paused else "PAUSE"
	)
	var step := UIKit.btn(
		"STEP",
		Color(1, 1, 1, 0.8),
		90,
		36,
		func() -> void:
			if replay_paused and not board.busy:
				_replay_steps = 1
	)
	var speed := UIKit.btn("1x", Color(1, 1, 1, 0.8), 90, 36)
	speed.pressed.connect(
		func() -> void:
			replay_speed = 1.0 if replay_speed >= 4.0 else replay_speed * 2.0
			speed.text = "%dx" % int(replay_speed)
	)
	for b in [pause_replay, step, speed]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(b)
	return bar


func _highscore() -> int:
	match mode:
		"daily":
			return int(Save.data["daily_scores"].get(str(day), 0))
		"classic", "time_attack", "endless", "zen", "survival":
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
			_countdown()
			if time_left <= 0.0 and not board.busy:
				_finish("TIME UP")
	if absf(shown_score - game.score) > 0.5:
		shown_score = move_toward(
			shown_score, game.score, maxf(8.0, absf(game.score - shown_score) * 8.0 * delta)
		)
		score_label.text = _fmt(int(shown_score))


## Last five seconds of Time Attack: one tick per second, and the number grows unless motion is reduced.
func _countdown() -> void:
	var second := ceili(time_left)
	if second == _last_tick or second > 5 or second <= 0:
		return
	_last_tick = second
	Sfx.play("tap", 1.6)
	if not board.low_fx:
		time_label.pivot_offset = time_label.size / 2.0
		var tw := create_tween()
		tw.tween_property(time_label, "scale", Vector2(1.35, 1.35), 0.08)
		tw.tween_property(time_label, "scale", Vector2.ONE, 0.25)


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
	if mode == "time_attack" or mode == "zen":
		pulses_label.text = Loc.t("PULSES %d") % game.pulses_used
		time_label.text = "%d" % ceili(time_left) if mode == "time_attack" else ""
	else:
		pulses_label.text = Loc.t("PULSES %d") % game.pulses_left
		time_label.text = ""
	chain_label.text = Loc.t("BEST CHAIN x%d") % game.best_chain if game.best_chain > 0 else ""
	if _has_goal() and goal_label != null and not replaying:
		goal_label.text = _goal_text()
	if game.freeze_charges > 0:
		chain_label.text += "   " + Loc.t("FREEZE") + " %d" % game.freeze_charges
	if undo_btn != null:
		undo_btn.text = Loc.t("UNDO (%d)") % game.undo_charges
		undo_btn.disabled = not game.can_undo()


func _undo() -> void:
	if replaying or finished or paused or processing or board.busy or overlay != null:
		return
	if game.undo():
		if not _undo_extras.is_empty():
			var extra: Dictionary = _undo_extras.pop_back()
			time_left = maxf(0.0, time_left - float(extra["seconds"]))
			great_pulses -= int(extra["great"])
		_autosave()
		board.sync_all(true)
		Sfx.play("charge")
		_update_hud(false)
		goal_label.text = Loc.t("Undone")


## One per round, only with a working ad provider, and never in a mode that can reach a leaderboard
## (the server replays those runs with the normal number of undos).
func can_offer_rewarded_undo() -> bool:
	return (
		Services.ads.provider.available()
		and Consent.ads_allowed(Save.data["settings"])
		and not replaying
		and not _ad_used
		and not (mode in GameModes.RANKED)
	)


func _rewarded_undo() -> void:
	if _ad_used or finished or paused or processing or board.busy or overlay != null:
		return
	# nothing to take back yet: do not show an ad for a button that would stay grey
	if not game.has_history():
		goal_label.text = Loc.t("Make a pulse first.")
		return
	if Services.ads.request_rewarded_undo(game)["granted"]:
		_ad_used = true
		ad_btn.disabled = true
		_update_hud(false)
		_autosave()


func _hint() -> void:
	if replaying or finished or paused or processing or board.busy or overlay != null:
		return
	var cell := game.suggest()
	if cell.x >= 0:
		board.show_hint(cell)
		Sfx.play("tap", 1.2)


func _on_tap(row: int, col: int) -> void:
	if replaying or finished or paused or overlay != null:
		return
	if processing or board.busy:
		queued_tap = Vector2i(row, col)
		return
	var res := game.apply_pulse(row, col)
	if not res["valid"]:
		Sfx.play("tap", 0.8)
		Sfx.vibrate(40)
		board.reject(Vector2i(row, col))
		goal_label.text = Loc.t("That pulse moves nothing. It costs no pulse.")
		return
	processing = true
	var sm := PulseGame.summarize(res["events"])
	var extra := {"seconds": 0.0, "great": 0}
	if int(sm["chain"]) >= 3:
		great_pulses += 1
		extra["great"] = 1
	started = true
	if mode == "time_attack":
		var gain := (
			TimeBonus.seconds_for(int(sm["chain"]), bool(sm["perfect"])) + float(sm["seconds"])
		)
		if gain > 0.0:
			var before := time_left
			time_left = minf(TimeBonus.MAX_CLOCK, time_left + gain)
			extra["seconds"] = time_left - before
			board.float_note("+%d s" % int(gain), Color(0.5, 1, 0.8))
	_undo_extras.append(extra)
	if int(sm["best_group"]) >= 6:
		board.float_note(Loc.t("GREAT PULSE!"), Color(0.6, 1, 0.7))
	# Endless and Survival get harder over time: every ten pulses is a stage
	if (mode == "endless" or mode == "survival") and game.pulses_used % 10 == 0:
		board.float_note(Loc.t("STAGE %d") % (game.pulses_used / 10 + 1), Color(1, 0.6, 0.3))
		Sfx.play("levelup")
	# the rules state is final now: record or store it before anything can interrupt the animation
	var outcome := _outcome()
	if outcome.is_empty():
		_autosave()
	else:
		_record(outcome[1])
	if int(sm["chain"]) >= 2:
		board.float_note(
			Loc.t("CHAIN x%d") % int(sm["chain"]) + "  +%d" % int(sm["points"]), Color(1, 0.9, 0.4)
		)
	if bool(sm["perfect"]):
		board.float_note(Loc.t("PERFECT CLEAR!"), Color(1, 0.9, 0.3))
	var pulse_tw := create_tween()
	score_label.pivot_offset = score_label.size / 2.0
	pulse_tw.tween_property(score_label, "scale", Vector2(1.06, 1.06), 0.08)
	pulse_tw.tween_property(score_label, "scale", Vector2.ONE, 0.12)
	await board.play(res["events"])
	if not is_inside_tree():
		return
	processing = false
	_update_hud()
	if not outcome.is_empty():
		_finish(outcome[0], outcome[1])
	elif mode == "time_attack" and time_left <= 0.0:
		_finish("TIME UP")
	elif queued_tap.x >= 0:
		var next := queued_tap
		queued_tap = Vector2i(-1, -1)
		_on_tap(next.x, next.y)


## [title, won] if the last pulse ended the round, otherwise [].
func _outcome() -> Array:
	if mode == "challenge" and Challenges.goal_met(level_def, game):
		return ["CHALLENGE COMPLETE", true]
	if mode == "boss" and Bosses.goal_met(level_def, game):
		return ["BOSS DEFEATED", true]
	if mode == "event" and Challenges.goal_met(level_def, game):
		return ["EVENT COMPLETE", true]
	if game.game_over:
		return ["NO MOVES LEFT" if game.over_reason == "stuck" else "GAME OVER", false]
	return []


## Writes the run to the save file, once.
func _record(won: bool) -> void:
	if not _summary.is_empty():
		return
	var run := {
		"mode": mode,
		"score": game.score,
		"pulses": game.pulses_used,
		"cleared": game.total_cleared,
		"chain": game.best_chain,
		"duration": elapsed,
		"perfect": game.perfect_clears,
		"specials": game.specials_triggered,
		"day": day,
		"challenge": int(opts.get("level", 0)),
		"won": won,
		"stars": Challenges.stars_for(level_def, game) if won else 0,
		"best_pulse": game.best_pulse,
		"great_pulses": great_pulses,
		"chain_hist": game.chain_hist.duplicate(),
		# an undo from an ad is not in the tap log, so such a run cannot be replayed faithfully
		"taps": [] if _ad_used else game.tap_log.duplicate(),
		"seed": game.initial_seed,
		"resume_id": run_id,
		"event": level_def.get("id", "") if mode == "event" else "",
		"event_kind": level_def.get("kind", "") if mode == "event" else "",
	}
	_summary = Save.record_run(run)


func _finish(title: String, won: bool = false) -> void:
	if finished:
		return
	finished = true
	var stars := Challenges.stars_for(level_def, game) if won else 0
	_record(won)
	if _has_goal() and not won:
		title = "NOT QUITE"
	Sfx.play("highscore" if _summary["new_best"] or won else "gameover")
	await get_tree().create_timer(0.5).timeout
	if is_inside_tree():
		_show_result(title, _summary, won, stars)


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
	if int(summary["event_coins"]) > 0:
		box.add_child(
			UIKit.lbl(Loc.t("Event reward: %d coins") % int(summary["event_coins"]), 38, Color(1, 0.85, 0.3))
		)
	if summary["practice"]:
		box.add_child(UIKit.lbl("PRACTICE RUN, FIRST TRY COUNTS", 34, Color(1, 1, 1, 0.7)))
	if summary["new_best"]:
		var nb := UIKit.lbl("NEW RECORD", 56, Color(1, 0.9, 0.3))
		box.add_child(nb)
		nb.pivot_offset = Vector2(400, 30)
		var tw := nb.create_tween().set_loops()
		tw.tween_property(nb, "scale", Vector2(1.08, 1.08), 0.5)
		tw.tween_property(nb, "scale", Vector2.ONE, 0.5)
	if won:
		box.add_child(UIKit.lbl("*".repeat(stars) + "-".repeat(3 - stars), 80, Color(1, 0.85, 0.2)))
	box.add_child(
		UIKit.lbl(
			Loc.t("+%d XP   LEVEL %d") % [summary["xp"], summary["level"]], 38, Color(1, 1, 1, 0.8)
		)
	)
	if summary["leveled_up"]:
		var lu := UIKit.lbl("LEVEL UP!", 60, Color(0.6, 1, 0.7))
		box.add_child(lu)
		if not CosmeticFx.reduce_motion:
			lu.modulate.a = 0.0
			var lt := lu.create_tween()
			lt.tween_interval(0.3)
			lt.tween_property(lu, "modulate:a", 1.0, 0.25)
			lt.tween_property(lu, "scale", Vector2(1.15, 1.15), 0.15)
			lt.tween_property(lu, "scale", Vector2.ONE, 0.2)
		Sfx.play("levelup")
	for rank_name in summary["mastery_ranks"]:
		box.add_child(UIKit.lbl(Loc.t("Combo mastery: %s") % Loc.t(rank_name), 34, Color(1, 0.85, 0.3)))
	for item in summary["items"]:
		box.add_child(
			UIKit.lbl(Loc.t("New look: %s") % Loc.t(String(Cosmetics.item(item)["name"])), 34, Color(0.7, 0.9, 1))
		)
	box.add_child(
		UIKit.lbl(
			(
				Loc.t("Pulses %d   Popped %d   Best chain x%d")
				% [game.pulses_used, game.total_cleared, game.best_chain]
			),
			32,
			Color(1, 1, 1, 0.6)
		)
	)
	if game.tap_log.size() > OnlineService.MAX_LOG_ENTRIES:
		var note := UIKit.lbl(
			Loc.t("Over %d moves: no replay and no leaderboard entry") % OnlineService.MAX_LOG_ENTRIES,
			30,
			Color(1, 0.75, 0.4)
		)
		note.name = "LongRoundNote"
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size = Vector2(700, 0)
		note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(note)
	# only a few names, so that the buttons below never leave the screen
	for a in summary["unlocked"].slice(0, 3):
		box.add_child(UIKit.lbl(Loc.t("Achievement: %s") % Loc.t(a[1]), 36, Color(0.6, 1, 0.7)))
	var more: int = summary["unlocked"].size() - 3
	if more > 0:
		box.add_child(UIKit.lbl(Loc.t("+%d more achievements") % more, 30, Color(0.6, 1, 0.7)))
	if not summary["unlocked"].is_empty():
		Sfx.play("unlock")
	var buttons := UIKit.vbox(16)
	buttons.custom_minimum_size = Vector2(700, 0)
	var wrap := CenterContainer.new()
	wrap.add_child(buttons)
	box.add_child(wrap)
	if mode == "challenge" and won and int(opts["level"]) < Challenges.COUNT:
		buttons.add_child(
			UIKit.btn(
				"NEXT CHALLENGE",
				accent,
				120,
				44,
				func() -> void: main.start_game("challenge", {"level": int(opts["level"]) + 1})
			)
		)
	if mode == "boss" and won and int(opts["level"]) < Bosses.COUNT:
		buttons.add_child(
			UIKit.btn(
				"NEXT BOSS",
				accent,
				120,
				44,
				func() -> void: main.start_game("boss", {"level": int(opts["level"]) + 1})
			)
		)
	var again := "TRY AGAIN" if _has_goal() and not won else "PLAY AGAIN"
	if mode != "daily":
		buttons.add_child(
			UIKit.btn(again, accent, 120, 44, _restart)
		)
	else:
		buttons.add_child(UIKit.btn("SHARE RESULT", accent, 120, 44, _share))
	if OnlineScreen.can_offer(mode, game, summary["practice"], replaying):
		if _has_ranked_seed():
			buttons.add_child(OnlineScreen.submit_button(OnlineService.ranked_run(mode, game, day)))
		else:
			var offline := UIKit.lbl("Played offline, not for the leaderboard", 30, Color(1, 1, 1, 0.6))
			offline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			offline.custom_minimum_size = Vector2(700, 0)
			buttons.add_child(offline)
	buttons.add_child(
		UIKit.btn("MENU", Color(1, 1, 1, 0.8), 110, 40, func() -> void: main.show_menu())
	)


## Daily has its seed from the day; other ranked rounds need the one from the server.
func _has_ranked_seed() -> bool:
	return not OnlineService.needs_seed(mode) or int(opts.get("ranked_seed", -1)) == game.initial_seed


func _share() -> void:
	var text := (
		Loc.t("Pulse Pop Daily #%d: %d points, best chain x%d") % [day, game.score, game.best_chain]
	)
	DisplayServer.clipboard_set(text)
	Sfx.play("unlock")
	goal_label.text = Loc.t("Result copied to clipboard")


# ---- pause ---------------------------------------------------------------------------------


func _notification(what: int) -> void:
	if not is_inside_tree():
		return
	if not _summary.is_empty() and not finished:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if finished or replaying:
			main.show_menu()
		elif paused:
			_resume()
		else:
			_store_round()
			_pause()
	elif what == NOTIFICATION_APPLICATION_PAUSED and not finished and not replaying:
		_store_round()
		_pause()


func _can_store() -> bool:
	return started and _summary.is_empty() and not replaying and not game.game_over


## Explicit save (leaving the app or the round): replaces whatever round was stored before.
func _store_round() -> void:
	if _can_store():
		Save.store_resume(mode, _resume_opts(), game.to_dict(), elapsed, time_left, run_id)


func _autosave() -> void:
	if _can_store():
		Save.autosave_resume(mode, _resume_opts(), game.to_dict(), elapsed, time_left, run_id)


## A fresh round of the same mode and level: never the resume snapshot or replay this screen started from.
func _restart() -> void:
	if Save.drop_round(mode, run_id):
		Save.save()
	var fresh := opts.duplicate()
	var keys := ["resume", "replay", "great", "ad_used"]
	if mode != "event":
		keys.append("day")
	for key in keys:
		fresh.erase(key)
	main.start_game(mode, fresh)


## Zen has practically unlimited pulses, so the player decides when the round is over.
func _finish_round() -> void:
	_resume()
	_finish("ROUND COMPLETE")


func _pause() -> void:
	if replaying:
		main.show_menu()
		return
	if finished or paused or not _summary.is_empty():
		return
	paused = true
	queued_tap = Vector2i(-1, -1)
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
		buttons.add_child(UIKit.btn("RESTART", accent, 110, 42, _restart))
	if mode == "zen" and started:
		buttons.add_child(UIKit.btn("FINISH ROUND", accent, 110, 42, _finish_round))
	buttons.add_child(UIKit.btn("SAVE AND LEAVE", Color(1, 1, 1, 0.8), 110, 42, _save_and_leave))


func _save_and_leave() -> void:
	_store_round()
	main.show_menu()


func _resume_opts() -> Dictionary:
	var o := {}
	if opts.has("level"):
		o["level"] = int(opts["level"])
	if mode == "daily" or mode == "event":
		o["day"] = day
	o["great"] = great_pulses
	if _ad_used:
		o["ad_used"] = 1
	if opts.has("ranked_seed"):
		o["ranked_seed"] = int(opts["ranked_seed"])
	return o


func _resume() -> void:
	paused = false
	if overlay != null:
		overlay.queue_free()
		overlay = null
