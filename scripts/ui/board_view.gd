class_name BoardView
extends Control
## Draws the board and plays back the events produced by PulseGame. Contains no rules.

signal cell_tapped(row: int, col: int)

const STEP := 0.16

var game: PulseGame
var theme_id := "neon"
var pulse_fx := "classic_fx"
var skin_id := "classic"
var particle_id := "round"
var combo_id := "classic_combo"
var low_fx := false
var busy := false
var stones: Dictionary = {}
var layer: Node2D
var cs := 100.0
var origin := Vector2.ZERO
var preview := Vector2i(-1, -1)
const Gesture := preload("res://scripts/ui/board_gesture.gd")
var _gesture := Gesture.new()
var hint_cell := Vector2i(-1, -1)
var show_moves := true
## Also outline the later chain steps and name the points (setting, off by default).
var show_chain := false
var _preview_chain: Dictionary = {}
var overlay_layer: Control
var rejected := Vector2i(-1, -1)
var reject_t := 0.0
var _preview_key := Vector2i(-1, -1)
var _preview_move_list: Array[Dictionary] = []
var _preview_pop_list := PackedInt32Array()


func _ready() -> void:
	clip_contents = false
	layer = Node2D.new()
	add_child(layer)
	# drawn above the stones: arrows and markers
	overlay_layer = Control.new()
	overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_layer.z_index = 5
	add_child(overlay_layer)
	overlay_layer.draw.connect(_draw_overlay)
	set_process(false)
	resized.connect(_relayout)
	_relayout()


func bind(g: PulseGame) -> void:
	cancel_input()
	game = g
	sync_all()


func _relayout() -> void:
	cancel_input()
	cs = minf(size.x, size.y) / PulseGame.SIZE
	origin = (size - Vector2(cs, cs) * PulseGame.SIZE) / 2.0
	if layer != null:
		layer.position = origin
		for cell in stones:
			stones[cell].position = _center(cell / PulseGame.SIZE, cell % PulseGame.SIZE)
			stones[cell].scale = Vector2.ONE
			stones[cell].setup(
				stones[cell].color_index, stones[cell].color, cs * 0.34, low_fx, stones[cell].kind
			)
	queue_redraw()


func _center(row: int, col: int) -> Vector2:
	return Vector2((col + 0.5) * cs, (row + 0.5) * cs)


func _tint(color_index: int) -> Color:
	return CosmeticFx.stone_tint(theme_id, color_index)


func _make_stone(row: int, col: int, color_index: int, kind: int = 0) -> StoneNode:
	var s := StoneNode.new()
	s.skin = skin_id
	s.setup(color_index, _tint(color_index), cs * 0.34, low_fx, kind)
	s.position = _center(row, col)
	layer.add_child(s)
	stones[PulseGame.cell_index(row, col)] = s
	return s


## Rebuilds all stones from the model. `animated` lets them grow in, used after undo.
func sync_all(animated: bool = false) -> void:
	hint_cell = Vector2i(-1, -1)
	_preview_key = Vector2i(-1, -1)
	for cell in stones:
		stones[cell].queue_free()
	stones.clear()
	if game == null:
		return
	for i in PulseGame.CELLS:
		if game.grid[i] != PulseGame.EMPTY:
			var node := _make_stone(
				i / PulseGame.SIZE, i % PulseGame.SIZE, game.grid[i], game.special[i]
			)
			if animated and not low_fx:
				node.scale = Vector2(0.55, 0.55)
				var tw := create_tween()
				tw.tween_property(node, "scale", Vector2.ONE, STEP * 1.4).set_trans(Tween.TRANS_BACK)
	queue_redraw()


