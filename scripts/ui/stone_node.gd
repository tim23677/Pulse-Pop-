class_name StoneNode
extends Node2D
## Visual stone. Every colour has its own shape so the game is playable without telling hues apart.

var color_index := 0
var color := Color.WHITE
var radius := 40.0
var low_fx := false
var cell := -1


func setup(index: int, tint: Color, r: float, low: bool) -> void:
	color_index = index
	color = tint
	radius = r
	low_fx = low
	queue_redraw()


static func shape_points(kind: int, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match kind:
		0: # circle
			for i in 28:
				var a := TAU * i / 28.0
				pts.append(Vector2(cos(a), sin(a)) * r)
		1: # diamond
			pts = PackedVector2Array([Vector2(0, -r * 1.12), Vector2(r * 1.05, 0), Vector2(0, r * 1.12), Vector2(-r * 1.05, 0)])
		2: # rounded square (octagon-ish)
			var s := r * 0.88
			var k := s * 0.35
			pts = PackedVector2Array([Vector2(-s + k, -s), Vector2(s - k, -s), Vector2(s, -s + k), Vector2(s, s - k),
				Vector2(s - k, s), Vector2(-s + k, s), Vector2(-s, s - k), Vector2(-s, -s + k)])
		3: # triangle
			for i in 3:
				var a := -PI / 2.0 + TAU * i / 3.0
				pts.append(Vector2(cos(a), sin(a)) * r * 1.15 + Vector2(0, r * 0.12))
		4: # hexagon
			for i in 6:
				var a := TAU * i / 6.0
				pts.append(Vector2(cos(a), sin(a)) * r * 1.05)
		_: # star
			for i in 10:
				var a := -PI / 2.0 + TAU * i / 10.0
				var rr := r * 1.18 if i % 2 == 0 else r * 0.58
				pts.append(Vector2(cos(a), sin(a)) * rr)
	return pts


func _draw() -> void:
	if not low_fx:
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
	draw_polyline(closed, color.lightened(0.25), 3.0, true)
