class_name MenuPage
extends RefCounted
## The start menu.


static func build(main: Control) -> Control:
	var accent := UIKit.accent()
	var root := UIKit.vbox(22)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var lv: int = Save.level()
	var top := UIKit.hbox(16)
	var badge := FrameBadge.new()
	badge.setup(
		String(Save.equipped("frame")), str(lv), accent, 110.0, not CosmeticFx.reduce_motion
	)
	top.add_child(badge)
	var lv_label := UIKit.lbl(Loc.t("LEVEL %d") % lv, 34, Color(1, 1, 1, 0.8))
	lv_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	lv_label.custom_minimum_size = Vector2(230, 0)
	top.add_child(lv_label)
	var xp := UIKit.bar(Save.level_progress(), accent, 20)
	xp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(xp)
	root.add_child(top)

	var title := UIKit.lbl("PULSE POP", 124, accent)
	title.add_theme_color_override("font_outline_color", Color(accent, 0.35))
	title.add_theme_constant_override("outline_size", 14)
	root.add_child(title)
	root.add_child(UIKit.lbl("one tap. one pulse. a chain reaction.", 30, Color(1, 1, 1, 0.55)))

	if Save.read_only:
		root.add_child(
			UIKit.lbl(
				"This save is from a newer version. Update the game, until then nothing is stored.",
				30,
				Color(1, 0.6, 0.4)
			)
		)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(spacer)

	if Save.has_resume():
		root.add_child(
			UIKit.btn("RESUME ROUND", Color("3dff8a"), 130, 46, func() -> void: Screens._resume_round(main))
		)
	var best := int(Save.data["highscores"]["classic"])
	root.add_child(
		UIKit.btn(
			Loc.t("PLAY") + (Loc.t("   best %d") % best if best > 0 else ""),
			accent,
			170,
			64,
			func() -> void: main.start_game("classic")
		)
	)
	var day := SaveStore.day_number()
	var played_today := int(Save.data["daily_scores"].get(str(day), 0))
	var streak := (
		int(Save.data["stats"]["daily_streak"])
		if int(Save.data["stats"]["last_daily"]) >= day - 1
		else 0
	)
	var daily_text := Loc.t("DAILY PULSE")
	if streak > 0:
		daily_text += Loc.t("   streak %d") % streak
	elif played_today > 0:
		daily_text += "   %d" % played_today
	root.add_child(
		UIKit.btn(daily_text, Color("ff9a2e"), 130, 46, func() -> void: Screens._play_daily(main))
	)
	var change := SaveStore.day_change_clock(int(Time.get_time_zone_from_system()["bias"]))
	root.add_child(
		UIKit.lbl(Loc.t("New Daily and streak day at %s") % change, 26, Color(1, 1, 1, 0.55))
	)
	root.add_child(
		UIKit.btn(
			"CHALLENGES", Color("b266ff"), 130, 46, func() -> void: main.show_screen("challenges")
		)
	)
	var row1 := UIKit.hbox(16)
	var ta := UIKit.btn(
		"TIME ATTACK", Color("ff3ea5"), 120, 36, func() -> void: main.start_game("time_attack")
	)
	ta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var en := UIKit.btn(
		"ENDLESS", Color("3dff8a"), 120, 36, func() -> void: main.start_game("endless")
	)
	en.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_child(ta)
	row1.add_child(en)
	root.add_child(row1)
	var row_more := UIKit.hbox(16)
	var zen := UIKit.btn("ZEN", Color("4aa8ff"), 110, 34, func() -> void: main.start_game("zen"))
	var surv := UIKit.btn(
		"SURVIVAL", Color("ff5252"), 110, 34, func() -> void: main.start_game("survival")
	)
	var boss := UIKit.btn(
		"BOSSES", Color("ffb938"), 110, 34, func() -> void: main.show_screen("bosses")
	)
	for b in [zen, surv, boss]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_more.add_child(b)
	root.add_child(row_more)
	var row2 := UIKit.hbox(16)
	for entry in [["EVENTS", "events"], ["DUEL", "duel"], ["PROGRESS", "progress"]]:
		var b := UIKit.btn(entry[0], Color(1, 1, 1, 0.85), 100, 34, main.show_screen.bind(entry[1]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(b)
	root.add_child(row2)
	var last_row := [["HOW TO PLAY", "help"], ["SETTINGS", "settings"], ["INFO", "about"]]
	# the online page only exists where the operator has configured a backend
	if OnlineScreen.available():
		last_row.append(["ONLINE", "online"])
	var row3 := UIKit.hbox(16)
	for entry in last_row:
		var b := UIKit.btn(entry[0], Color(1, 1, 1, 0.6), 90, 28, main.show_screen.bind(entry[1]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row3.add_child(b)
	root.add_child(row3)
	return root


# ---- challenges ----------------------------------------------------------------------------------
