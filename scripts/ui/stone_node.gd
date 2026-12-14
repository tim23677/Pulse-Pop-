class_name StoneNode
extends Node2D
## Visual stone. Every colour has its own shape so the game is playable without telling hues apart.

var color_index := 0
var color := Color.WHITE
var radius := 40.0
var low_fx := false
var cell := -1
var kind := 0
var skin := "classic"
var _t := 0.0


func setup(index: int, tint: Color, r: float, low: bool, special_kind: int = 0) -> void:
	kind = special_kind
	set_process((kind == PulseGame.CHAMELEON or kind == PulseGame.PRISM) and not low)
	color_index = index
	color = tint
	radius = r
	low_fx = low
	queue_redraw()


static func shape_points(kind: int, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match kind:
		0:  # circle
			for i in 28:
				var a := TAU * i / 28.0
				pts.append(Vector2(cos(a), sin(a)) * r)
		1:  # diamond
			pts = PackedVector2Array(
				[
					Vector2(0, -r * 1.12),
					Vector2(r * 1.05, 0),
					Vector2(0, r * 1.12),
					Vector2(-r * 1.05, 0)
				]
			)
		2:  # rounded square (octagon-ish)
			var s := r * 0.88
			var k := s * 0.35
			pts = PackedVector2Array(
				[
					Vector2(-s + k, -s),
					Vector2(s - k, -s),
					Vector2(s, -s + k),
					Vector2(s, s - k),
					Vector2(s - k, s),
					Vector2(-s + k, s),
					Vector2(-s, s - k),
					Vector2(-s, -s + k)
				]
			)
		3:  # triangle
			for i in 3:
				var a := -PI / 2.0 + TAU * i / 3.0
				pts.append(Vector2(cos(a), sin(a)) * r * 1.15 + Vector2(0, r * 0.12))
		4:  # hexagon
			for i in 6:
				var a := TAU * i / 6.0
				pts.append(Vector2(cos(a), sin(a)) * r * 1.05)
		_:  # star
			for i in 10:
				var a := -PI / 2.0 + TAU * i / 10.0
				var rr := r * 1.18 if i % 2 == 0 else r * 0.58
				pts.append(Vector2(cos(a), sin(a)) * rr)
	return pts


func _draw() -> void:
	var style := String(CosmeticFx.visual(skin).get("style", "glow"))
	if style == "flat":
		_draw_flat()
		return
	if not low_fx and style != "crystal":
		draw_circle(Vector2.ZERO, radius * 1.45, Color(color, 0.10))
		draw_circle(Vector2.ZERO, radius * 1.22, Color(color, 0.16))
	var pts := shape_points(color_index, radius)
	draw_colored_polygon(pts, color.darkened(0.35))
	var inner := PackedVector2Array()
	for p in pts:
		inner.append(p * 0.80)
	draw_colored_polygon(inner, color)
	var core := PackedVector2Array()
	for p in pts:
		core.append(p * 0.42)
	draw_colored_polygon(core, color.lightened(0.55))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(
		closed,
		Color.WHITE if CosmeticFx.high_contrast else color.lightened(0.25),
		6.0 if CosmeticFx.high_contrast else 3.0,
		true
	)
	if style == "crystal":
		for i in pts.size():
			draw_line(Vector2.ZERO, pts[i] * 0.8, Color(1, 1, 1, 0.28), 1.5, true)
		draw_colored_polygon(
			PackedVector2Array([pts[0] * 0.8, pts[pts.size() / 3] * 0.8, Vector2.ZERO]),
			Color(1, 1, 1, 0.22)
		)
	if kind != 0:
		draw_arc(Vector2.ZERO, radius * 1.1, 0.0, TAU, 32, Color(1, 1, 1, 0.55), 2.5, true)
		_draw_special()


## Flat skin: one solid shape with a thin outline, no halo, no inner glow.
func _draw_flat() -> void:
	var pts := shape_points(color_index, radius)
	draw_colored_polygon(pts, color)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(
		closed,
		Color.WHITE if CosmeticFx.high_contrast else color.darkened(0.45),
		6.0 if CosmeticFx.high_contrast else 4.0,
		true
	)
	if kind != 0:
		draw_arc(Vector2.ZERO, radius * 1.1, 0.0, TAU, 32, Color(1, 1, 1, 0.7), 2.5, true)
		_draw_special()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Glyphs are drawn in dark and light so they read on every colour theme.
func _draw_special() -> void:
	var r := radius
	var dark := Color(0.04, 0.03, 0.1, 0.92)
	var light := Color(1, 1, 1, 0.95)
	match kind:
		PulseGame.BOMB:
			draw_circle(Vector2(0, r * 0.08), r * 0.46, dark)
			draw_line(Vector2(r * 0.2, -r * 0.3), Vector2(r * 0.5, -r * 0.62), light, 3.0, true)
			draw_circle(Vector2(r * 0.55, -r * 0.68), r * 0.13, Color(1, 0.8, 0.2))
		PulseGame.BOLT_H:
			_arrow(Vector2(-1, 0), r, dark)
			_arrow(Vector2(1, 0), r, dark)
		PulseGame.BOLT_V:
			_arrow(Vector2(0, -1), r, dark)
			_arrow(Vector2(0, 1), r, dark)
		PulseGame.MULT:
			var w := r * 0.4
			draw_line(Vector2(-w, -w), Vector2(w, w), dark, 6.0, true)
			draw_line(Vector2(-w, w), Vector2(w, -w), dark, 6.0, true)
			draw_line(Vector2(-w, -w), Vector2(w, w), light, 2.5, true)
			draw_line(Vector2(-w, w), Vector2(w, -w), light, 2.5, true)
		PulseGame.CHAMELEON:
			for i in 4:
				var a := _t * 2.4 + TAU * i / 4.0
				draw_circle(Vector2(cos(a), sin(a)) * r * 0.5, r * 0.11, light)
			draw_circle(Vector2.ZERO, r * 0.16, dark)
		PulseGame.PRISM:
			var tri := PackedVector2Array(
				[Vector2(0, -r * 0.5), Vector2(r * 0.46, r * 0.34), Vector2(-r * 0.46, r * 0.34)]
			)
			draw_colored_polygon(tri, dark)
			for i in 3:
				var hue := fmod(_t * 0.4 + i / 3.0, 1.0)
				draw_line(tri[i], tri[(i + 1) % 3], Color.from_hsv(hue, 0.7, 1.0), 4.0, true)
		PulseGame.NOVA:
			for i in 8:
				var a := TAU * i / 8.0 + PI / 8.0
				var long := r * 0.58 if i % 2 == 0 else r * 0.36
				draw_line(
					Vector2(cos(a), sin(a)) * r * 0.12,
					Vector2(cos(a), sin(a)) * long,
					dark,
					5.0,
					true
				)
			draw_circle(Vector2.ZERO, r * 0.14, light)
		PulseGame.TIME:
			draw_arc(Vector2.ZERO, r * 0.46, 0.0, TAU, 28, dark, 6.0, true)
			draw_line(Vector2.ZERO, Vector2(0, -r * 0.34), light, 4.0, true)
			draw_line(Vector2.ZERO, Vector2(r * 0.24, r * 0.1), light, 4.0, true)
		PulseGame.FREEZE:
			for i in 3:
				var a := PI * i / 3.0
				var d := Vector2(cos(a), sin(a)) * r * 0.5
				draw_line(-d, d, dark, 6.0, true)
				draw_line(-d, d, Color(0.7, 0.95, 1), 2.5, true)
		PulseGame.GRAVITY:
			for sx in [-0.26, 0.26]:
				draw_line(Vector2(r * sx, -r * 0.36), Vector2(r * sx, r * 0.2), dark, 6.0, true)
				draw_colored_polygon(
					PackedVector2Array(
						[
							Vector2(r * sx - r * 0.18, r * 0.16),
							Vector2(r * sx + r * 0.18, r * 0.16),
							Vector2(r * sx, r * 0.44)
						]
					),
					dark
				)
		PulseGame.MAGNET:
			var pts := PackedVector2Array()
			for i in 15:
				var a := PI * i / 14.0
				pts.append(Vector2(cos(a), sin(a)) * r * 0.42 + Vector2(0, -r * 0.05))
			draw_polyline(pts, dark, 8.0, true)
			draw_line(
				Vector2(-r * 0.42, -r * 0.05),
				Vector2(-r * 0.42, -r * 0.45),
				Color(1, 0.35, 0.35),
				8.0
			)
			draw_line(
				Vector2(r * 0.42, -r * 0.05), Vector2(r * 0.42, -r * 0.45), Color(0.4, 0.6, 1), 8.0
			)


func _arrow(dir: Vector2, r: float, col: Color) -> void:
	var tip := dir * r * 0.62
	var side := Vector2(-dir.y, dir.x)
	draw_colored_polygon(
		PackedVector2Array([tip, dir * r * 0.18 + side * r * 0.3, dir * r * 0.18 - side * r * 0.3]),
		col
	)
	draw_line(dir * r * 0.18, dir * r * 0.05, col, 5.0)
