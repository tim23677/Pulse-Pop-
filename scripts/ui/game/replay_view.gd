class_name ReplayView
extends RefCounted
## Plays a stored run back and offers pause, step and speed.


static func run(s: GameScreen) -> void:
	s.goal_label.text = Loc.t("REPLAY")
	var taps: Array = s.opts["replay"]["taps"]
	var waited := 0.0
	while s.replay_index < taps.size():
		await s.get_tree().process_frame
		if not s.is_inside_tree():
			return
		waited += s.get_process_delta_time() * s.replay_speed
		if s._replay_steps == 0 and (s.replay_paused or waited < 0.8):
			continue
		waited = 0.0
		s._replay_steps = maxi(0, s._replay_steps - 1)
		var cell := int(taps[s.replay_index])
		s.replay_index += 1
		if cell < 0:
			if s.game.undo():
				s.board.sync_all()
				s._update_hud(false)
			continue
		var res := s.game.apply_pulse(cell / PulseGame.SIZE, cell % PulseGame.SIZE)
		if bool(res["valid"]):
			await s.board.play(res["events"])
			if not s.is_inside_tree():
				return
			s._update_hud()
	s.goal_label.text = Loc.t("Replay finished")


static func bar(s: GameScreen, accent: Color) -> HBoxContainer:
	var bar := UIKit.hbox(14)
	var pause_replay := UIKit.btn("PAUSE", accent, 90, 36)
	pause_replay.pressed.connect(
		func() -> void:
			s.replay_paused = not s.replay_paused
			pause_replay.text = "PLAY ON" if s.replay_paused else "PAUSE"
	)
	var step := UIKit.btn(
		"STEP",
		Color(1, 1, 1, 0.8),
		90,
		36,
		func() -> void:
			if s.replay_paused and not s.board.busy:
				s._replay_steps = 1
	)
	var speed := UIKit.btn("1x", Color(1, 1, 1, 0.8), 90, 36)
	speed.pressed.connect(
		func() -> void:
			s.replay_speed = 1.0 if s.replay_speed >= 4.0 else s.replay_speed * 2.0
			speed.text = "%dx" % int(s.replay_speed)
	)
	for b in [pause_replay, step, speed]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(b)
	return bar