func _draw() -> void:
	var accent: Color = Cosmetics.theme(theme_id)["accent"]
	var board_rect := Rect2(
		origin - Vector2(cs, cs) * 0.12, Vector2(cs, cs) * PulseGame.SIZE + Vector2(cs, cs) * 0.24
	)
	draw_style_box(UIKit.style(Color(0, 0, 0, 0.35), Color(accent, 0.35), 36, 3), board_rect)
	for r in PulseGame.SIZE:
		for c in PulseGame.SIZE:
			draw_circle(origin + _center(r, c), cs * 0.40, Color(1, 1, 1, 0.045))
	if hint_cell.x >= 0:
		draw_arc(
			origin + _center(hint_cell.x, hint_cell.y),
			cs * 0.46,
			0.0,
			TAU,
			40,
			Color(1, 0.9, 0.3, 0.9),
			6.0,
			true
		)
	if preview.x >= 0 and game != null and game.would_move(preview.x, preview.y):
		var rng: int = game.cfg["range"]
		for d in PulseGame.DIRS:
			for k in range(1, rng + 1):
				var r := preview.x + d.x * k
				var c := preview.y + d.y * k
				if not PulseGame.in_bounds(r, c):
					break
				draw_circle(origin + _center(r, c), cs * 0.40, Color(accent, 0.13))
		draw_arc(origin + _center(preview.x, preview.y), cs * 0.44, 0.0, TAU, 40, accent, 5.0, true)
	elif preview.x >= 0:
		draw_arc(
			origin + _center(preview.x, preview.y),
			cs * 0.44,
			0.0,
			TAU,
			40,
			Color(1, 1, 1, 0.25),
			3.0,
			true
		)
	if overlay_layer != null:
		overlay_layer.queue_redraw()


## Direction arrows and the stones that would pop for the cell under the finger, and the mark of a rejected tap.
func _draw_overlay() -> void:
	if rejected.x >= 0:
		var c := origin + _center(rejected.x, rejected.y)
		var wobble := 0.0 if low_fx else sin(reject_t * 60.0) * cs * 0.06 * reject_t
		var col := Color(1, 0.35, 0.4, clampf(reject_t * 2.5, 0.0, 1.0))
		var half := cs * 0.2
		c.x += wobble
		overlay_layer.draw_arc(c, cs * 0.42, 0.0, TAU, 40, col, 6.0, true)
		overlay_layer.draw_line(c - Vector2(half, half), c + Vector2(half, half), col, 6.0, true)
		overlay_layer.draw_line(c - Vector2(half, -half), c + Vector2(half, -half), col, 6.0, true)
	if not (show_moves or show_chain) or game == null or preview.x < 0 or busy:
		return
	if preview != _preview_key:
		_preview_key = preview
		_preview_move_list = []
		if game.would_move(preview.x, preview.y):
			_preview_move_list = game.preview_moves(preview.x, preview.y)
		_preview_pop_list = PulsePreview.pops(game, preview.x, preview.y)
		_preview_chain = PulsePreview.chain(game, preview.x, preview.y) if show_chain else {}
	if show_chain:
		_draw_chain_preview()
	if not show_moves:
		return
	for mv in _preview_move_list:
		var a := origin + _center(mv["from"].x, mv["from"].y)
		var b := origin + _center(mv["to"].x, mv["to"].y)
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		var tip := b - dir * cs * 0.05
		overlay_layer.draw_line(a, tip, Color(1, 1, 1, 0.8), 5.0, true)
		overlay_layer.draw_colored_polygon(
			PackedVector2Array(
				[tip + dir * cs * 0.12, tip - dir * cs * 0.1 + side * cs * 0.11, tip - dir * cs * 0.1 - side * cs * 0.11]
			),
			Color(1, 1, 1, 0.9)
		)
	for cell in _preview_pop_list:
		overlay_layer.draw_arc(
			origin + _center(cell / PulseGame.SIZE, cell % PulseGame.SIZE),
			cs * 0.40,
			0.0,
			TAU,
			32,
			Color(1, 0.9, 0.35, 0.95),
			5.0,
			true
		)


