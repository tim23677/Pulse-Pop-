class_name GameHud
extends RefCounted
## Builds the round screen (title, score, goal, board, buttons) and keeps its labels current.


static func build(s: GameScreen) -> void:
	var accent := UIKit.accent()
	var root := UIKit.vbox(18)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 14)
	s.add_child(root)

	var top := UIKit.hbox(16)
	var pause_btn := UIKit.btn("II", accent, 100, 44, s._pause)
	pause_btn.custom_minimum_size = Vector2(120, 100)
	top.add_child(pause_btn)
	var title_text := Loc.t(GameModes.title(s.mode)).to_upper()
	if s.mode == "challenge":
		title_text = Loc.t("CHALLENGE %s") % s.opts.get("level", "")
	elif s.mode == "boss" or s.mode == "event":
		title_text = Loc.t(String(s.level_def["name"])).to_upper()
	if s.opts.has("duel_seed"):
		title_text = Loc.t("DUEL") + ": " + title_text
	var title := UIKit.lbl(title_text, 40, Color(1, 1, 1, 0.8))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(120, 0)
	top.add_child(spacer)
	root.add_child(top)

	s.score_label = UIKit.lbl("0", 120, Color.WHITE)
	root.add_child(s.score_label)
	var hs := highscore(s)
	s.best_label = UIKit.lbl(
		Loc.t("BEST %d") % hs if not s._has_goal() and not s.replaying else "",
		32,
		Color(1, 1, 1, 0.55)
	)
	root.add_child(s.best_label)

	var stats := UIKit.hbox(12)
	s.pulses_label = UIKit.lbl("", 44, accent)
	s.pulses_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.chain_label = UIKit.lbl("", 44, Color(1, 1, 1, 0.8))
	s.chain_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(s.pulses_label)
	stats.add_child(s.chain_label)
	root.add_child(stats)

	s.goal_label = UIKit.lbl("", 32, Color(1, 1, 1, 0.75))
	root.add_child(s.goal_label)
	s.time_label = UIKit.lbl("", 56, Color.WHITE)
	root.add_child(s.time_label)

	s.board = BoardView.new()
	s.board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.board.custom_minimum_size = Vector2(300, 300)
	s.board.theme_id = String(Save.equipped("theme"))
	s.board.pulse_fx = String(Save.equipped("pulse_fx"))
	s.board.skin_id = String(Save.equipped("skin"))
	s.board.particle_id = String(Save.equipped("particles"))
	s.board.combo_id = String(Save.equipped("combo"))
	s.board.low_fx = bool(Save.setting("low_fx")) or bool(Save.setting("reduce_motion"))
	root.add_child(s.board)
	s.board.show_moves = bool(Save.setting("move_preview"))
	s.board.show_chain = bool(Save.setting("chain_preview"))
	s.board.bind(s.game)
	s.board.cell_tapped.connect(s._on_tap)

	if s.replaying:
		root.add_child(s._replay_bar(accent))
	var bar := UIKit.hbox(14)
	bar.visible = not s.replaying
	s.undo_btn = UIKit.btn("", Color(1, 1, 1, 0.8), 90, 36, s._undo)
	s.undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.hint_btn = UIKit.btn("HINT", accent, 90, 36, s._hint)
	s.hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(s.undo_btn)
	bar.add_child(s.hint_btn)
	if s.can_offer_rewarded_undo():
		s.ad_btn = UIKit.btn("UNDO FOR AD", Color("ffb938"), 90, 30, s._rewarded_undo)
		s.ad_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(s.ad_btn)
	root.add_child(bar)

	if s._has_goal():
		s.goal_label.text = goal_text(s)
		# the name of the board appears once the board has its size
		var intro := s.create_tween()
		intro.tween_interval(0.35)
		intro.tween_callback(s.board.float_note.bind(Loc.t(String(s.level_def.get("name", "Challenge"))), accent))
	elif s.mode == "time_attack":
		s.goal_label.text = Loc.t("Score as much as you can in 60 seconds")
	elif s.mode == "daily":
		s.goal_label.text = Loc.t("Same board for everyone today")
	elif s.opts.has("duel_target"):
		s.goal_label.text = Loc.t("Beat %d points") % int(s.opts["duel_target"])
	else:
		s.goal_label.text = Loc.t("Tap a cell. Stones within reach slide towards it.")
	update(s, false)


## The goal of a level and how far the round has come.
static func goal_text(s: GameScreen) -> String:
	var text := ""
	match s.mode:
		"challenge":
			text = Challenges.describe(s.level_def)
		"boss":
			text = Bosses.describe(s.level_def)
		"event":
			text = Events.describe(s.level_def)
	var value := int(s.level_def["goal"]["value"])
	return text + "\n" + Loc.t("Progress: %d / %d") % [mini(Challenges.progress(s.level_def, s.game), value), value]


static func highscore(s: GameScreen) -> int:
	match s.mode:
		"daily":
			return int(Save.data["daily_scores"].get(str(s.day), 0))
		"classic", "time_attack", "endless", "zen", "survival":
			return int(Save.data["highscores"][s.mode])
	return 0


static func update(s: GameScreen, animate: bool = true) -> void:
	if not animate:
		s.shown_score = s.game.score
		s.score_label.text = s._fmt(s.game.score)
	if s.mode == "time_attack" or s.mode == "zen":
		s.pulses_label.text = Loc.t("PULSES %d") % s.game.pulses_used
		s.time_label.text = "%d" % ceili(s.time_left) if s.mode == "time_attack" else ""
	else:
		s.pulses_label.text = Loc.t("PULSES %d") % s.game.pulses_left
		s.time_label.text = ""
	s.chain_label.text = Loc.t("BEST CHAIN x%d") % s.game.best_chain if s.game.best_chain > 0 else ""
	if s._has_goal() and s.goal_label != null and not s.replaying:
		s.goal_label.text = goal_text(s)
	if s.game.freeze_charges > 0:
		s.chain_label.text += "   " + Loc.t("FREEZE") + " %d" % s.game.freeze_charges
	if s.undo_btn != null:
		s.undo_btn.text = Loc.t("UNDO (%d)") % s.game.undo_charges
		s.undo_btn.disabled = not s.game.can_undo()


## Last five seconds of Time Attack: one tick per second, and the number grows unless motion is reduced.
static func countdown(s: GameScreen) -> void:
	var second := ceili(s.time_left)
	if second == s._last_tick or second > 5 or second <= 0:
		return
	s._last_tick = second
	Sfx.play("tap", 1.6)
	if not s.board.low_fx:
		s.time_label.pivot_offset = s.time_label.size / 2.0
		var tw := s.create_tween()
		tw.tween_property(s.time_label, "scale", Vector2(1.35, 1.35), 0.08)
		tw.tween_property(s.time_label, "scale", Vector2.ONE, 0.25)
