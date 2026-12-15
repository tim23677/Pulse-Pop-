class_name SuiteInterface
extends RefCounted
## Logic behind the interface: which challenge levels are open and when the Daily changes on the local clock.


func run(t: Object) -> void:
	print("[interface]")
	t.check(Challenges.unlocked({}, 1), "level 1 is always open")
	t.check(not Challenges.unlocked({}, 2), "level 2 starts locked")
	t.check(Challenges.unlocked({"1": 2}, 2), "winning a level opens the next one")
	t.check(not Challenges.unlocked({"1": 2}, 3), "only the next one")
	t.check(Challenges.unlocked({"17": 1}, 17), "a level solved before the map existed stays open")
	t.check(Challenges.unlocked({"17": 1}, 18), "and so does the level after it")
	t.check(SaveStore.day_change_clock(60) == "01:00", "UTC midnight is 01:00 in German winter time")
	t.check(SaveStore.day_change_clock(120) == "02:00", "and 02:00 in summer time")
	t.check(SaveStore.day_change_clock(-300) == "19:00", "west of Greenwich it is the evening before")
	t.check(SaveStore.day_change_clock(330) == "05:30", "half hour zones keep their minutes")
	_test_board_gesture(t)


func _test_board_gesture(t: Object) -> void:
	const Gesture := preload("res://scripts/ui/board_gesture.gd")
	var gesture := Gesture.new()
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	var cell := Vector2i(1, 2)
	var origin := Vector2(30, 50)
	t.check(Gesture.cell_at(Vector2(51, 61), origin, 10) == cell, "letterboxed row and column")
	t.check(Gesture.cell_at(Vector2(29, 61), origin, 10) == Gesture.NONE, "outside board")
	t.check(Gesture.cell_at(origin, origin, 0) == Gesture.NONE, "zero-size board")
	t.check(gesture.button(event, cell) == Gesture.NONE, "orphan release ignored")
	event.pressed = true
	gesture.button(event, Gesture.NONE)
	event.pressed = false
	t.check(gesture.button(event, cell) == Gesture.NONE, "drag from margin ignored")
	event.pressed = true
	gesture.button(event, Vector2i.ZERO)
	event.pressed = false
	t.check(gesture.button(event, cell) == cell, "drag preview commits final cell")
	t.check(gesture.button(event, cell) == Gesture.NONE, "duplicate release ignored")
	event.pressed = true
	gesture.button(event, cell)
	gesture.cancel()
	event.pressed = false
	t.check(gesture.button(event, cell) == Gesture.NONE, "pause discards held gesture")
	event.pressed = true
	gesture.button(event, cell)
	event.pressed = false
	event.canceled = true
	t.check(gesture.button(event, cell) == Gesture.NONE and not gesture.active, "OS cancellation")