## Later chain steps as numbered orange rings, and the expected chain and points above the board.
func _draw_chain_preview() -> void:
	var steps: Array = _preview_chain.get("steps", [])
	var font := ThemeDB.fallback_font
	var fs := int(cs * 0.3)
	# with the move preview off nothing else marks the first step
	for level in range(1 if show_moves else 0, steps.size()):
		for cell in steps[level]:
			var c := origin + _center(cell / PulseGame.SIZE, cell % PulseGame.SIZE)
			overlay_layer.draw_arc(c, cs * 0.33, 0.0, TAU, 32, Color(1, 0.55, 0.2, 0.95), 4.0, true)
			overlay_layer.draw_string(
				font, c + Vector2(-fs * 0.3, fs * 0.35), str(level + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs
			)
	if int(_preview_chain.get("chain", 0)) > 0:
		var text := Loc.t("CHAIN x%d") % int(_preview_chain["chain"]) + "  +%d" % int(_preview_chain["points"])
		var at := Vector2(0, origin.y - cs * 0.2)
		overlay_layer.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 8, Color.BLACK)
		overlay_layer.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color(1, 0.9, 0.4))


## A tap that moves nothing: short red mark on that cell.
func reject(cell: Vector2i) -> void:
	rejected = cell
	reject_t = 0.45
	set_process(true)


func _process(delta: float) -> void:
	reject_t -= delta
	if reject_t <= 0.0:
		rejected = Vector2i(-1, -1)
		set_process(false)
	overlay_layer.queue_redraw()


func show_hint(cell: Vector2i) -> void:
	hint_cell = cell
	queue_redraw()
	await get_tree().create_timer(2.2).timeout
	if hint_cell == cell:
		hint_cell = Vector2i(-1, -1)
		queue_redraw()


func float_note(text: String, tint: Color) -> void:
	_float_text(text, Vector2(size.x / 2.0, cs * 0.3), tint, 1.0)


func cancel_input() -> void:
	_gesture.cancel()
	preview = Gesture.NONE
	_preview_key = Gesture.NONE
	queue_redraw()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_EXIT_TREE]:
		cancel_input()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		cancel_input()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var cell := Gesture.cell_at(event.position, origin, cs)
		var tapped := _gesture.button(event, cell)
		if _gesture.active:
			hint_cell = Gesture.NONE
			preview = cell if not busy else Gesture.NONE
			queue_redraw()
		else:
			cancel_input()
			# The screen owns the single buffered tap during playback.
			if tapped != Gesture.NONE:
				cell_tapped.emit(tapped.x, tapped.y)
	elif event is InputEventMouseMotion and _gesture.active and not busy:
		var cell := Gesture.cell_at(event.position, origin, cs)
		if cell != preview:
			preview = cell
			queue_redraw()


# ---- playback --------------------------------------------------------------------------


func play(events: Array) -> void:
	busy = true
	var i := 0
	while i < events.size():
		if not is_inside_tree():
			return
		var type: String = events[i]["type"]
		var j := i
		while j < events.size() and events[j]["type"] == type:
			j += 1
		var run := events.slice(i, j)
		i = j
		match type:
			"wave":
				_wave(run[0])
				await get_tree().create_timer(STEP * 1.3).timeout
			"move":
				await _moves(run)
			"clear":
				await _clears(run)
			"spawn":
				await _spawns(run)
			"blast":
				await _blasts(run)
			"recolor":
				_recolors(run)
			"bonus":
				_float_text(Loc.t("+%d PULSE") % run[0]["pulses"], size / 2.0, Color.WHITE, 1.0)
			"time":
				_float_text(Loc.t("TIME STONE"), size / 2.0, Color(0.5, 1, 0.8), 1.1)
			"freeze":
				_float_text(Loc.t("FREEZE"), size / 2.0, Color(0.6, 0.9, 1), 1.1)
			"perfect":
				_float_text(
					Loc.t("PERFECT CLEAR!"), size / 2.0 - Vector2(0, cs), Color(1, 0.9, 0.3), 1.4
				)
				_shake(14.0)
				Sfx.play("highscore")
	busy = false
	queue_redraw()


