extends Node
## Integration test: drives the real UI (menus, every mode, pause, game over, persistence).
## Run as a scene so the autoloads exist:  godot --headless --path . res://tests/ui_smoke.tscn

var failures := 0
var checks := 0


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("  FAIL: ", label)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	Save.path = "user://ui_smoke_save.json"
	Save.reset_all()
	var main_scene: Control = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main_scene)
	await frames(10)
	for screen_name in [
		"challenges",
		"bosses",
		"events",
		"online",
		"profile",
		"achievements",
		"cosmetics",
		"rewards",
		"settings",
		"leaderboards",
		"shop",
		"about",
		"privacy",
		"support"
	]:
		main_scene.show_screen(screen_name)
		await frames(3)
		check(
			main_scene.current != null and main_scene.current.is_inside_tree(),
			"screen '%s' builds" % screen_name
		)
	main_scene.show_menu()
	await frames(3)
	check(main_scene.current != null, "menu builds")
	var rounds_before := int(Save.data["stats"]["rounds"])
	for mode in [
		"classic", "daily", "endless", "time_attack", "challenge", "zen", "survival", "boss"
	]:
		main_scene.start_game(mode, {"level": 1})
		await frames(3)
		var gs: GameScreen = main_scene.current
		check(gs is GameScreen, "%s starts" % mode)
		if mode == "classic":
			gs._pause()
			check(gs.paused, "pause works")
			gs._resume()
			check(not gs.paused, "resume works")
		var guard := 0
		while not gs.finished and guard < 60:
			var moves := gs.game.valid_pulses()
			if moves.is_empty():
				break
			var m: Vector2i = moves[guard % moves.size()]
			gs._on_tap(m.x, m.y)
			while gs.board.busy:
				await frames(1)
			if mode == "time_attack" and guard == 3:
				gs.time_left = 0.0
				await frames(3)
			guard += 1
			await frames(1)
		check(
			gs.finished or mode in ["challenge", "boss", "zen"],
			"%s finishes (finished=%s)" % [mode, gs.finished]
		)
		await frames(40)
	check(
		int(Save.data["stats"]["rounds"]) > rounds_before, "finished rounds are recorded in stats"
	)
	check(int(Save.data["stats"]["pulses"]) > 0, "pulses are counted")
	var saved_xp := int(Save.data["xp"])
	var again := SaveStore.new()
	again.path = Save.path
	again.load_data()
	check(int(again.data["xp"]) == saved_xp, "progress persists to disk")
	again.free()
	await _extra_checks(main_scene)
	await _paket5_checks(main_scene)
	for suffix in ["", ".bak", ".tmp", ".corrupt"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path + suffix))
	print("UI smoke: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


## Chain preview, special effects, rewarded undo gating, replay controls and the events screen.
func _feature_checks(main_scene: Control) -> void:
	Save.set_setting("chain_preview", true)
	Save.data["resume"] = {}
	main_scene.start_game("zen")
	await frames(3)
	var gs: GameScreen = main_scene.current
	check(gs.board.show_chain, "chain preview follows the setting")
	var m: Vector2i = gs.game.valid_pulses()[0]
	gs.board.preview = Vector2i(m.x, m.y)
	gs.board.overlay_layer.queue_redraw()
	await frames(3)
	check(not gs.board._preview_chain.is_empty(), "chain preview is computed for the held cell")
	for kind in Sfx.SPECIAL_SOUNDS:
		gs.board._special_effect(kind, Vector2(100, 100))
	await frames(6)
	check(gs.ad_btn == null, "no rewarded button without an ad provider")
	await _interface_checks(main_scene)
	Services.ads = AdService.new()
	Services.ads.provider = AdService.TestProvider.new()
	await _consent_checks(main_scene)
	await _splash_checks(main_scene)
	main_scene.start_game("zen", {"new": true})
	await frames(3)
	gs = main_scene.current
	check(gs.ad_btn != null, "rewarded button appears with a provider")
	var undos: int = gs.game.undo_charges
	await gs._rewarded_undo()
	check(gs.game.undo_charges == undos, "no ad before there is a pulse to take back")
	var first: Vector2i = gs.game.suggest()
	gs._on_tap(first.x, first.y)
	while gs.processing or gs.board.busy:
		await frames(1)
	undos = gs.game.undo_charges
	await gs._rewarded_undo()
	await gs._rewarded_undo()
	check(gs.game.undo_charges == undos + 1, "one rewarded undo per round")
	check(int(gs._resume_opts().get("ad_used", 0)) == 1, "a resumed round remembers the used ad")
	main_scene.start_game("classic", {"new": true})
	await frames(3)
	check((main_scene.current as GameScreen).ad_btn == null, "ranked modes never offer the rewarded undo")
	Services.ads = AdService.new()
	Save.set_setting("chain_preview", false)
	var seed_value := 4242
	var source := PulseGame.new()
	source.setup(seed_value, GameModes.config("classic"))
	var taps: Array = []
	for i in 3:
		var mv: Vector2i = source.valid_pulses()[0]
		source.apply_pulse(mv.x, mv.y)
		taps.append(PulseGame.cell_index(mv.x, mv.y))
	main_scene.start_game("classic", {"replay": {"seed": seed_value, "taps": taps, "mode": "classic"}})
	await frames(3)
	gs = main_scene.current
	gs.replay_paused = true
	await get_tree().create_timer(1.2).timeout
	check(gs.replay_index == 0, "a paused replay does not move")
	gs._replay_steps = 1
	await frames(5)
	check(gs.replay_index == 1, "step plays exactly one pulse")
	gs.replay_paused = false
	gs.replay_speed = 4.0
	var wait := 0
	while gs.replay_index < 3 and wait < 2000:
		await frames(1)
		wait += 1
	check(gs.replay_index == 3, "replay runs to the end")
	# online page, signed out and signed in (no request is made by building it)
	var svc := OnlineService.new()
	svc.base_url = "https://example.invalid"
	svc.anon_key = "anon-test-value"
	for token in ["", "token"]:
		svc.access_token = token
		var page := OnlineScreen.build(main_scene, svc)
		add_child(page)
		await frames(3)
		check(page.find_children("*", "LineEdit", true, false).size() >= 2, "online page offers the e-mail form")
		page.queue_free()
	main_scene.show_screen("events")
	await frames(3)
	check(main_scene.current.is_inside_tree(), "events screen builds with the active events")
	main_scene.show_menu()
	await frames(3)


func _extra_checks(main_scene: Control) -> void:
	# rewards screen: claim the daily reward through the screen's own button path
	var coins_before := Inventory.coins(Save.data)
	Progression.claim_daily(Save.data, SaveStore.day_number())
	check(Inventory.coins(Save.data) > coins_before, "daily reward adds coins")
	main_scene.show_screen("rewards")
	await frames(3)
	check(
		main_scene.current is Control and main_scene.current.is_inside_tree(),
		"rewards screen builds after a claim"
	)

	main_scene.show_screen("help")
	await frames(3)
	check(main_scene.current != null and main_scene.current.is_inside_tree(), "help screen builds")
	# tutorial: play every board step with its scripted tap
	Save.set_setting("tutorial_done", false)
	main_scene.start_tutorial()
	await frames(3)
	var tut: TutorialScreen = main_scene.current
	check(tut is TutorialScreen, "tutorial starts")
	var guard := 0
	while (
		is_instance_valid(tut)
		and tut.is_inside_tree()
		and tut.index < tut.steps.size() - 1
		and guard < 10
	):
		var st: Dictionary = tut.steps[tut.index]
		if st.has("tap"):
			var wrong := Vector2i(0, 6) if st["tap"] != Vector2i(0, 6) else Vector2i(6, 6)
			tut._on_tap(wrong.x, wrong.y)
			check(
				not tut.step_done, "wrong tap does not complete tutorial step %d" % (tut.index + 1)
			)
			tut._on_tap(st["tap"].x, st["tap"].y)
			var wait := 0
			while not tut.step_done and wait < 400:
				await frames(1)
				wait += 1
			check(tut.step_done, "tutorial step %d completes by its scripted tap" % (tut.index + 1))
		tut._next()
		guard += 1
	check(tut.index == tut.steps.size() - 1, "tutorial reaches the last step")
	tut._next()
	await frames(3)
	check(
		bool(Save.setting("tutorial_done")) and not (main_scene.current is TutorialScreen),
		"tutorial finish marks it done and returns to menu"
	)
	# game screen: undo and hint buttons, double-tap guard
	main_scene.start_game("classic")
	await frames(3)
	var gs: GameScreen = main_scene.current
	var m: Vector2i = gs.game.valid_pulses()[0]
	var score_before := gs.game.score
	var used_before := gs.game.pulses_used
	gs._on_tap(m.x, m.y)
	check(gs.game.pulses_used == used_before + 1, "a tap fires one pulse")
	while gs.processing or gs.board.busy:
		await frames(1)
	check(gs.game.can_undo(), "undo available after a pulse")
	gs._undo()
	check(
		gs.game.pulses_used == used_before and gs.game.score == score_before,
		"undo restores the previous state"
	)
	gs._hint()
	var hint_deadline := Time.get_ticks_msec() + 2000
	while gs.board.hint_cell.x < 0 and Time.get_ticks_msec() < hint_deadline:
		await frames(1)
	check(gs.board.hint_cell.x >= 0, "hint highlights a cell")
	# resume: leave mid-round, then resume from the menu
	gs._on_tap(m.x, m.y)
	while gs.processing or gs.board.busy:
		await frames(1)
	var grid_at_leave := gs.game.grid.duplicate()
	gs._pause()
	gs._save_and_leave()
	await frames(3)
	check(Save.has_resume(), "leaving mid-round stores a resume")
	Screens._resume_round(main_scene)
	await frames(3)
	var gs2: GameScreen = main_scene.current
	check(gs2 is GameScreen and gs2.game.grid == grid_at_leave, "resumed round has the same board")
	check(Save.has_resume(), "saved round stays stored until it is finished")
	main_scene.show_menu()
	await frames(3)
	await _buffer_checks(main_scene)
	await _long_round_checks(main_scene)
	await _ranked_seed_checks(main_scene)
	await _regression_checks(main_scene)
	await _feature_checks(main_scene)
	# language switch rebuilds every screen in German
	Save.set_setting("language", "de")
	Loc.apply("de")
	for screen_name in [
		"settings",
		"help",
		"privacy",
		"bosses",
		"leaderboards",
		"cosmetics",
		"rewards",
		"achievements"
	]:
		main_scene.show_screen(screen_name)
		await frames(3)
		check(
			main_scene.current != null and main_scene.current.is_inside_tree(),
			"german screen '%s' builds" % screen_name
		)
	await _layout_checks(main_scene)
	main_scene.start_game("boss", {"level": 1})
	await frames(3)
	check(main_scene.current is GameScreen, "boss starts in german")
	# watch the stored personal best: the replay screen plays taps without touching the save
	var probe := PulseGame.new()
	probe.setup(4321, GameModes.config("zen"))
	var taps: Array = []
	for i in 3:
		var mv := probe.valid_pulses()
		if mv.is_empty():
			break
		probe.apply_pulse(mv[0].x, mv[0].y)
		taps.append(PulseGame.cell_index(mv[0].x, mv[0].y))
	var rounds_before := int(Save.data["stats"]["rounds"])
	main_scene.start_game(
		"zen", {"replay": {"seed": 4321, "level": 0, "score": probe.score, "taps": taps}}
	)
	await frames(3)
	var rp: GameScreen = main_scene.current
	check(rp is GameScreen and rp.replaying, "replay starts")
	var wait_r := 0
	while rp.game.pulses_used < taps.size() and wait_r < 600:
		await frames(1)
		wait_r += 1
	check(
		rp.game.score == probe.score and rp.game.grid == probe.grid,
		"replay reproduces the stored run"
	)
	check(int(Save.data["stats"]["rounds"]) == rounds_before, "a replay does not change statistics")
	Save.set_setting("language", "auto")
	Loc.apply("en")
	main_scene.show_menu()
	await frames(3)


func _settle(gs: GameScreen) -> void:
	while gs.processing or gs.board.busy:
		await frames(1)


func _find_button(node: Node, text: String) -> Button:
	if node is Button and node.text == text:
		return node
	for c in node.get_children():
		var found := _find_button(c, text)
		if found != null:
			return found
	return null


## With an ad provider, nothing is offered until a player who is old enough has switched it on.
func _consent_checks(main_scene: Control) -> void:
	main_scene.start_game("zen", {"new": true})
	await frames(3)
	check((main_scene.current as GameScreen).ad_btn == null, "no rewarded button without consent")
	main_scene.show_menu()
	await frames(3)
	var save_btn := _find_button(main_scene.current, "SAVE CHOICE")
	check(save_btn != null, "the menu asks once when ads are possible")
	if save_btn == null:
		return
	var years: Array = main_scene.current.find_children("*", "SpinBox", true, false)
	(years[0] as SpinBox).value = 2000
	_find_button(main_scene.current, "Rewarded ads:  OFF").pressed.emit()
	await frames(1)
	save_btn.pressed.emit()
	await frames(3)
	check(Consent.ads_allowed(Save.data["settings"]), "the choice is stored")
	check(_find_button(main_scene.current, "SAVE CHOICE") == null, "not asked again")
	main_scene.show_screen("settings")
	await frames(3)
	check(_find_button(main_scene.current, "Privacy choices") != null, "changeable in settings")
	main_scene.show_screen("consent")
	await frames(3)
	check(main_scene.current.find_children("*", "SpinBox", true, false).is_empty(), "no second age entry")
	_find_button(main_scene.current, "SAVE CHOICE").pressed.emit()
	await frames(3)
	check(Consent.ads_allowed(Save.data["settings"]), "editing preferences preserves adult status")


## A tap ends the splash at once; the timer that is still running must not switch screens again.
func _splash_checks(main_scene: Control) -> void:
	Save.set_setting("tutorial_done", true)
	main_scene.show_splash()
	await frames(3)
	var splash: Control = main_scene.current
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	splash.gui_input.emit(tap)
	await frames(3)
	check(main_scene.on_menu, "a tap skips the splash")
	main_scene.show_screen("settings")
	var shown: Control = main_scene.current
	await main_scene.get_tree().create_timer(1.6).timeout
	check(main_scene.current == shown, "the splash timer does nothing after a skip")
	main_scene.show_menu()
	await frames(3)


func _count(node: Node, script_class: String) -> int:
	var script: Script = node.get_script()
	var n := 1 if script != null and script.get_global_name() == script_class else 0
	for c in node.get_children():
		n += _count(c, script_class)
	return n


func _texts(node: Node, out: Array) -> Array:
	if node is Label or node is Button:
		out.append(String(node.text))
	for c in node.get_children():
		_texts(c, out)
	return out


func _scroll_parent(node: Node) -> ScrollContainer:
	while node != null and not node is ScrollContainer:
		node = node.get_parent()
	return node as ScrollContainer


## Every button of an overlay is either on the screen or can be scrolled to, and none is wider than the screen.
func _buttons_reachable(node: Node, width: float, label: String) -> void:
	if node is Button and node.is_visible_in_tree():
		var scroll := _scroll_parent(node)
		check(scroll != null, "%s: '%s' can be scrolled to" % [label, node.text])
		var rect: Rect2 = node.get_global_rect()
		check(rect.position.x >= 0.0 and rect.end.x <= width + 1.0, "%s: '%s' fits the width" % [label, node.text])
	for c in node.get_children():
		_buttons_reachable(c, width, label)


func _interface_checks(main_scene: Control) -> void:
	Save.reset_all()
	Save.set_setting("tutorial_done", true)

	# stars and check marks are drawn, not typed
	Save.data["challenges"] = {"1": 2}
	Save.data["bosses"] = {"1": 3}
	for screen_name in ["challenges", "bosses", "achievements", "rewards"]:
		main_scene.show_screen(screen_name)
		await frames(3)
		var typed := _texts(main_scene.current, []).filter(
			func(s: String) -> bool: return s.contains("*") or s.contains("[x]") or s.contains("[ ]")
		)
		check(typed.is_empty(), "%s draws its marks: %s" % [screen_name, str(typed.slice(0, 3))])
	main_scene.show_screen("challenges")
	await frames(3)
	check(_count(main_scene.current, "StarRow") == 60, "every level on the map has its stars")
	var second := _find_button(main_scene.current, "2")
	var third := _find_button(main_scene.current, "3")
	check(second != null and not second.disabled, "the level after a solved one is open")
	check(third != null and third.disabled, "levels further on are locked")
	main_scene.show_screen("achievements")
	await frames(3)
	check(_count(main_scene.current, "CheckMark") == Achievements.LIST.size(), "trophies use check marks")

	# the menu shows game modes, progress has its own page
	main_scene.show_menu()
	await frames(3)
	for text in ["SCORES", "PROFILE", "TROPHIES", "REWARDS", "LOOKS"]:
		check(_find_button(main_scene.current, text) == null, "menu without %s" % text)
	var progress := _find_button(main_scene.current, "PROGRESS")
	check(progress != null, "menu leads to progress")
	if progress != null:
		progress.pressed.emit()
		await frames(3)
		for text in ["SCORES", "PROFILE", "TROPHIES", "REWARDS", "LOOKS"]:
			check(_find_button(main_scene.current, text) != null, "progress has %s" % text)
	main_scene.show_menu()
	await frames(3)
	var bias := int(Time.get_time_zone_from_system()["bias"])
	var clock := SaveStore.day_change_clock(bias)
	check(
		_texts(main_scene.current, []).any(func(s: String) -> bool: return s.contains(clock)),
		"the menu says when the Daily changes"
	)

	# one music loop for the menu, another one for rounds
	check(Sfx.track == "menu", "menu music in the menu")
	var menu_stream: AudioStream = Sfx._music.stream
	main_scene.start_game("classic")
	await frames(3)
	check(Sfx.track == "game" and Sfx._music.stream != menu_stream, "rounds have their own loop")

	# pause and result in German with the largest text
	Loc.apply("de")
	CosmeticFx.text_scale = 1.5
	main_scene.start_game("classic")
	await frames(3)
	var gs: GameScreen = main_scene.current
	var width: float = get_viewport().get_visible_rect().size.x
	gs._pause()
	await frames(3)
	_buttons_reachable(gs.overlay, width, "pause")
	gs._resume()
	await frames(3)
	var summary := {
		"event_coins": 40, "practice": false, "new_best": true, "xp": 120, "level": 9, "leveled_up": true,
		"mastery_ranks": [], "items": [], "unlocked": Achievements.LIST.slice(0, 5)
	}
	ResultView.show(gs, "CHALLENGE COMPLETE", summary, true, 2)
	await frames(3)
	_buttons_reachable(gs.overlay, width, "result")
	check(_count(gs.overlay, "StarRow") == 1, "result shows drawn stars")
	CosmeticFx.text_scale = 1.0
	Loc.apply("en")
	main_scene.show_menu()
	await frames(3)


## One tap made while the board is still animating is kept and fired afterwards.
func _buffer_checks(main_scene: Control) -> void:
	Save.data["resume"] = {}
	main_scene.start_game("zen", {"new": true})
	await frames(3)
	var gs: GameScreen = main_scene.current
	var first: Vector2i = gs.game.valid_pulses()[0]
	gs._on_tap(first.x, first.y)
	var next: Vector2i = gs.game.valid_pulses()[0]
	# through the board, the way a finger arrives
	var at := gs.board.origin + gs.board._center(next.x, next.y)
	for pressed in [true, false, true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = at
		gs.board._gui_input(ev)
	check(gs.game.pulses_used == 1, "a tap during the animation does not fire at once")
	await _settle(gs)
	await _settle(gs)
	check(gs.game.pulses_used == 2, "exactly one buffered tap fires (%d pulses)" % gs.game.pulses_used)
	gs._on_tap(gs.game.valid_pulses()[0].x, gs.game.valid_pulses()[0].y)
	gs._on_tap(gs.game.valid_pulses()[0].x, gs.game.valid_pulses()[0].y)
	gs._pause()
	await frames(40)
	gs._resume()
	await frames(3)
	check(gs.game.pulses_used == 3, "pausing drops the buffered tap")
	main_scene.show_menu()
	await frames(3)


## Replays are kept up to the same length the leaderboard accepts; beyond that the player is told why.
func _long_round_checks(main_scene: Control) -> void:
	var taps: Array = []
	taps.resize(500)
	taps.fill(0)
	for length in [500, OnlineService.MAX_LOG_ENTRIES + 1]:
		var too_long: bool = length > OnlineService.MAX_LOG_ENTRIES
		Save.data["resume"] = {}
		Save.data["replays"].erase("zen")
		Save.data["highscores"]["zen"] = 0
		main_scene.start_game("zen", {"new": true})
		await frames(3)
		var gs: GameScreen = main_scene.current
		taps.resize(length)
		taps.fill(0)
		gs.game.tap_log.assign(taps)
		gs.game.score = 10
		gs._finish_round()
		# the result view appears half a second after the round ends
		await main_scene.get_tree().create_timer(0.8).timeout
		await frames(3)
		check(gs.overlay != null, "result view is up")
		check(Save.data["replays"].has("zen") != too_long, "replay kept at %d moves: %s" % [length, not too_long])
		var note := gs.find_children("*", "Label", true, false).filter(
			func(l: Label) -> bool: return l.name.begins_with("LongRoundNote")
		)
		check(note.size() == (1 if too_long else 0), "long round note at %d moves" % length)
	main_scene.show_menu()
	await frames(3)


## A ranked round is built from the server's seed; without one it cannot be submitted.
func _ranked_seed_checks(main_scene: Control) -> void:
	var real := OnlineService.shared()
	var svc := OnlineService.new()
	svc.transport = SuiteOnline.MockTransport.new()
	svc.session_path = "user://test_seed_session.json"
	svc.base_url = "https://demo.invalid"
	svc.anon_key = "anon-test-value"
	OnlineService._shared = svc
	await svc.sign_in_anonymously()
	for has_seed in [true, false]:
		svc.seeds = {"classic": {"seed": 4242, "at": int(Time.get_unix_time_from_system())}} if has_seed else {}
		(svc.transport as SuiteOnline.MockTransport).reachable = has_seed
		Save.data["resume"] = {}
		main_scene.start_game("classic", {"new": true})
		await frames(3)
		var gs: GameScreen = main_scene.current
		check((gs.game.initial_seed == 4242) == has_seed, "server seed used: %s" % has_seed)
		if has_seed:
			var m: Vector2i = gs.game.valid_pulses()[0]
			gs._on_tap(m.x, m.y)
			await _settle(gs)
			check(
				int(Save.data["resume"]["opts"].get("ranked_seed", -1)) == 4242,
				"a resumed round keeps its ranked seed"
			)
		gs.game.game_over = true
		gs._finish("GAME OVER")
		await main_scene.get_tree().create_timer(0.8).timeout
		await frames(3)
		var submit := _find_button(gs, "SUBMIT SCORE")
		check((submit != null) == has_seed, "submit button offered: %s" % has_seed)
		if has_seed:
			check(int(svc.seeds["classic"]["seed"]) != 4242, "the next seed is fetched")
	var rows := VBoxContainer.new()
	main_scene.add_child(rows)
	(svc.transport as SuiteOnline.MockTransport).reachable = true
	var board := {
		"ok": true,
		"rows":
		[{"display_name": "A", "score": 1, "player": "123e4567-e89b-42d3-a456-426614174000"}]
	}
	OnlineScreen.show_rows(rows, board, svc)
	var report := _find_button(rows, "REPORT")
	check(report != null, "another player's name can be reported")
	if report != null:
		report.pressed.emit()
		await frames(3)
		check(report.disabled and report.text == "REPORTED", "report is confirmed")
	rows.queue_free()
	OnlineService._shared = real
	svc.clear_session()
	main_scene.show_menu()
	await frames(3)


func _regression_checks(main_scene: Control) -> void:
	# a round is stored after every pulse, so a killed app loses nothing
	Save.data["resume"] = {}
	main_scene.start_game("classic")
	await frames(3)
	var gs: GameScreen = main_scene.current
	var m: Vector2i = gs.game.valid_pulses()[0]
	gs._on_tap(m.x, m.y)
	check(Save.has_resume(), "round is stored right after a pulse")
	await _settle(gs)
	# restarting a resumed round starts a new one instead of reloading the snapshot
	Screens._resume_round(main_scene)
	await frames(3)
	gs = main_scene.current
	check(gs.game.pulses_used == 1, "resumed round continues")
	gs._pause()
	_find_button(gs, "RESTART").pressed.emit()
	await frames(3)
	gs = main_scene.current
	check(gs.game.pulses_used == 0, "restart after resume starts a fresh round")
	check(not Save.has_resume(), "restart drops the stored round")
	# Android back: handled by the game, it must not quit the app
	check(not get_tree().quit_on_go_back, "back key does not quit the app")
	gs.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	check(gs.paused, "back pauses a round")
	gs.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not gs.paused, "back again resumes")
	main_scene.show_screen("settings")
	await frames(3)
	var settings_screen: Control = main_scene.current
	main_scene.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(3)
	check(main_scene.current != settings_screen, "back leaves a sub screen")
	# Time Attack: undo takes back the seconds the pulse earned, and the clock stays capped
	main_scene.start_game("time_attack")
	await frames(3)
	gs = main_scene.current
	_time_stone_board(gs)
	gs.time_left = 30.0
	gs._on_tap(3, 2)
	await _settle(gs)
	check(gs.time_left > 31.0, "time stone adds seconds")
	gs._undo()
	check(gs.time_left <= 30.0, "undo takes the earned seconds back")
	_time_stone_board(gs)
	gs.time_left = TimeBonus.MAX_CLOCK - 0.5
	gs._on_tap(3, 2)
	await _settle(gs)
	check(gs.time_left <= TimeBonus.MAX_CLOCK, "time stones respect the clock cap")
	# press and hold shows where stones go, a dead tap marks the cell
	Save.data["resume"] = {}
	main_scene.start_game("classic")
	await frames(3)
	gs = main_scene.current
	_time_stone_board(gs)
	gs.board.preview = Vector2i(3, 2)
	gs.board.queue_redraw()
	await frames(3)
	check(
		gs.board._preview_move_list.size() == 3 and gs.board._preview_pop_list.size() == 3,
		"preview shows the three moving and popping stones"
	)
	gs.board.preview = Vector2i(-1, -1)
	gs._on_tap(0, 0)
	check(gs.board.rejected == Vector2i(0, 0) and gs.game.pulses_used == 0, "dead tap is marked and free")
	# the ranked daily try cannot be reset by playing something else in between
	Save.data["resume"] = {}
	Save.data["daily_run"] = {}
	Save.data["daily_scores"] = {}
	Screens._play_daily(main_scene)
	await frames(3)
	gs = main_scene.current
	var dm: Vector2i = gs.game.valid_pulses()[0]
	gs._on_tap(dm.x, dm.y)
	await _settle(gs)
	gs._save_and_leave()
	main_scene.start_game("classic")
	await frames(3)
	gs = main_scene.current
	dm = gs.game.valid_pulses()[0]
	gs._on_tap(dm.x, dm.y)
	await _settle(gs)
	gs._save_and_leave()
	Screens._play_daily(main_scene)
	await frames(3)
	gs = main_scene.current
	check(gs.mode == "daily" and gs.game.pulses_used == 1, "daily continues after other rounds")
	# the last pulse counts even if the player leaves during its animation
	Save.data["resume"] = {}
	main_scene.start_game("classic")
	await frames(3)
	gs = main_scene.current
	_time_stone_board(gs)
	gs.game.set_cell(3, 4, 0)
	gs.game.pulses_left = 1
	var played := int(Save.data["stats"]["rounds"])
	gs._on_tap(3, 2)
	check(
		gs.game.game_over or gs.game.pulses_left > 0, "setup: the pulse decides the round at once"
	)
	if gs.game.game_over:
		check(int(Save.data["stats"]["rounds"]) == played + 1, "last pulse is recorded at once")
		gs._pause()
		check(not gs.paused, "a decided round cannot be paused or left")
	await frames(90)
	# Android back during the first tutorial does not bring it back on every start
	Save.set_setting("tutorial_done", false)
	main_scene.start_tutorial()
	await frames(3)
	main_scene.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(3)
	check(bool(Save.setting("tutorial_done")), "back leaves the tutorial for good")
	# both events start, show their progress and keep their period when restarted
	for kind in Events.KINDS.size():
		Save.data["resume"] = {}
		var number := Events.period(Events.KINDS[kind], SaveStore.day_number())
		main_scene.start_game("event", {"level": kind + 1, "day": number})
		await frames(3)
		gs = main_scene.current
		check(gs.goal_label.text.contains("/"), "event %d shows its progress" % kind)
		var board_before := gs.game.grid.duplicate()
		var em: Vector2i = gs.game.valid_pulses()[0]
		gs._on_tap(em.x, em.y)
		await _settle(gs)
		gs._save_and_leave()
		await frames(3)
		Screens._resume_round(main_scene)
		await frames(3)
		gs = main_scene.current
		check(gs.mode == "event" and gs.game.pulses_used == 1, "event %d resumes" % kind)
		gs._pause()
		_find_button(gs, "RESTART").pressed.emit()
		await frames(3)
		gs = main_scene.current
		check(gs.game.grid == board_before, "event %d restarts on the same board" % kind)
	# Zen never runs out of pulses, so the player must be able to end a round and keep the score
	Save.data["resume"] = {}
	Save.data["highscores"]["zen"] = 0
	main_scene.start_game("zen")
	await frames(3)
	gs = main_scene.current
	_time_stone_board(gs)
	gs._on_tap(3, 2)
	await _settle(gs)
	gs._pause()
	var finish := _find_button(gs, "FINISH ROUND")
	check(finish != null, "zen offers to finish the round")
	if finish != null:
		finish.pressed.emit()
		await frames(3)
		check(int(Save.data["highscores"]["zen"]) > 0, "zen score is recorded")
	Save.data["resume"] = {}
	main_scene.show_menu()
	await frames(3)


## Three stones that slide together and pop, one of them a time stone.
func _time_stone_board(gs: GameScreen) -> void:
	for r in PulseGame.SIZE:
		for c in PulseGame.SIZE:
			gs.game.set_cell(r, c, PulseGame.EMPTY)
	gs.game.set_cell(3, 4, 0, PulseGame.TIME)
	gs.game.set_cell(3, 5, 0)
	gs.game.set_cell(3, 6, 0)
	gs.board.sync_all()


## Text must be readable: no button narrower than its text, no label squeezed to a letter per line.
func _layout_problems(node: Node, out: Array) -> void:
	if node is Button and node.is_visible_in_tree() and node.text != "":
		var font: Font = node.get_theme_font("font")
		var size_px: int = node.get_theme_font_size("font_size")
		var shown: String = node.tr(node.text)
		# a wrapping button only needs room for its longest word
		var need := 0.0
		var parts: PackedStringArray = (
			[shown] if node.autowrap_mode == TextServer.AUTOWRAP_OFF else shown.split(" ")
		)
		for part in parts:
			need = maxf(need, font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x)
		if need > node.size.x:
			out.append("button '%s' %d > %d" % [node.tr(node.text), need, node.size.x])
	if node is Label and node.is_visible_in_tree() and node.text.length() > 1:
		# a single word that needs more than one line is being broken letter by letter
		if not node.text.contains(" ") and not node.text.contains("\n") and node.get_line_count() > 1:
			out.append("label '%s' broken into %d lines" % [node.text, node.get_line_count()])
	for c in node.get_children():
		_layout_problems(c, out)


func _layout_checks(main_scene: Control) -> void:
	for lang in ["en", "de", "es", "fr"]:
		Loc.apply(lang)
		for scale in [1.0, 1.5]:
			CosmeticFx.text_scale = scale
			for screen_name in [
				"menu", "settings", "help", "profile", "achievements", "cosmetics", "rewards",
				"challenges", "bosses", "events", "leaderboards", "shop", "about", "privacy", "support",
				"duel", "consent", "tutorial", "classic", "zen"
			]:
				match screen_name:
					"menu":
						main_scene.show_menu()
					"tutorial":
						main_scene.start_tutorial()
					"classic", "zen":
						main_scene.start_game(screen_name)
					_:
						main_scene.show_screen(screen_name)
				await frames(4)
				var problems: Array = []
				_layout_problems(main_scene.current, problems)
				check(
					problems.is_empty(),
					"%s %s x%.1f: %s" % [lang, screen_name, scale, str(problems.slice(0, 4))]
				)
	CosmeticFx.text_scale = 1.0
	Loc.apply("de")


## Duel, sharing, reminder, crash consent and statistics, driven through the real screens.
func _paket5_checks(main_scene: Control) -> void:
	Loc.apply("en")
	Save.reset_all()
	Save.set_setting("tutorial_done", true)
	Save.set_setting("language", "en")
	var native := NativeBridge.Test.new()
	var real: NativeBridge.Provider = Services.native.provider

	main_scene.show_screen("settings")
	await frames(3)
	check(_find_button(main_scene.current, "Daily reminder:  OFF") == null, "no reminder without a plugin")
	Services.native.provider = native
	main_scene.show_screen("settings")
	await frames(3)
	var reminder := _find_button(main_scene.current, "Daily reminder:  OFF")
	check(reminder != null, "the reminder is offered, switched off")
	if reminder != null:
		reminder.pressed.emit()
		await frames(2)
		check(bool(Save.setting("reminder")), "it can be switched on")
		check(native.asked == 1 and native.scheduled.size() == 1, "permission is asked and the reminder planned")
		reminder.pressed.emit()
		await frames(2)
		check(native.cancelled == 1, "switching off cancels it")

	main_scene.show_menu()
	await frames(3)
	check(_find_button(main_scene.current, "DUEL") != null, "the menu leads to the duel")
	main_scene.show_screen("duel")
	await frames(3)
	var field: Array = main_scene.current.find_children("*", "LineEdit", true, false)
	var play := _find_button(main_scene.current, "PLAY DUEL")
	check(field.size() == 1 and play != null, "duel page has a code field")
	if field.size() != 1 or play == null:
		Services.native.provider = real
		return
	(field[0] as LineEdit).text = "nonsense"
	play.pressed.emit()
	await frames(2)
	check(
		_texts(main_scene.current, []).has("That is not a valid duel code."), "a wrong code is explained"
	)
	(field[0] as LineEdit).text = DuelCode.encode("survival", 4711, 1)
	play.pressed.emit()
	await frames(4)
	var gs: GameScreen = main_scene.current as GameScreen
	check(gs != null and gs.mode == "survival" and gs.game.initial_seed == 4711, "the code sets the board")
	if gs == null:
		Services.native.provider = real
		return
	Services.analytics.set_consent(true)
	var guard := 0
	while not gs.finished and guard < 80:
		var moves := gs.game.valid_pulses()
		if moves.is_empty():
			break
		gs._on_tap(moves[0].x, moves[0].y)
		await _settle(gs)
		guard += 1
	# the result appears half a second after the last pulse
	await main_scene.get_tree().create_timer(0.8).timeout
	check(gs.finished and gs.overlay != null, "the duel round ends")
	if gs.overlay == null:
		Services.native.provider = real
		return
	check(int(Save.data["highscores"]["survival"]) == 0, "without setting a record")
	var won: bool = gs.game.score > 1
	check(
		_texts(gs.overlay, []).has("DUEL WON" if won else "Target not reached"), "the result names the outcome"
	)
	var events: Array = Services.analytics.buffer.map(func(e: Dictionary) -> String: return e["e"])
	check(events.has("round_end"), "the round is counted in the statistics")
	Services.analytics.set_consent(false)

	var share := _find_button(gs.overlay, "SHARE RESULT")
	check(share != null, "every result can be shared")
	if share != null:
		share.pressed.emit()
		await frames(5)
		check(native.shared.size() == 1, "the share sheet gets it")
		if native.shared.size() == 1:
			var code := DuelCode.decode(native.shared[0][0])
			check(
				code.get("seed") == 4711 and code.get("target") == gs.game.score,
				"with a code for the same board and score"
			)
	var again := _find_button(gs.overlay, "PLAY AGAIN")
	if again != null:
		again.pressed.emit()
		await frames(4)
		var second: GameScreen = main_scene.current as GameScreen
		check(second != null and second.game.initial_seed == 4711, "playing again repeats the duel")

	main_scene.show_screen("consent")
	await frames(3)
	check(_find_button(main_scene.current, "Crash reports:  OFF") != null, "crash reports need their own yes")
	Services.native.provider = real
	Loc.apply("de")
