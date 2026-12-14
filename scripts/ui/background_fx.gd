class_name BackgroundFx
extends Control
## Dark gradient with slowly drifting glow orbs. Static when low effects are on.

var t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not bool(Save.setting("low_fx")):
		t += delta
		queue_redraw()


func _draw() -> void:
	var th := Cosmetics.theme(String(Save.equipped("theme")))
	var top: Color = th["bg2"]
	var bottom: Color = th["bg"]
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
	draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))
	if bool(Save.setting("low_fx")):
		return
	var acc: Color = th["accent"]
	for i in 4:
		var phase := t * 0.15 + i * 1.7
		var c := Vector2(
			size.x * (0.5 + 0.4 * sin(phase * 1.3 + i)), size.y * (0.5 + 0.4 * cos(phase + i * 2.0))
		)
		draw_circle(c, size.x * 0.35, Color(acc, 0.035))
		draw_circle(c, size.x * 0.2, Color(acc, 0.04))
