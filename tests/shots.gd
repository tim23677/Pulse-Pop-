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
	print("tapped %d pulses, score %d" % [tapped, gs.game.score])
	main_scene.show_screen("challenges")
	await _frames(30)
	_shot("05_challenges")
	main_scene.show_screen("settings")
	await _frames(30)
	_shot("06_settings")
	main_scene.show_screen("profile")
	await _frames(30)
	_shot("07_profile")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	var img := get_tree().root.get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	print("saved ", name, " ", img.get_size())
