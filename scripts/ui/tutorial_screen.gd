class_name TutorialScreen
extends Control
## Interactive, skippable tutorial. Replayable from the menu. Marks itself done on finish or skip.

var main: Control
var steps: Array = []
var index := 0
var game: PulseGame
var board: BoardView
var title_label: Label
var text_label: Label
var next_btn: Button
var step_done := false
var busy := false


func setup(m: Control) -> void:
	main = m


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	steps = Tutorial.steps()
	var accent := UIKit.accent()
	var root := UIKit.vbox(20)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var top := UIKit.hbox(16)
	title_label = UIKit.lbl("", 56, accent)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_label)
	var skip := UIKit.btn("SKIP", Color(1, 1, 1, 0.7), 80, 30, _finish)
	skip.custom_minimum_size = Vector2(220, 80)
	# one word: never wrap, grow to the text instead
	skip.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(skip)
	root.add_child(top)
	text_label = UIKit.lbl("", 34, Color(1, 1, 1, 0.85))
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size = Vector2(0, 230)
	root.add_child(text_label)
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
	board.cell_tapped.connect(_on_tap)
	next_btn = UIKit.btn("", accent, 120, 44, _next)
	root.add_child(next_btn)
	_show_step()


func _show_step() -> void:
	var st: Dictionary = steps[index]
	title_label.text = (
		"%d/%d  %s" % [index + 1, steps.size(), Loc.t(String(st["title"])).to_upper()]
	)
	text_label.text = Loc.t(String(st["text"]))
	step_done = false
	if st.has("grid"):
		game = Tutorial.make_game(st)
		board.bind(game)
		board.visible = true
		board.hint_cell = st["tap"]
		board.queue_redraw()
		next_btn.disabled = true
		next_btn.text = "TAP THE GLOWING CELL"
	else:
		board.visible = false
		next_btn.disabled = false
		step_done = true
		next_btn.text = "START PLAYING" if index == steps.size() - 1 else "NEXT"


func _on_tap(row: int, col: int) -> void:
	var st: Dictionary = steps[index]
	if busy or step_done or not st.has("grid"):
		return
	var want: Vector2i = st["tap"]
	if Vector2i(row, col) != want:
		Sfx.play("tap", 0.8)
		text_label.text = "Tap the glowing cell."
		board.hint_cell = want
		board.queue_redraw()
		return
	busy = true
	board.hint_cell = Vector2i(-1, -1)
	var res := game.apply_pulse(row, col)
	await board.play(res["events"])
	if not is_inside_tree():
		return
	busy = false
	if Tutorial.satisfied(st, res["events"]):
		step_done = true
		next_btn.disabled = false
		next_btn.text = "NEXT"
		text_label.text = "Well done."
		Sfx.play("unlock")


func _next() -> void:
	if not step_done:
		return
	if index >= steps.size() - 1:
		_finish()
		return
	index += 1
	_show_step()


func _finish() -> void:
	Services.analytics.track("tutorial_done", {"skipped": index < steps.size() - 1 or not step_done})
	Save.set_setting("tutorial_done", true)
	main.show_menu()
