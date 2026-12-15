extends RefCounted
## Godot emulates mouse input for touch. Consume one stream so a touch cannot
## commit twice. Dragging to adjust a preview remains intentional.

const NONE := Vector2i(-1, -1)

var active := false


func cancel() -> void:
	active = false


func button(event: InputEventMouseButton, cell: Vector2i) -> Vector2i:
	if event.button_index != MOUSE_BUTTON_LEFT:
		return NONE
	if event.canceled:
		cancel()
		return NONE
	if event.pressed:
		active = cell != NONE
		return NONE
	var commit := active
	cancel()
	return cell if commit else NONE


static func cell_at(pos: Vector2, origin: Vector2, step: float) -> Vector2i:
	if step <= 0.0 or not pos.is_finite():
		return NONE
	var local := (pos - origin) / step
	var row := floori(local.y)
	var col := floori(local.x)
	return Vector2i(row, col) if PulseGame.in_bounds(row, col) else NONE
