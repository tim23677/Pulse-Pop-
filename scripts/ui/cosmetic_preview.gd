class_name CosmeticPreview
extends Control
## Small preview of one cosmetic item for the Looks screen. It uses the same drawing code as the game.

var item_id := ""
var _t := 0.0


func setup(id: String, px: float = 96.0) -> void:
	item_id = id
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var cat := String(Cosmetics.item(id).get("cat", ""))
	if cat == "skin":
		_add_stone(id, 0, size_hint() / 2.0)
	elif cat == "theme":
		var th := Cosmetics.theme(id)
		for i in 3:
			_add_stone(
				"classic",
				i,
				Vector2(size_hint().x * (0.2 + 0.3 * i), size_hint().y * 0.5),
				th,
				0.17
			)
	set_process(
		(
			cat in ["background", "pulse_fx", "frame", "combo", "particles"]
			and not CosmeticFx.reduce_motion
		)
	)


func size_hint() -> Vector2:
	return custom_minimum_size


func _add_stone(
	skin_id: String, color_index: int, pos: Vector2, th: Dictionary = {}, scale_r: float = 0.32
) -> void:
	var s := StoneNode.new()
	s.skin = skin_id
	var tint: Color = (
		th["colors"][color_index]
		if not th.is_empty()
		else CosmeticFx.stone_tint(String(Save.equipped("theme")), color_index)
	)
	s.setup(color_index, tint, size_hint().x * scale_r, false, 0)
	s.position = pos
	add_child(s)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c := size_hint() / 2.0
	var cat := String(Cosmetics.item(item_id).get("cat", ""))
	var vis := CosmeticFx.visual(item_id)
	var theme := Cosmetics.theme(String(Save.equipped("theme")))
	var acc: Color = theme["accent"]
	match cat:
		"background":
			CosmeticFx.draw_background(self, size_hint(), item_id, theme, _t, false)
		"pulse_fx":
			var fx: Dictionary = Cosmetics.PULSE_FX.get(item_id, Cosmetics.PULSE_FX["classic_fx"])
			var k := fmod(_t * 0.8, 1.0)
			for n in int(fx["rings"]):
				draw_arc(
					c,
					size_hint().x * 0.45 * clampf(k - 0.1 * n, 0.0, 1.0),
					0.0,
					TAU,
					40,
					Color(acc.lerp(Color.WHITE, 0.4 * n), 1.0 - k),
					4.0,
					true
				)
			if bool(fx["sparks"]):
				for i in 8:
					var a := TAU * i / 8.0
					draw_circle(
						c + Vector2(cos(a), sin(a)) * size_hint().x * 0.45 * k,
						3.0,
						Color(1, 1, 1, 1.0 - k)
					)
		"particles":
			var tint: Color = vis.get("tint", acc)
			var tex := CosmeticFx.particle_texture(String(vis.get("shape", "circle")))
			var k2 := fmod(_t * 0.7, 1.0)
			for i in 10:
				var a2 := TAU * i / 10.0 + 0.3
				var p := c + Vector2(cos(a2), sin(a2)) * size_hint().x * 0.42 * k2
				var sz := 14.0 * (1.0 - k2 * 0.5)
				var col := Color(tint, 1.0 - k2)
				if tex == null:
					draw_rect(Rect2(p - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), col)
				else:
					draw_texture_rect(
						tex, Rect2(p - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), false, col
					)
		"frame":
			var tint2: Color = vis.get(
				"tint", Cosmetics.FRAME_STYLES.get(item_id, [Color.WHITE, 6])[0]
			)
			var style := String(vis.get("style", "none"))
			var r := size_hint().x * 0.32
			draw_circle(c, r, Color(acc, 0.2))
			match style:
				"ring":
					draw_arc(c, r + 4.0, 0.0, TAU, 48, tint2, 5.0, true)
				"double":
					draw_arc(c, r + 3.0, 0.0, TAU, 48, tint2, 4.0, true)
					draw_arc(c, r + 10.0, 0.0, TAU, 48, tint2.lightened(0.3), 3.0, true)
				"pulse":
					var kk := 0.5 + 0.5 * sin(_t * 3.0)
					draw_arc(
						c, r + 4.0 + 3.0 * kk, 0.0, TAU, 48, Color(tint2, 0.5 + 0.5 * kk), 5.0, true
					)
				"rainbow":
					for i in 36:
						var a3 := TAU * i / 36.0
						draw_arc(
							c,
							r + 5.0,
							a3,
							a3 + TAU / 36.0 + 0.02,
							3,
							CosmeticFx.rainbow(float(i) / 36.0 + _t * 0.3),
							5.0,
							true
						)
		"combo":
			var style2 := String(vis.get("style", "classic"))
			var font := ThemeDB.fallback_font
			var col2 := Color.WHITE
			if style2 == "rainbow":
				col2 = CosmeticFx.rainbow(_t * 0.5)
			elif style2 == "burst":
				col2 = Color(vis.get("tint", Color.WHITE)).lightened(0.3)
			elif style2 == "shock":
				var kr := fmod(_t * 1.2, 1.0)
				draw_arc(
					c, size_hint().x * 0.5 * kr, 0.0, TAU, 40, Color(1, 1, 1, 1.0 - kr), 4.0, true
				)
			var txt := "x3"
			var fs := int(size_hint().x * 0.34)
			var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
			draw_string(
				font,
				c + Vector2(-ts.x / 2.0, ts.y * 0.3),
				txt,
				HORIZONTAL_ALIGNMENT_CENTER,
				-1,
				fs,
				col2
			)
