class_name SpecialFx
extends Node2D
## One-shot effect drawn when a special stone fires. Each kind has its own shape. `progress` runs from 0 to 1.

var kind := 0
var unit := 100.0
var progress := 0.0:
	set(value):
		progress = value
		queue_redraw()


func _draw() -> void:
	var p := progress
	var a := 1.0 - p
	match kind:
		PulseGame.BOMB:
			draw_circle(Vector2.ZERO, unit * 1.5 * p, Color(1, 0.55, 0.15, 0.55 * a))
			draw_arc(Vector2.ZERO, unit * 1.8 * p, 0.0, TAU, 40, Color(1, 0.85, 0.4, a), 10.0, true)
		PulseGame.BOLT_H, PulseGame.BOLT_V:
			var dir := Vector2.RIGHT if kind == PulseGame.BOLT_H else Vector2.DOWN
			var side := Vector2(-dir.y, dir.x)
			for s in [-1.0, 1.0]:
				var pts := PackedVector2Array()
				for i in 8:
					var zig := unit * 0.14 * (1.0 if i % 2 == 0 else -1.0)
					pts.append(dir * s * unit * 0.9 * i * p + side * zig)
				draw_polyline(pts, Color(0.8, 0.95, 1.0, a), 6.0, true)
		PulseGame.MULT:
			for i in 4:
				var d := Vector2.from_angle(PI / 4.0 + i * PI / 2.0) * unit * (0.3 + 1.1 * p)
				draw_line(d * 0.6, d, Color(1, 0.9, 0.3, a), 9.0, true)
		PulseGame.CHAMELEON:
			for i in 6:
				var from := i * TAU / 6.0 + p * TAU
				var col := CosmeticFx.rainbow(i / 6.0)
				draw_arc(Vector2.ZERO, unit * 0.75, from, from + TAU / 9.0, 10, Color(col, a), 8.0, true)
		PulseGame.MAGNET:
			for i in 3:
				var r := unit * (1.6 - fmod(p + i / 3.0, 1.0) * 1.4)
				draw_arc(Vector2.ZERO, r, -PI * 0.25, PI * 0.25, 16, Color(1, 0.4, 0.4, a), 6.0, true)
				draw_arc(Vector2.ZERO, r, PI * 0.75, PI * 1.25, 16, Color(0.4, 0.6, 1, a), 6.0, true)
		PulseGame.PRISM:
			for i in 7:
				var d := Vector2.from_angle(-PI * 0.5 + (i - 3) * 0.32)
				draw_line(d * unit * 0.3, d * unit * (0.5 + 1.4 * p), Color(CosmeticFx.rainbow(i / 7.0), a), 7.0, true)
		PulseGame.NOVA:
			var r := unit * 2.4 * p
			var diamond := PackedVector2Array(
				[Vector2(0, -r), Vector2(r, 0), Vector2(0, r), Vector2(-r, 0), Vector2(0, -r)]
			)
			draw_polyline(diamond, Color(1, 0.6, 1, a), 10.0, true)
		PulseGame.TIME:
			draw_arc(Vector2.ZERO, unit * 0.9, -PI / 2.0, -PI / 2.0 + TAU * p, 48, Color(0.5, 1, 0.8, a), 9.0, true)
			draw_line(Vector2.ZERO, Vector2.from_angle(-PI / 2.0 + TAU * p) * unit * 0.8, Color(1, 1, 1, a), 6.0, true)
		PulseGame.FREEZE:
			for i in 6:
				var d := Vector2.from_angle(i * PI / 3.0) * unit * 1.5 * p
				var side := Vector2(-d.y, d.x) * 0.22
				draw_line(Vector2.ZERO, d, Color(0.7, 0.93, 1, a), 5.0, true)
				draw_line(d * 0.6, d * 0.8 + side, Color(0.7, 0.93, 1, a), 4.0, true)
				draw_line(d * 0.6, d * 0.8 - side, Color(0.7, 0.93, 1, a), 4.0, true)
		PulseGame.GRAVITY:
			for i in 3:
				var r := unit * 2.2 * (1.0 - fmod(p + i * 0.28, 1.0))
				draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(0.65, 0.5, 1, a), 7.0, true)
