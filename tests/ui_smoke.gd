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
	for suffix in ["", ".bak", ".tmp", ".corrupt"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path + suffix))
	print("UI smoke: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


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
	gs._on_tap(m.x, m.y)
	check(gs.game.pulses_used == used_before + 1, "second tap during animation is ignored")
	while gs.processing or gs.board.busy:
		await frames(1)
	check(gs.game.can_undo(), "undo available after a pulse")
	gs._undo()
	check(
		gs.game.pulses_used == used_before and gs.game.score == score_before,
		"undo restores the previous state"
	)
	gs._hint()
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
	check(not Save.has_resume(), "resume is consumed")
	main_scene.show_menu()
	await frames(3)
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