func _wave(ev: Dictionary) -> void:
	var cell: Vector2i = ev["cell"]
	var accent: Color = Cosmetics.theme(theme_id)["accent"]
	var fx: Dictionary = Cosmetics.PULSE_FX.get(pulse_fx, Cosmetics.PULSE_FX["classic_fx"])
	var center := origin + _center(cell.x, cell.y)
	for n in int(fx["rings"]):
		var ring := RingFx.new()
		ring.position = center
		ring.color = accent.lerp(Color.WHITE, 0.4 * n)
		ring.width = 6.0
		ring.sparks = bool(fx["sparks"]) and not low_fx
		add_child(ring)
		var reach := cs * (int(ev["range"]) + 0.6) * (1.0 - 0.18 * n)
		var tw := create_tween().set_parallel(true)
		(
			tw
			. tween_property(ring, "radius", reach, STEP * 2.2)
			. set_trans(Tween.TRANS_QUAD)
			. set_ease(Tween.EASE_OUT)
			. set_delay(0.05 * n)
		)
		tw.tween_property(ring, "modulate:a", 0.0, STEP * 2.2).set_delay(0.05 * n)
		tw.chain().tween_callback(ring.queue_free)
	Sfx.play("pulse")


func _moves(run: Array) -> void:
	var batch: Dictionary = {}
	var any := false
	for ev in run:
		var from: Vector2i = ev["from"]
		var to: Vector2i = ev["to"]
		var fi := PulseGame.cell_index(from.x, from.y)
		var ti := PulseGame.cell_index(to.x, to.y)
		var node: StoneNode = stones.get(fi)
		if node == null:
			continue
		if batch.has(node):
			await get_tree().create_timer(STEP).timeout
			batch.clear()
		stones.erase(fi)
		stones[ti] = node
		batch[node] = true
		any = true
		var tw := create_tween()
		(
			tw
			. tween_property(node, "position", _center(to.x, to.y), STEP)
			. set_trans(Tween.TRANS_CUBIC)
			. set_ease(Tween.EASE_OUT)
		)
	if any:
		var pulled := false
		for ev in run:
			pulled = pulled or ev.has("magnet")
			if ev.has("magnet") and not low_fx:
				_special_effect(PulseGame.MAGNET, origin + _center(ev["magnet"].x, ev["magnet"].y))
		Sfx.play("magnet" if pulled else "move", 1.0, 0.7)
		await get_tree().create_timer(STEP).timeout


func _clears(run: Array) -> void:
	var biggest := 0
	var chain := 1
	var pitch := 1.0
	for ev in run:
		var cells: Array = ev["cells"]
		chain = int(ev["chain"])
		biggest = maxi(biggest, cells.size())
		var tint := _tint(int(ev["color"]))
		var sum := Vector2.ZERO
		for cell in cells:
			var ci := PulseGame.cell_index(cell.x, cell.y)
			sum += _center(cell.x, cell.y)
			var node: StoneNode = stones.get(ci)
			if node != null:
				stones.erase(ci)
				var tw := create_tween().set_parallel(true)
				(
					tw
					. tween_property(node, "scale", Vector2(1.5, 1.5), STEP * 1.2)
					. set_trans(Tween.TRANS_BACK)
					. set_ease(Tween.EASE_OUT)
				)
				tw.tween_property(node, "modulate:a", 0.0, STEP * 1.2)
				tw.chain().tween_callback(node.queue_free)
			if not low_fx:
				_burst(origin + _center(cell.x, cell.y), tint, 10 + chain * 2)
		var mid := origin + sum / cells.size()
		# mult above the chain level means a multiplier stone was part of the pop
		var label := "+%d" % ev["points"]
		if int(ev["mult"]) > chain:
			label += "  x%d" % int(ev["mult"])
		_float_text(label, mid, tint.lightened(0.4), 1.0 + 0.1 * minf(chain, 6))
		if chain >= 2:
			_combo_effect(mid, chain)
	pitch = 1.0 + 0.09 * (chain - 1)
	Sfx.play("pop", pitch)
	if chain >= 2:
		Sfx.play("combo", pitch, 0.7)
	Sfx.vibrate(20 + 10 * mini(chain, 5))
	if biggest >= 5 or chain >= 3:
		_shake(6.0 + 3.0 * mini(chain, 4))
	await get_tree().create_timer(STEP * 1.5).timeout


