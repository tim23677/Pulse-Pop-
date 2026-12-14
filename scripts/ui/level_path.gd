class_name LevelPath
extends Control
## One chapter of the challenge map: its level buttons on a winding path, joined by a line.

const PER_ROW := 3
const NODE := Vector2(190, 150)
const STAR := 34.0
const ROW := 230.0

var _nodes: Array[Control] = []
var _open := 0


## `open` tells whether the path leading to this level is lit.
func add_level(button: Button, stars: int, open: bool) -> void:
	var node := Control.new()
	node.size = Vector2(NODE.x, NODE.y + STAR)
	button.size = NODE
	node.add_child(button)
	var row := StarRow.make(stars, STAR)
	row.position = Vector2((NODE.x - STAR * 3.0) / 2.0, NODE.y + 4.0)
	row.size = Vector2(STAR * 3.0, STAR)
	node.add_child(row)
	add_child(node)
	_nodes.append(node)
	if open:
		_open = _nodes.size()
	custom_minimum_size = Vector2(NODE.x * PER_ROW, ceilf(_nodes.size() / float(PER_ROW)) * ROW)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place()


func _place() -> void:
	var step := (size.x - NODE.x) / (PER_ROW - 1)
	for i in _nodes.size():
		var row := i / PER_ROW
		var column := i % PER_ROW
		# every second row runs back, so the path winds instead of jumping
		if row % 2 == 1:
			column = PER_ROW - 1 - column
		_nodes[i].position = Vector2(step * column, ROW * row)
	queue_redraw()


func _draw() -> void:
	for i in range(1, _nodes.size()):
		var from := _nodes[i - 1].position + NODE / 2.0
		var to := _nodes[i].position + NODE / 2.0
		# only the gap between two buttons is drawn, they are translucent
		var along := (to - from).normalized()
		from += along * (NODE.x if from.y == to.y else NODE.y) / 2.0
		to -= along * (NODE.x if from.y == to.y else NODE.y) / 2.0
		if from.y != to.y:
			from.y += STAR
		draw_line(from, to, Color("b266ff") if i < _open else Color(1, 1, 1, 0.18), 10.0, true)
