class_name CheckMark
extends Control
## A box with a tick when something is done, drawn as shapes.

var done := false


static func make(is_done: bool, size_px: float) -> CheckMark:
	var mark := CheckMark.new()
	mark.done = is_done
	mark.custom_minimum_size = Vector2(size_px, size_px)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return mark


## A check mark in front of a text that takes the rest of the row.
static func row(is_done: bool, label: Label, size_px: float) -> HBoxContainer:
	var line := UIKit.hbox(16)
	line.add_child(make(is_done, size_px))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(label)
	return line


func _draw() -> void:
	var side := minf(size.x, size.y)
	var width := maxf(2.0, side * 0.08)
	var color := Color("3dff8a") if done else Color(1, 1, 1, 0.35)
	draw_rect(Rect2(Vector2.ZERO, Vector2(side, side)).grow(-width), color, false, width)
	if done:
		var tick := PackedVector2Array([Vector2(0.24, 0.52), Vector2(0.43, 0.71), Vector2(0.78, 0.3)])
		for i in tick.size():
			tick[i] *= side
		draw_polyline(tick, color, width * 1.5, true)
