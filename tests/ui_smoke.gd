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
	for screen_name in ["challenges", "profile", "achievements", "cosmetics", "settings", "leaderboards", "shop", "about", "privacy", "support"]:
		main_scene.show_screen(screen_name)
		await frames(3)
		check(main_scene.current != null and main_scene.current.is_inside_tree(), "screen '%s' builds" % screen_name)
	main_scene.show_menu()
	await frames(3)
	check(main_scene.current != null, "menu builds")
	var rounds_before := int(Save.data["stats"]["rounds"])
	for mode in ["classic", "daily", "endless", "time_attack", "challenge"]:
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
		check(gs.finished or mode == "challenge", "%s finishes (finished=%s)" % [mode, gs.finished])
		await frames(40)
	check(int(Save.data["stats"]["rounds"]) > rounds_before, "finished rounds are recorded in stats")
	check(int(Save.data["stats"]["pulses"]) > 0, "pulses are counted")
	var saved_xp := int(Save.data["xp"])
	var again := SaveStore.new()
	again.path = Save.path
	again.load_data()
	check(int(again.data["xp"]) == saved_xp, "progress persists to disk")
	again.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ui_smoke_save.json"))
	print("UI smoke: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