## Chain announcement. The equipped combo effect changes how it looks.
func _combo_effect(mid: Vector2, chain: int) -> void:
	var scale_f := 1.1 + 0.1 * minf(chain, 6)
	var cv := CosmeticFx.visual(combo_id)
	var style := String(cv.get("style", "classic"))
	var pos := mid + Vector2(0, -cs * 0.6)
	var text := Loc.t("CHAIN x%d") % chain
	match style:
		"shock":
			_float_text(text, pos, Color(1, 0.95, 0.6), scale_f)
			if not low_fx:
				var ring := RingFx.new()
				ring.position = mid
				ring.color = Color(1, 1, 1, 0.9)
				ring.width = 8.0
				add_child(ring)
				var tw := create_tween().set_parallel(true)
				tw.tween_property(ring, "radius", cs * (2.0 + chain), STEP * 3.0).set_ease(
					Tween.EASE_OUT
				)
				tw.tween_property(ring, "modulate:a", 0.0, STEP * 3.0)
				tw.chain().tween_callback(ring.queue_free)
			_shake(8.0 + 2.0 * chain)
		"rainbow":
			_float_text(text, pos, CosmeticFx.rainbow(chain * 0.13), scale_f * 1.1)
			if not low_fx:
				for k in 3:
					_float_text(
						text,
						pos + Vector2(0, cs * 0.1 * (k + 1)),
						CosmeticFx.rainbow(chain * 0.13 + 0.2 * (k + 1)),
						scale_f * 0.8
					)
		"burst":
			var tint: Color = cv.get("tint", Color.WHITE)
			_float_text(text, pos, tint.lightened(0.3), scale_f)
			if not low_fx:
				_burst(mid, tint, 24 + chain * 4)
		_:
			_float_text(text, pos, Color.WHITE, scale_f)


func _blasts(run: Array) -> void:
	for ev in run:
		var kind: int = ev["kind"]
		var center: Vector2i = ev["cell"]
		var accent: Color = Cosmetics.theme(theme_id)["accent"]
		var at := origin + _center(center.x, center.y)
		Sfx.play(String(Sfx.SPECIAL_SOUNDS.get(kind, "pop")))
		if not low_fx:
			_special_effect(kind, at)
		match kind:
			PulseGame.MULT:
				_float_text(Loc.t("MULTIPLIER +1"), at, Color(1, 0.9, 0.3), 1.1)
				continue
			PulseGame.BOMB, PulseGame.NOVA:
				Sfx.vibrate(60)
				_shake(10.0)
			PulseGame.BOLT_H, PulseGame.BOLT_V:
				Sfx.vibrate(40)
				_bolt_line(center, kind == PulseGame.BOLT_H, accent)
		if not low_fx:
			_flash(at, accent)
		var cells: Array = ev["cells"]
		for k in cells.size():
			var cell: Vector2i = cells[k]
			var ci := PulseGame.cell_index(cell.x, cell.y)
			var node: StoneNode = stones.get(ci)
			if node != null:
				stones.erase(ci)
				var tw := create_tween().set_parallel(true)
				(
					tw
					. tween_property(node, "scale", Vector2(1.6, 1.6), STEP * 1.2)
					. set_trans(Tween.TRANS_BACK)
					. set_ease(Tween.EASE_OUT)
				)
				tw.tween_property(node, "modulate:a", 0.0, STEP * 1.2)
				tw.chain().tween_callback(node.queue_free)
			if not low_fx and k < ev["colors"].size():
				_burst(origin + _center(cell.x, cell.y), _tint(int(ev["colors"][k])), 8)
		if int(ev["points"]) > 0:
			_float_text(
				"+%d" % int(ev["points"]), origin + _center(center.x, center.y), Color.WHITE, 1.2
			)
	await get_tree().create_timer(STEP * 1.6).timeout


func _special_effect(kind: int, pos: Vector2) -> void:
	var fx := SpecialFx.new()
	fx.kind = kind
	fx.unit = cs
	fx.position = pos
	fx.z_index = 12
	add_child(fx)
	var tw := fx.create_tween()
	tw.tween_property(fx, "progress", 1.0, STEP * 2.6)
	tw.tween_callback(fx.queue_free)


