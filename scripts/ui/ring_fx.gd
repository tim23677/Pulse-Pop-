class_name RingFx
extends Node2D
## Expanding wave ring drawn when a pulse is fired.

var radius := 0.0:
	set(v):
		radius = v
		queue_redraw()
var color := Color.WHITE
var width := 8.0
var sparks := false


func _draw() -> void:
	draw_arc(Vector2.ZERO, maxf(radius, 1.0), 0.0, TAU, 64, color, width, true)
	draw_arc(
		Vector2.ZERO,
		maxf(radius * 0.92, 1.0),
		0.0,
		TAU,
		64,
		Color(color, color.a * 0.35),
		width * 2.2,
		true
	)
	if sparks:
		for i in 12:
			var a := TAU * i / 12.0
			draw_circle(Vector2(cos(a), sin(a)) * radius, width * 0.7, color)
