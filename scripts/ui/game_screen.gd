class_name GameScreen
extends Control
## One round of any mode: the state and the flow of play. HUD, overlays, replay and saving are in scripts/ui/game.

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
var _hints := MoveHint.new()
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
	GameHud.build(self)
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
	var random_seed := int(opts.get("duel_seed", opts.get("ranked_seed", local_seed)))
	var seed_value := GameModes.seed_for(mode, day, level, random_seed)
	game.setup(seed_value, cfg)


## Events are addressed by kind (opts.level: 1 weekly, 2 boss) and period (opts.day).
func _event_level() -> Dictionary:
	var kind: String = Events.KINDS[clampi(int(opts.get("level", 1)) - 1, 0, Events.KINDS.size() - 1)]
	return Events.get_event(kind, int(opts.get("day", 0)))


func _has_goal() -> bool:
	return mode == "challenge" or mode == "boss" or mode == "event"


func _run_replay() -> void:
	await ReplayView.run(self)


func _replay_bar(accent: Color) -> HBoxContainer:
	return ReplayView.bar(self, accent)


func _exit_tree() -> void:
	_hints.shutdown()


func _process(delta: float) -> void:
	if _hints.pending():
		if finished or paused or processing or board.busy or overlay != null:
			_hints.cancel()
		_show_hint(_hints.poll(game))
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


func _countdown() -> void:
	GameHud.countdown(self)


static func _fmt(n: int) -> String:
	var s := str(n)
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += ","
		out += s[i]
	return out


func _update_hud(animate: bool = true) -> void:
	GameHud.update(self, animate)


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
	var res: Dictionary = await Services.ads.request_rewarded_undo(game)
	# the round may have ended or been left while the ad was running
	if not is_inside_tree() or finished:
		return
	if res["granted"]:
		_ad_used = true
		ad_btn.disabled = true
		_update_hud(false)
		_autosave()


func _hint() -> void:
	if replaying or finished or paused or processing or board.busy or overlay != null:
		return
	_show_hint(_hints.request(game))


func _show_hint(cell: Vector2i) -> void:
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
	for event in res["events"]:
		if event["type"] == "blast":
			Services.analytics.track("special_used", {"kind": int(event["kind"])})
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
	if not board.low_fx:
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


func _record(won: bool) -> void:
	RoundSaver.record(self, won)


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
	ResultView.show(self, title, summary, won, stars)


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


func _store_round() -> void:
	RoundSaver.store(self)


func _autosave() -> void:
	RoundSaver.autosave(self)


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


## Leaving the result screen is the one place between rounds where an ad may come (off by default, see AdPolicy).
func _leave_result(then: Callable) -> void:
	if Consent.ads_allowed(Save.data["settings"]):
		await Services.ads.maybe_show_interstitial(
			int(Save.data["stats"]["rounds"]),
			Save.data["entitlements"]["products"],
			int(Time.get_unix_time_from_system())
		)
	if is_inside_tree():
		then.call()


## Zen has practically unlimited pulses, so the player decides when the round is over.
func _finish_round() -> void:
	_resume()
	_finish("ROUND COMPLETE")


func _pause() -> void:
	PauseMenu.open(self)


func _save_and_leave() -> void:
	_store_round()
	main.show_menu()


func _resume_opts() -> Dictionary:
	return RoundSaver.resume_opts(self)


func _resume() -> void:
	paused = false
	if overlay != null:
		overlay.queue_free()
		overlay = null
