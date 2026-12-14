class_name BackgroundFx
extends Control
## Dark gradient with slowly drifting glow orbs. Static when low effects are on.

var t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not (bool(Save.setting("low_fx")) or bool(Save.setting("reduce_motion"))):
		t += delta
		queue_redraw()


func _draw() -> void:
	var th := Cosmetics.theme(String(Save.equipped("theme")))
	var low := bool(Save.setting("low_fx")) or bool(Save.setting("reduce_motion"))
	CosmeticFx.draw_background(self, size, String(Save.equipped("background")), th, t, low)
