class_name FrameBadge
extends Control
## Round level badge with the equipped profile frame around it.

var frame_id := "none"
var text := ""
var accent := Color.WHITE
var animate := true
var _t := 0.0


func setup(frame: String, label: String, tint: Color, size_px: float, anim: bool = true) -> void:
	frame_id = frame
	text = label
	accent = tint
	animate = anim
	custom_minimum_size = Vector2(size_px, size_px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := String(CosmeticFx.visual(frame).get("style", "none"))
	set_process(animate and (style == "pulse" or style == "rainbow"))
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 10.0
	draw_circle(c, r, Color(accent, 0.18))
	draw_arc(c, r, 0.0, TAU, 48, Color(accent, 0.6), 3.0, true)
	var vis := CosmeticFx.visual(frame_id)
	var style := String(vis.get("style", "none"))
	var tint: Color = vis.get("tint", Cosmetics.FRAME_STYLES.get(frame_id, [Color.WHITE, 6])[0])
	var w: float = float(Cosmetics.FRAME_STYLES.get(frame_id, [Color.WHITE, 6])[1])
	match style:
		"ring":
			draw_arc(c, r + 6.0, 0.0, TAU, 64, tint, w, true)
		"double":
			draw_arc(c, r + 5.0, 0.0, TAU, 64, tint, w * 0.6, true)
			draw_arc(c, r + 14.0, 0.0, TAU, 64, tint.lightened(0.3), w * 0.45, true)
		"pulse":
			var k := 0.5 + 0.5 * sin(_t * 3.0)
			draw_arc(c, r + 6.0 + 4.0 * k, 0.0, TAU, 64, Color(tint, 0.5 + 0.5 * k), w, true)
		"rainbow":
			for i in 48:
				var a0 := TAU * i / 48.0
				draw_arc(
					c,
					r + 7.0,
					a0,
					a0 + TAU / 48.0 + 0.02,
					3,
					CosmeticFx.rainbow(float(i) / 48.0 + _t * 0.3),
					w,
					true
				)
	var font := ThemeDB.fallback_font
	var fs := int(r * 0.9)
	var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
	draw_string(
		font,
		c + Vector2(-ts.x / 2.0, ts.y * 0.3),
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		-1,
		fs,
		Color.WHITE
	)
