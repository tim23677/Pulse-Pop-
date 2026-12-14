class_name StarRow
extends Control
## Earned stars out of `total`, drawn as shapes so that no font has to supply them.

var stars := 0
var total := 3


static func make(stars_won: int, size_px: float, out_of: int = 3) -> StarRow:
	var row := StarRow.new()
	row.stars = stars_won
	row.total = out_of
	row.custom_minimum_size = Vector2(size_px * out_of, size_px)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


func _draw() -> void:
	var cell := minf(size.x / total, size.y)
	var left := (size.x - cell * total) / 2.0
	for i in total:
		var center := Vector2(left + cell * (i + 0.5), size.y / 2.0)
		var points := PackedVector2Array()
		for k in 10:
			var radius := cell * (0.46 if k % 2 == 0 else 0.2)
			points.append(center + Vector2.from_angle(-PI / 2.0 + PI * k / 5.0) * radius)
		if i < stars:
			draw_colored_polygon(points, Color("ffd34d"))
		points.append(points[0])
		draw_polyline(points, Color("ffd34d") if i < stars else Color(1, 1, 1, 0.35), maxf(2.0, cell * 0.05), true)
