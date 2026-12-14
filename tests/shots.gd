extends Node
## Renders key screens to PNG (needs a display, e.g. xvfb-run). Usage: godot --path . -s tests/shots.gd -- <outdir>

var out := "/tmp/shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var main_scene: Control = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main_scene)
	await _frames(120)
	_shot("01_menu")
	main_scene.start_game("classic")
	await _frames(30)
	var gs: GameScreen = main_scene.current
	_shot("02_game_start")
	for m in gs.game.valid_pulses():
		if not PulsePreview.pops(gs.game, m.x, m.y).is_empty():
			gs.board.preview = m
			gs.board.queue_redraw()
			await _frames(5)
			_shot("02b_preview")
			gs.board.preview = Vector2i(-1, -1)
			break
	Save.set_setting("chain_preview", true)
	gs.board.show_chain = true
	var best := Vector2i(-1, -1)
	var depth := 0
	for m in gs.game.valid_pulses():
		var d := int(PulsePreview.chain(gs.game, m.x, m.y)["chain"])
		if d > depth:
			depth = d
			best = m
	gs.board._preview_key = Vector2i(-1, -1)
	gs.board.preview = best
	gs.board.queue_redraw()
	await _frames(8)
	print("chain depth ", depth)
	_shot("02c_chain_preview")
	gs.board.preview = Vector2i(-1, -1)
	Save.set_setting("chain_preview", false)
	gs.board.show_chain = false
	for kind in Sfx.SPECIAL_SOUNDS:
		var at := Vector2(130.0 + 260.0 * ((kind - 1) % 4), 200.0 + 260.0 * ((kind - 1) / 4))
		gs.board._special_effect(kind, at)
	await _frames(8)
	_shot("02d_special_effects")
	await _frames(40)
	# play a few pulses via the same path as a tap
	var tapped := 0
	for i in 6:
		var moves := gs.game.valid_pulses()
		if moves.is_empty():
			break
		var m: Vector2i = moves[i % moves.size()]
		gs.board.cell_tapped.emit(m.x, m.y)
		await _frames(10)
		if i == 1:
			_shot("03_game_mid_animation")
		await _frames(60)
		tapped += 1
	_shot("04_game_after_pulses")
	CosmeticFx.text_scale = 1.25
	Loc.apply("de")
	main_scene.show_menu()
	await _frames(30)
	_shot("04c_menu_large_de")
	gs = null
	main_scene.start_game("classic")
	await _frames(30)
	gs = main_scene.current
	gs._pause()
	await _frames(20)
	_shot("04d_pause_large_de")
	gs._resume()
	gs.board._burst(gs.board.size / 2.0, Color.WHITE, 14)
	await _frames(6)
	_shot("04e_burst")
	CosmeticFx.text_scale = 1.0
	Loc.apply("en")
	print("tapped %d pulses, score %d" % [tapped, gs.game.score])
	# board with one of every special stone
	gs.game.set_cell(0, 0, 0, PulseGame.BOMB)
	gs.game.set_cell(0, 2, 1, PulseGame.BOLT_H)
	gs.game.set_cell(0, 4, 2, PulseGame.BOLT_V)
	gs.game.set_cell(0, 6, 3, PulseGame.MULT)
	gs.game.set_cell(2, 0, 4, PulseGame.CHAMELEON)
	gs.game.set_cell(2, 2, 0, PulseGame.MAGNET)
	gs.game.set_cell(2, 4, 1, PulseGame.PRISM)
	gs.game.set_cell(2, 6, 2, PulseGame.NOVA)
	gs.game.set_cell(4, 0, 3, PulseGame.TIME)
	gs.game.set_cell(4, 2, 4, PulseGame.FREEZE)
	gs.game.set_cell(4, 4, 0, PulseGame.GRAVITY)
	gs.board.sync_all()
	await _frames(30)
	_shot("04b_specials")
	main_scene.show_screen("challenges")
	await _frames(30)
	_shot("05_challenges")
	main_scene.show_screen("events")
	await _frames(30)
	_shot("05a_events")
	main_scene.start_game("event", {"level": 2, "day": Events.period("monthly", SaveStore.day_number())})
	await _frames(20)
	_shot("05aa_event_game")
	main_scene.show_screen("rewards")
	await _frames(30)
	_shot("05b_rewards")
	main_scene.show_screen("help")
	await _frames(30)
	_shot("05c_help")
	main_scene.start_tutorial()
	await _frames(30)
	_shot("05d_tutorial")
	main_scene.show_menu()
	await _frames(30)
	_shot("05e_menu_final")
	main_scene.show_screen("settings")
	await _frames(30)
	_shot("06_settings")
	main_scene.show_screen("cosmetics")
	await _frames(40)
	_shot("06b_looks")
	main_scene.show_screen("bosses")
	await _frames(30)
	_shot("06c_bosses")
	Save.set_setting("language", "de")
	Loc.apply("de")
	main_scene.show_menu()
	await _frames(30)
	_shot("06d_menu_de")
	main_scene.show_screen("help")
	await _frames(30)
	_shot("06e_help_de")
	Save.set_setting("language", "auto")
	Loc.apply("en")
	main_scene.show_screen("profile")
	await _frames(30)
	_shot("07_profile")
	var svc := OnlineService.new()
	svc.base_url = "https://example.invalid"
	svc.anon_key = "anon-test-value"
	svc.access_token = "shot"
	Loc.apply("de")
	var page := OnlineScreen.build(main_scene, svc)
	for child in main_scene.get_children():
		if child is Control and child == main_scene.current:
			child.visible = false
	main_scene.add_child(page)
	await _frames(20)
	_shot("08_online_de")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	var img := get_tree().root.get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	print("saved ", name, " ", img.get_size())
