class_name ResultView
extends RefCounted
## The overlay at the end of a round.


static func show(s: GameScreen, title: String, summary: Dictionary, won: bool, stars: int) -> void:
	var accent := UIKit.accent()
	s.overlay = ColorRect.new()
	s.overlay.color = Color(0, 0, 0, 0.78)
	s.overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.add_child(s.overlay)
	var box := UIKit.vbox(22)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	s.overlay.add_child(box)
	box.add_child(UIKit.lbl(title, 72, accent))
	box.add_child(UIKit.lbl(s._fmt(s.game.score), 140, Color.WHITE))
	if int(summary["event_coins"]) > 0:
		box.add_child(
			UIKit.lbl(Loc.t("Event reward: %d coins") % int(summary["event_coins"]), 38, Color(1, 0.85, 0.3))
		)
	if summary["practice"]:
		box.add_child(UIKit.lbl("PRACTICE RUN, FIRST TRY COUNTS", 34, Color(1, 1, 1, 0.7)))
	if summary["new_best"]:
		var nb := UIKit.lbl("NEW RECORD", 56, Color(1, 0.9, 0.3))
		box.add_child(nb)
		nb.pivot_offset = Vector2(400, 30)
		var tw := nb.create_tween().set_loops()
		tw.tween_property(nb, "scale", Vector2(1.08, 1.08), 0.5)
		tw.tween_property(nb, "scale", Vector2.ONE, 0.5)
	if won:
		box.add_child(UIKit.lbl("*".repeat(stars) + "-".repeat(3 - stars), 80, Color(1, 0.85, 0.2)))
	box.add_child(
		UIKit.lbl(
			Loc.t("+%d XP   LEVEL %d") % [summary["xp"], summary["level"]], 38, Color(1, 1, 1, 0.8)
		)
	)
	if summary["leveled_up"]:
		var lu := UIKit.lbl("LEVEL UP!", 60, Color(0.6, 1, 0.7))
		box.add_child(lu)
		if not CosmeticFx.reduce_motion:
			lu.modulate.a = 0.0
			var lt := lu.create_tween()
			lt.tween_interval(0.3)
			lt.tween_property(lu, "modulate:a", 1.0, 0.25)
			lt.tween_property(lu, "scale", Vector2(1.15, 1.15), 0.15)
			lt.tween_property(lu, "scale", Vector2.ONE, 0.2)
		Sfx.play("levelup")
	for rank_name in summary["mastery_ranks"]:
		box.add_child(UIKit.lbl(Loc.t("Combo mastery: %s") % Loc.t(rank_name), 34, Color(1, 0.85, 0.3)))
	for item in summary["items"]:
		box.add_child(
			UIKit.lbl(Loc.t("New look: %s") % Loc.t(String(Cosmetics.item(item)["name"])), 34, Color(0.7, 0.9, 1))
		)
	box.add_child(
		UIKit.lbl(
			(
				Loc.t("Pulses %d   Popped %d   Best chain x%d")
				% [s.game.pulses_used, s.game.total_cleared, s.game.best_chain]
			),
			32,
			Color(1, 1, 1, 0.6)
		)
	)
	if s.game.tap_log.size() > OnlineService.MAX_LOG_ENTRIES:
		var note := UIKit.lbl(
			Loc.t("Over %d moves: no replay and no leaderboard entry") % OnlineService.MAX_LOG_ENTRIES,
			30,
			Color(1, 0.75, 0.4)
		)
		note.name = "LongRoundNote"
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size = Vector2(700, 0)
		note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(note)
	# only a few names, so that the buttons below never leave the screen
	for a in summary["unlocked"].slice(0, 3):
		box.add_child(UIKit.lbl(Loc.t("Achievement: %s") % Loc.t(a[1]), 36, Color(0.6, 1, 0.7)))
	var more: int = summary["unlocked"].size() - 3
	if more > 0:
		box.add_child(UIKit.lbl(Loc.t("+%d more achievements") % more, 30, Color(0.6, 1, 0.7)))
	if not summary["unlocked"].is_empty():
		Sfx.play("unlock")
	var buttons := UIKit.vbox(16)
	buttons.custom_minimum_size = Vector2(700, 0)
	var wrap := CenterContainer.new()
	wrap.add_child(buttons)
	box.add_child(wrap)
	if s.mode == "challenge" and won and int(s.opts["level"]) < Challenges.COUNT:
		buttons.add_child(
			UIKit.btn(
				"NEXT CHALLENGE",
				accent,
				120,
				44,
				func() -> void: s.main.start_game("challenge", {"level": int(s.opts["level"]) + 1})
			)
		)
	if s.mode == "boss" and won and int(s.opts["level"]) < Bosses.COUNT:
		buttons.add_child(
			UIKit.btn(
				"NEXT BOSS",
				accent,
				120,
				44,
				func() -> void: s.main.start_game("boss", {"level": int(s.opts["level"]) + 1})
			)
		)
	var again := "TRY AGAIN" if s._has_goal() and not won else "PLAY AGAIN"
	if s.mode != "daily":
		buttons.add_child(
			UIKit.btn(again, accent, 120, 44, s._restart)
		)
	else:
		buttons.add_child(UIKit.btn("SHARE RESULT", accent, 120, 44, share.bind(s)))
	if OnlineScreen.can_offer(s.mode, s.game, summary["practice"], s.replaying):
		if has_ranked_seed(s):
			buttons.add_child(OnlineScreen.submit_button(OnlineService.ranked_run(s.mode, s.game, s.day)))
		else:
			var offline := UIKit.lbl("Played offline, not for the leaderboard", 30, Color(1, 1, 1, 0.6))
			offline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			offline.custom_minimum_size = Vector2(700, 0)
			buttons.add_child(offline)
	buttons.add_child(
		UIKit.btn("MENU", Color(1, 1, 1, 0.8), 110, 40, func() -> void: s.main.show_menu())
	)


## Daily has its seed from the day; other ranked rounds need the one from the server.
static func has_ranked_seed(s: GameScreen) -> bool:
	return not OnlineService.needs_seed(s.mode) or int(s.opts.get("ranked_seed", -1)) == s.game.initial_seed


static func share(s: GameScreen) -> void:
	var text := (
		Loc.t("Pulse Pop Daily #%d: %d points, best chain x%d") % [s.day, s.game.score, s.game.best_chain]
	)
	DisplayServer.clipboard_set(text)
	Sfx.play("unlock")
	s.goal_label.text = Loc.t("Result copied to clipboard")