func _bolt_line(center: Vector2i, horizontal: bool, tint: Color) -> void:
	var line := ColorRect.new()
	line.color = Color(tint, 0.8)
	line.z_index = 10
	if horizontal:
		line.size = Vector2(cs * PulseGame.SIZE, cs * 0.16)
		line.position = origin + Vector2(0, (center.x + 0.5) * cs - cs * 0.08)
	else:
		line.size = Vector2(cs * 0.16, cs * PulseGame.SIZE)
		line.position = origin + Vector2((center.y + 0.5) * cs - cs * 0.08, 0)
	add_child(line)
	var tw := create_tween()
	tw.tween_property(line, "modulate:a", 0.0, STEP * 2.0)
	tw.tween_callback(line.queue_free)


func _flash(pos: Vector2, tint: Color) -> void:
	var ring := RingFx.new()
	ring.position = pos
	ring.color = tint.lerp(Color.WHITE, 0.5)
	ring.width = 10.0
	add_child(ring)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ring, "radius", cs * 1.8, STEP * 2.0).set_trans(Tween.TRANS_QUAD).set_ease(
		Tween.EASE_OUT
	)
	tw.tween_property(ring, "modulate:a", 0.0, STEP * 2.0)
	tw.chain().tween_callback(ring.queue_free)


func _recolors(run: Array) -> void:
	for ev in run:
		var cell: Vector2i = ev["cell"]
		var node: StoneNode = stones.get(PulseGame.cell_index(cell.x, cell.y))
		if node != null:
			node.setup(int(ev["color"]), _tint(int(ev["color"])), cs * 0.34, low_fx, node.kind)
			if not low_fx:
				_special_effect(
					PulseGame.PRISM if ev.has("prism") else PulseGame.CHAMELEON, origin + _center(cell.x, cell.y)
				)
			var tw := create_tween()
			tw.tween_property(node, "scale", Vector2(1.25, 1.25), 0.06)
			tw.tween_property(node, "scale", Vector2.ONE, 0.1)
	Sfx.play("prism" if run[0].has("prism") else "recolor", 1.0, 0.5)


func _spawns(run: Array) -> void:
	for ev in run:
		var cell: Vector2i = ev["cell"]
		var node := _make_stone(cell.x, cell.y, int(ev["color"]), int(ev.get("special", 0)))
		node.scale = Vector2.ZERO
		var tw := create_tween()
		(
			tw
			. tween_property(node, "scale", Vector2.ONE, STEP * 1.2)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)
	await get_tree().create_timer(STEP).timeout


func _burst(pos: Vector2, tint: Color, amount: int) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.emitting = false
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.55
	p.explosiveness = 1.0
	p.spread = 180.0
	p.direction = Vector2.UP
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = cs * 1.0
	p.initial_velocity_max = cs * 2.6
	p.scale_amount_min = cs * 0.05
	p.scale_amount_max = cs * 0.1
	var grad := Gradient.new()
	grad.colors = PackedColorArray([tint.lightened(0.3), Color(tint, 0.0)])
	p.color_ramp = grad
	var pv := CosmeticFx.visual(particle_id)
	p.texture = CosmeticFx.particle_texture(String(pv.get("shape", "circle")))
	if pv.has("tint"):
		var mix: Color = pv["tint"]
		grad.colors = PackedColorArray([mix.lightened(0.2), Color(mix, 0.0)])
	# a textured particle is as large as its texture times the scale; the sizes above are meant in pixels
	if p.texture != null:
		p.scale_amount_min /= p.texture.get_width()
		p.scale_amount_max /= p.texture.get_width()
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func _float_text(text: String, pos: Vector2, tint: Color, scale_f: float) -> void:
	var l := UIKit.lbl(text, int(cs * 0.42 * scale_f), tint)
	l.size = Vector2(cs * 4.0, cs)
	l.position = pos - l.size / 2.0
	l.pivot_offset = l.size / 2.0
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 8)
	l.z_index = 20
	add_child(l)
	l.scale = Vector2(0.4, 0.4)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	tw.tween_property(l, "position:y", l.position.y - cs * 0.8, 0.9).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.55)
	tw.chain().tween_callback(l.queue_free)


func _shake(strength: float) -> void:
	if low_fx:
		return
	var tw := create_tween()
	for n in 5:
		tw.tween_property(
			layer,
			"position",
			origin + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * (1.0 - n / 5.0),
			0.035
		)
	tw.tween_property(layer, "position", origin, 0.04)
