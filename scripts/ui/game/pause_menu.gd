class_name PauseMenu
extends RefCounted
## The overlay of a paused round.


static func open(s: GameScreen) -> void:
	if s.replaying:
		s.main.show_menu()
		return
	if s.finished or s.paused or not s._summary.is_empty():
		return
	s.paused = true
	s.queued_tap = Vector2i(-1, -1)
	var accent := UIKit.accent()
	s.overlay = ColorRect.new()
	(s.overlay as ColorRect).color = Color(0, 0, 0, 0.8)
	s.overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.add_child(s.overlay)
	var box := UIKit.vbox(24)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	s.overlay.add_child(box)
	box.add_child(UIKit.lbl("PAUSED", 90, accent))
	var wrap := CenterContainer.new()
	var buttons := UIKit.vbox(18)
	buttons.custom_minimum_size = Vector2(700, 0)
	wrap.add_child(buttons)
	box.add_child(wrap)
	buttons.add_child(UIKit.btn("RESUME", accent, 120, 46, s._resume))
	if s.mode != "daily":
		buttons.add_child(UIKit.btn("RESTART", accent, 110, 42, s._restart))
	if s.mode == "zen" and s.started:
		buttons.add_child(UIKit.btn("FINISH ROUND", accent, 110, 42, s._finish_round))
	buttons.add_child(UIKit.btn("SAVE AND LEAVE", Color(1, 1, 1, 0.8), 110, 42, s._save_and_leave))
