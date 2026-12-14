class_name Screens
extends RefCounted
## All menu-style screens, built in code from the UIKit helpers.


static func build(main: Control, screen_name: String, _arg: Variant = null) -> Control:
	match screen_name:
		"challenges":
			return challenges(main)
		"bosses":
			return bosses(main)
		"events":
			return events(main)
		"online":
			return OnlineScreen.build(main)
		"profile":
			return profile(main)
		"achievements":
			return achievements(main)
		"cosmetics":
			return cosmetics(main)
		"settings":
			return settings(main)
		"leaderboards":
			return leaderboards(main)
		"shop":
			return cosmetics(main)
		"help":
			return help(main)
		"rewards":
			return rewards(main)
		"about":
			return text_page(main, "About", HelpTexts.ABOUT)
		"consent":
			return ConsentScreen.build(main)
		"privacy":
			return text_page(main, "Privacy", HelpTexts.PRIVACY)
		"support":
			return text_page(main, "Support", HelpTexts.SUPPORT)
	return menu(main)


static func page(main: Control, title: String) -> Array:
	var root := UIKit.vbox(24)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var head := UIKit.hbox(16)
	var back := UIKit.btn("<", UIKit.accent(), 100, 52, main.show_menu)
	back.custom_minimum_size = Vector2(120, 100)
	head.add_child(back)
	var t := UIKit.lbl(Loc.t(title).to_upper(), 56, Color.WHITE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(t)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(120, 0)
	head.add_child(gap)
	root.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var content := UIKit.vbox(18)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	return [root, content]


static func text_page(main: Control, title: String, body: String) -> Control:
	var p := page(main, title)
	var c := UIKit.card()
	c.add_child(
		UIKit.pad(UIKit.lbl(Loc.paras(body), 36, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_LEFT))
	)
	p[1].add_child(c)
	return p[0]


# ---- menu -------------------------------------------------------------------------------------


static func menu(main: Control) -> Control:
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
			UIKit.btn("RESUME ROUND", Color("3dff8a"), 130, 46, func() -> void: _resume_round(main))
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
		UIKit.btn(daily_text, Color("ff9a2e"), 130, 46, func() -> void: _play_daily(main))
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
	for entry in [["SCORES", "leaderboards"], ["PROFILE", "profile"], ["TROPHIES", "achievements"]]:
		var b := UIKit.btn(entry[0], Color(1, 1, 1, 0.85), 100, 30, main.show_screen.bind(entry[1]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(b)
	root.add_child(row2)
	var last_row := [["EVENTS", "events"], ["SETTINGS", "settings"], ["INFO", "about"]]
	# the online page only exists where the operator has configured a backend
	if OnlineScreen.available():
		last_row.append(["ONLINE", "online"])
	for group in [[["REWARDS", "rewards"], ["LOOKS", "cosmetics"], ["HOW TO PLAY", "help"]], last_row]:
		var row3 := UIKit.hbox(16)
		for entry in group:
			var b := UIKit.btn(
				entry[0], Color(1, 1, 1, 0.6), 90, 28, main.show_screen.bind(entry[1])
			)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row3.add_child(b)
		root.add_child(row3)
	return root


# ---- challenges ----------------------------------------------------------------------------------


static func challenges(main: Control) -> Control:
	var p := page(main, "Challenges")
	var won := int(Save.data["stats"]["challenges_won"])
	p[1].add_child(
		UIKit.lbl(Loc.t("%d / %d completed") % [won, Challenges.COUNT], 34, Color(1, 1, 1, 0.7))
	)
	var grid: GridContainer = null
	for n in range(1, Challenges.COUNT + 1):
		if (n - 1) % 10 == 0:
			var earned := 0
			for k in range(n, n + 10):
				earned += int(Save.data["challenges"].get(str(k), 0))
			p[1].add_child(
				UIKit.lbl(
					Loc.t("Chapter %d   %d / 30 stars") % [(n - 1) / 10 + 1, earned], 34, Color.WHITE
				)
			)
			grid = GridContainer.new()
			grid.columns = 5
			grid.add_theme_constant_override("h_separation", 14)
			grid.add_theme_constant_override("v_separation", 14)
			grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			p[1].add_child(grid)
		var stars := int(Save.data["challenges"].get(str(n), 0))
		var col := Color("b266ff") if stars == 0 else Color("ffd34d")
		var b := UIKit.btn(
			"%d\n%s" % [n, "*".repeat(stars) if stars > 0 else " "],
			col,
			150,
			34,
			main.start_game.bind("challenge", {"level": n})
		)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	return p[0]


# ---- bosses --------------------------------------------------------------------------------------


static func bosses(main: Control) -> Control:
	var p := page(main, "Bosses")
	p[1].add_child(
		UIKit.lbl(
			Loc.t("%d / %d defeated") % [int(Save.data["stats"]["bosses_won"]), Bosses.COUNT],
			34,
			Color(1, 1, 1, 0.7)
		)
	)
	for n in range(1, Bosses.COUNT + 1):
		var def := Bosses.get_level(n)
		var stars := int(Save.data["bosses"].get(str(n), 0))
		var c := UIKit.card()
		var v := UIKit.vbox(6)
		var head := Loc.t(String(def["name"])) + ("   " + "*".repeat(stars) if stars > 0 else "")
		v.add_child(UIKit.lbl(head, 40, Color("ffb938"), HORIZONTAL_ALIGNMENT_LEFT))
		v.add_child(
			UIKit.lbl(Bosses.describe(def), 28, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_LEFT)
		)
		v.add_child(
			UIKit.btn(
				"FIGHT" if stars == 0 else "AGAIN",
				Color("ffb938"),
				90,
				34,
				main.start_game.bind("boss", {"level": n})
			)
		)
		c.add_child(UIKit.pad(v, 16))
		p[1].add_child(c)
	return p[0]


# ---- events --------------------------------------------------------------------------------------


static func events(main: Control) -> Control:
	var p := page(main, "Events")
	var day := Progression.effective_day(Save.data, SaveStore.day_number())
	for kind in Events.active_kinds(day):
		var i := Events.KINDS.find(kind)
		var level := Events.current(kind, day)
		var reward: Dictionary = Events.REWARDS[kind]
		var stars := int(Save.data["events"].get(level["id"], 0))
		var c := UIKit.card()
		var v := UIKit.vbox(8)
		v.add_child(
			UIKit.lbl(
				Loc.t({"weekly": "WEEKLY EVENT", "monthly": "BOSS EVENT", "seasonal": "SEASONAL EVENT"}[kind]),
				28,
				Color(1, 1, 1, 0.6)
			)
		)
		v.add_child(UIKit.lbl(String(level["name"]), 44, Color("ffb938")))
		v.add_child(UIKit.lbl(Events.describe(level), 30, Color(1, 1, 1, 0.8)))
		var status: String = (
			Loc.t("Reward claimed") + "  " + "*".repeat(stars)
			if Save.data["events"].has(level["id"])
			else Loc.t("Reward: %d coins") % int(reward["coins"])
		)
		v.add_child(UIKit.lbl(status, 32, Color(1, 0.85, 0.3)))
		var item := Events.reward_item(kind, day)
		if item != "":
			v.add_child(
				UIKit.lbl(
					Loc.t("Exclusive look: %s") % Loc.t(String(Cosmetics.item(item)["name"])), 28, Color(0.7, 0.9, 1)
				)
			)
		v.add_child(
			UIKit.lbl(Loc.t("%d days left") % Events.days_left(kind, day), 28, Color(1, 1, 1, 0.6))
		)
		v.add_child(
			UIKit.btn(
				"PLAY",
				Color("ffb938"),
				100,
				38,
				main.start_game.bind("event", {"level": i + 1, "day": Events.period(kind, day)})
			)
		)
		c.add_child(UIKit.pad(v, 16))
		p[1].add_child(c)
	return p[0]


# ---- profile + statistics ----------------------------------------------------------------------


static func profile(main: Control) -> Control:
	var p := page(main, "Profile")
	var accent := UIKit.accent()
	var s: Dictionary = Save.data["stats"]
	var c := UIKit.card()
	var inner := UIKit.vbox(14)
	var pbadge := FrameBadge.new()
	pbadge.setup(
		String(Save.equipped("frame")),
		str(Save.level()),
		accent,
		190.0,
		not CosmeticFx.reduce_motion
	)
	var pcenter := CenterContainer.new()
	pcenter.add_child(pbadge)
	inner.add_child(pcenter)
	inner.add_child(UIKit.lbl(Loc.t("LEVEL %d") % Save.level(), 72, accent))
	inner.add_child(UIKit.bar(Save.level_progress(), accent, 28))
	var next_xp := SaveStore.xp_for_level(Save.level() + 1)
	inner.add_child(
		UIKit.lbl(Loc.t("%d / %d XP") % [int(Save.data["xp"]), next_xp], 30, Color(1, 1, 1, 0.6))
	)
	c.add_child(UIKit.pad(inner))
	p[1].add_child(c)
	var rounds := maxi(1, int(s["rounds"]))
	var rows := [
		["Rounds played", str(int(s["rounds"]))],
		["Highest score", str(int(s["best_score"]))],
		[
			"Average score",
			str(int(int(s["total_score"]) / rounds)) if int(s["rounds"]) > 0 else "-"
		],
		["Best chain", "x%d" % int(s["best_chain"])],
		["Pulses fired", str(int(s["pulses"]))],
		["Stones popped", str(int(s["cleared"]))],
		["Longest run", Loc.t("%d s") % int(float(s["longest_run"]))],
		["Total play time", Loc.t("%d min") % int(float(s["total_time"]) / 60.0)],
		["Challenges won", "%d / %d" % [int(s["challenges_won"]), Challenges.COUNT]],
		["Daily streak", str(int(s["daily_streak"]))],
		["Best daily streak", str(int(s["best_streak"]))],
		["Perfect clears", str(int(s["perfect_total"]))],
		["Classic best", str(int(Save.data["highscores"]["classic"]))],
		["Time Attack best", str(int(Save.data["highscores"]["time_attack"]))],
		["Endless best", str(int(Save.data["highscores"]["endless"]))],
		["Zen best", str(int(Save.data["highscores"]["zen"]))],
		["Survival best", str(int(Save.data["highscores"]["survival"]))],
		["Bosses defeated", "%d / %d" % [int(s["bosses_won"]), Bosses.COUNT]],
	]
	p[1].add_child(_mastery_card())
	for length in range(2, 7):
		rows.append(
			[
				Loc.t("Chains of %d or more") % length if length == 6 else Loc.t("Chains of %d") % length,
				str(int(Save.data["chain_counts"].get(str(length), 0)))
			]
		)
	rows.append(["Special stones fired", str(int(s["specials"]))])
	rows.append(["Best single pulse", str(int(s["best_pulse"]))])
	rows.append(["Great pulses", str(int(s["great_pulses"]))])
	rows.append(["Average pulses per round", str(int(s["pulses"]) / rounds) if int(s["rounds"]) > 0 else "-"])
	rows.append(["Daily Pulses played", str(int(s["daily_played"]))])
	var stats := UIKit.card()
	var list := UIKit.vbox(10)
	for r in rows:
		var h := UIKit.hbox(10)
		var a := UIKit.lbl(r[0], 34, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(UIKit.value(r[1], 36))
		list.add_child(h)
	stats.add_child(UIKit.pad(list))
	p[1].add_child(stats)
	return p[0]


static func _mastery_card() -> Control:
	var accent := UIKit.accent()
	var pts := Mastery.points(Save.data["chain_counts"])
	var rank := Mastery.rank(pts)
	var c := UIKit.card()
	var v := UIKit.vbox(8)
	v.add_child(UIKit.lbl("Combo mastery", 40, Color.WHITE))
	var title := Loc.t(String(Mastery.RANKS[rank - 1][0])) if rank > 0 else Loc.t("No rank yet")
	v.add_child(UIKit.lbl(title, 48, accent))
	if rank < Mastery.RANKS.size():
		var from := int(Mastery.RANKS[rank - 1][1]) if rank > 0 else 0
		var to := int(Mastery.RANKS[rank][1])
		v.add_child(UIKit.bar(float(pts - from) / float(to - from), accent, 20))
		v.add_child(
			UIKit.lbl(
				Loc.t("%d / %d points to the next rank (+%d coins)") % [pts, to, int(Mastery.RANKS[rank][2])],
				28,
				Color(1, 1, 1, 0.65)
			)
		)
	else:
		v.add_child(UIKit.lbl(Loc.t("%d points") % pts, 28, Color(1, 1, 1, 0.65)))
	c.add_child(UIKit.pad(v))
	return c


static func leaderboards(main: Control) -> Control:
	var p := page(main, "Scores")
	p[1].add_child(UIKit.lbl("Your personal bests on this device", 32, Color(1, 1, 1, 0.7)))
	for entry in [
		["Classic", "classic"],
		["Time Attack", "time_attack"],
		["Endless", "endless"],
		["Zen", "zen"],
		["Survival", "survival"]
	]:
		var c := UIKit.card()
		var h := UIKit.hbox(10)
		var a := UIKit.lbl(entry[0], 42, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(UIKit.value(str(int(Save.data["highscores"][entry[1]])), 48, UIKit.accent()))
		var vbox := UIKit.vbox(8)
		vbox.add_child(h)
		var rp: Variant = Save.data["replays"].get(entry[1])
		if rp is Dictionary:
			var mode_id: String = entry[1]
			var replay_data: Dictionary = rp
			vbox.add_child(
				UIKit.btn(
					"WATCH BEST RUN",
					Color(1, 1, 1, 0.7),
					80,
					28,
					func() -> void: main.start_game(mode_id, {"replay": replay_data})
				)
			)
		c.add_child(UIKit.pad(vbox))
		p[1].add_child(c)
	p[1].add_child(UIKit.lbl("Daily Pulse, last 7 days", 36, Color(1, 1, 1, 0.8)))
	var today := SaveStore.day_number()
	var dc := UIKit.card()
	var dl := UIKit.vbox(8)
	for i in 7:
		var d := today - i
		var sc := int(Save.data["daily_scores"].get(str(d), 0))
		var h := UIKit.hbox(10)
		var a := UIKit.lbl(
			Loc.t("Today") if i == 0 else Loc.t("%d days ago") % i,
			32,
			Color(1, 1, 1, 0.7),
			HORIZONTAL_ALIGNMENT_LEFT
		)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(UIKit.value(str(sc) if sc > 0 else "-", 34))
		dl.add_child(h)
	dc.add_child(UIKit.pad(dl))
	p[1].add_child(dc)
	if not OnlineScreen.available():
		p[1].add_child(
			UIKit.lbl("Global leaderboards are not part of this version.", 28, Color(1, 1, 1, 0.45))
		)
	return p[0]


static func achievements(main: Control) -> Control:
	var p := page(main, "Trophies")
	var have: Dictionary = Save.data["achievements"]
	p[1].add_child(
		UIKit.lbl(
			Loc.t("%d / %d unlocked") % [have.size(), Achievements.LIST.size()],
			34,
			Color(1, 1, 1, 0.7)
		)
	)
	var stats := Save.achievement_stats()
	for a in Achievements.LIST:
		var ok := have.has(a[0])
		var c := UIKit.card(Color(UIKit.accent(), 0.12) if ok else Color(1, 1, 1, 0.04))
		var v := UIKit.vbox(4)
		v.add_child(
			UIKit.lbl(
				("[x] " if ok else "[ ] ") + Loc.t(a[1]),
				40,
				Color.WHITE if ok else Color(1, 1, 1, 0.5),
				HORIZONTAL_ALIGNMENT_LEFT
			)
		)
		v.add_child(UIKit.lbl(a[2], 28, Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_LEFT))
		if not ok:
			var pr := Achievements.progress(stats, a)
			v.add_child(UIKit.bar(float(pr[0]) / float(pr[1]), UIKit.accent(), 12))
			v.add_child(UIKit.value("%d / %d" % [pr[0], pr[1]], 26, Color(1, 1, 1, 0.55)))
		c.add_child(UIKit.pad(v, 16))
		p[1].add_child(c)
	return p[0]


## An interrupted round of today continues, so that the one ranked try cannot be restarted from the menu.
static func _play_daily(main: Control) -> void:
	var r: Dictionary = Save.daily_round(SaveStore.day_number())
	if r.is_empty():
		main.start_game("daily")
	else:
		_start_stored(main, r)


static func _resume_round(main: Control) -> void:
	if Save.has_resume():
		_start_stored(main, Save.data["resume"])


## The stored round stays until it is finished or restarted, so a crash cannot lose it.
static func _start_stored(main: Control, stored: Dictionary) -> void:
	var r := stored.duplicate(true)
	var o: Dictionary = r.get("opts", {}).duplicate()
	o["resume"] = r
	main.start_game(String(r["mode"]), o)


static func help(main: Control) -> Control:
	var p := page(main, "How to play")
	p[1].add_child(UIKit.btn("REPLAY TUTORIAL", UIKit.accent(), 110, 42, main.start_tutorial))
	var l := UIKit.lbl(
		Loc.paras(HelpTexts.RULES), 32, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_LEFT
	)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p[1].add_child(l)
	p[1].add_child(UIKit.lbl("Special stones", 40, Color.WHITE))
	for sp in HelpTexts.SPECIALS:
		var c := UIKit.card()
		var v := UIKit.vbox(4)
		v.add_child(UIKit.lbl(sp[0], 34, UIKit.accent(), HORIZONTAL_ALIGNMENT_LEFT))
		var d := UIKit.lbl(sp[1], 28, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_LEFT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(d)
		c.add_child(UIKit.pad(v, 14))
		p[1].add_child(c)
	return p[0]


static func rewards(main: Control) -> Control:
	var p := page(main, "Rewards")
	var accent := UIKit.accent()
	Save.refresh_day()
	var day := Progression.effective_day(Save.data, SaveStore.day_number())
	p[1].add_child(
		UIKit.lbl(Loc.t("Coins: %d") % Inventory.coins(Save.data), 36, Color(1, 0.85, 0.3))
	)
	# daily reward
	var rw: Dictionary = Save.data["rewards"]
	var can := Progression.can_claim_daily(Save.data, SaveStore.day_number())
	var daily_text := (
		Loc.t("Daily reward: %d coins") % Progression.preview_daily(Save.data, SaveStore.day_number())
		if can
		else Loc.t("Daily reward claimed. Streak %d") % int(rw["streak"])
	)
	var db := UIKit.btn(daily_text, accent if can else Color(1, 1, 1, 0.3), 110, 34)
	db.disabled = not can
	db.pressed.connect(
		func() -> void:
			var r := Progression.claim_daily(Save.data, SaveStore.day_number())
			if r["ok"]:
				Save.save()
				Sfx.play("coin")
			main.show_screen("rewards")
	)
	p[1].add_child(db)
	p[1].add_child(
		UIKit.lbl(
			(
				Loc.t("Streak freezes: %d (one is earned every 7 days, it covers one missed day)")
				% int(rw["freezes"])
			),
			26,
			Color(1, 1, 1, 0.55)
		)
	)
	# quests
	for scope in ["daily", "weekly"]:
		p[1].add_child(
			UIKit.lbl("Daily quests" if scope == "daily" else "Weekly quests", 40, Color.WHITE)
		)
		var items: Array = Save.data["quests"][scope]["items"]
		for i in items.size():
			p[1].add_child(_quest_row(main, scope, i, items[i]))
	# season
	var info := Progression.season_info(day)
	var sx := int(Save.data["season"]["xp"])
	var tier := Progression.season_tier(sx)
	p[1].add_child(
		UIKit.lbl(
			Loc.t("Season: %s (%d days left)") % [Loc.t(String(info["name"])), info["days_left"]],
			40,
			Color.WHITE
		)
	)
	p[1].add_child(
		UIKit.lbl(
			(
				Loc.t("Tier %d of %d. Rewards are cosmetic and coins only.")
				% [tier, Progression.SEASON_TIERS]
			),
			28,
			Color(1, 1, 1, 0.6)
		)
	)
	var into := (
		float(sx % Progression.SEASON_XP_PER_TIER) / Progression.SEASON_XP_PER_TIER
		if tier < Progression.SEASON_TIERS
		else 1.0
	)
	p[1].add_child(UIKit.bar(into, accent, 20))
	var claimable := Progression.claimable_count(Save.data)
	var cb := UIKit.btn(
		(
			Loc.t("Claim %d season rewards") % claimable
			if claimable > 1
			else (
				Loc.t("Claim 1 season reward")
				if claimable == 1
				else Loc.t("No season rewards waiting")
			)
		),
		accent if claimable > 0 else Color(1, 1, 1, 0.3),
		100,
		32
	)
	cb.disabled = claimable == 0
	cb.pressed.connect(
		func() -> void:
			for t in range(1, tier + 1):
				Progression.claim_season_tier(Save.data, SaveStore.day_number(), t)
			Save.save()
			Sfx.play("coin")
			main.show_screen("rewards")
	)
	p[1].add_child(cb)
	p[1].add_child(_season_overview(day, tier))
	return p[0]


## Every tier that carries a look, plus the next coin reward, and the state of the premium track.
static func _season_overview(day: int, tier: int) -> Control:
	var idx := Progression.season_index(day)
	var premium := PurchaseService.owns(Save.data, "season_pass")
	var c := UIKit.card()
	var v := UIKit.vbox(8)
	v.add_child(UIKit.lbl("Season rewards", 36, Color.WHITE))
	for t in [10, 20, 30]:
		var rw := Progression.season_reward(idx, t)
		var line := Loc.t("Tier %d: %s") % [t, Loc.t(String(Cosmetics.item(rw["item"])["name"]))]
		v.add_child(UIKit.lbl(("[x] " if tier >= t else "[ ] ") + line, 30, Color(1, 1, 1, 0.8)))
	var top := Progression.premium_reward(idx, Progression.SEASON_TIERS)
	v.add_child(
		UIKit.lbl(
			Loc.t("Season pass, tier %d: %s") % [Progression.SEASON_TIERS, Loc.t(String(Cosmetics.item(top["item"])["name"]))],
			30,
			Color(1, 0.85, 0.4)
		)
	)
	v.add_child(
		UIKit.lbl(
			"Season pass active." if premium else "The season pass cannot be bought in this version.",
			26,
			Color(1, 1, 1, 0.55)
		)
	)
	v.add_child(
		UIKit.lbl("Rewards you have reached are paid out when the season ends.", 26, Color(1, 1, 1, 0.55))
	)
	c.add_child(UIKit.pad(v, 16))
	return c


static func _quest_row(main: Control, scope: String, index: int, it: Dictionary) -> Control:
	var q := Progression.quest_def(it["id"])
	var done := Progression.quest_done(it)
	var label := (
		Loc.t("%s   %d / %d   (+%d coins)")
		% [Loc.t(String(q[1])), int(it["progress"]), int(q[4]), int(q[5])]
	)
	if it["claimed"]:
		label = Loc.t("%s   claimed") % Loc.t(String(q[1]))
	var b := UIKit.btn(
		label, UIKit.accent() if done and not it["claimed"] else Color(1, 1, 1, 0.4), 90, 28
	)
	b.disabled = not done or it["claimed"]
	b.pressed.connect(
		func() -> void:
			if Progression.claim_quest(Save.data, scope, index)["ok"]:
				Save.save()
				Sfx.play("coin")
			main.show_screen("rewards")
	)
	return b


static func cosmetics(main: Control) -> Control:
	var p := page(main, "Looks")
	p[1].add_child(
		UIKit.lbl(
			Loc.t("Cosmetics never change rules or score. Coins: %d") % Inventory.coins(Save.data),
			30,
			Color(1, 1, 1, 0.7)
		)
	)
	for cat in Cosmetics.CATEGORIES:
		p[1].add_child(UIKit.lbl(Cosmetics.CATEGORY_NAMES[cat], 40, Color.WHITE))
		for id in Cosmetics.items_in(cat):
			p[1].add_child(_cosmetic_row(main, id))
	var history: Array = Save.data["inventory"]["history"]
	if not history.is_empty():
		p[1].add_child(UIKit.lbl("Purchase history", 40, Color.WHITE))
		for k in mini(history.size(), 20):
			var entry: Dictionary = history[history.size() - 1 - k]
			var date := Time.get_date_string_from_unix_time(int(entry["day"]) * 86400)
			p[1].add_child(
				UIKit.lbl(
					"%s   %s   %s"
					% [date, Loc.t(String(Cosmetics.item(entry["id"])["name"])), Loc.t("%d coins") % int(entry["price"])],
					28,
					Color(1, 1, 1, 0.7)
				)
			)
	return p[0]


static func _cosmetic_row(main: Control, id: String) -> Control:
	var it := Cosmetics.item(id)
	var st := Inventory.status(Save.data, id)
	var sel: bool = Save.equipped(String(it["cat"])) == id
	var label := Loc.t(String(it["name"]))
	var col: Color = Cosmetics.RARITY_COLORS[it["rarity"]]
	match st:
		"owned":
			label += Loc.t("  (equipped)") if sel else ""
		"buyable":
			label += Loc.t("  (%d coins)") % int(it["price"])
		"locked_level":
			label += Loc.t("  (level %d)") % int(it["level"])
		_:
			label += Loc.t(
				{
					"event": "  (seasonal event)",
					"boss": "  (boss trophy)",
					"premium": "  (season pass)",
				}.get(it.get("source", ""), "  (season reward)")
			)
	var b := UIKit.btn(
		label, col if st == "owned" or st == "buyable" else Color(1, 1, 1, 0.3), 90, 32
	)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = st == "locked_level" or st == "season"
	var armed := [false]
	b.pressed.connect(
		func() -> void:
			if st == "owned":
				Save.equip(id)
				main.show_screen("cosmetics")
			elif st == "buyable":
				if not armed[0]:
					armed[0] = true
					b.text = Loc.t("Tap again to buy for %d coins") % int(it["price"])
					return
				var r := Inventory.buy(Save.data, id, SaveStore.day_number())
				if r["ok"]:
					Save.equip(id)
				main.show_screen("cosmetics")
	)
	var row := UIKit.hbox(14)
	var pv := CosmeticPreview.new()
	pv.setup(id, 90.0)
	row.add_child(pv)
	row.add_child(b)
	return row


static func settings(main: Control) -> Control:
	var p := page(main, "Settings")
	var accent := UIKit.accent()
	for entry in [["Music", "music"], ["Sound effects", "sfx"]]:
		var c := UIKit.card()
		var v := UIKit.vbox(10)
		v.add_child(UIKit.lbl(entry[0], 38, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT))
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = float(Save.setting(entry[1]))
		s.custom_minimum_size = Vector2(0, 70)
		var key: String = entry[1]
		s.value_changed.connect(func(val: float) -> void: Save.set_setting(key, val))
		s.drag_ended.connect(func(_changed: bool) -> void: Sfx.play("tap"))
		v.add_child(s)
		c.add_child(UIKit.pad(v))
		p[1].add_child(c)
	for entry in [
		["Mute all sound", "mute"],
		["Vibration", "vibration"],
		["Move preview", "move_preview"],
		["Chain preview", "chain_preview"],
		["Reduced effects (saves battery)", "low_fx"]
	]:
		var key: String = entry[1]
		var b := UIKit.btn("", accent, 110, 34)
		var refresh := func() -> void:
			b.text = (
				"%s:  %s"
				% [
					Loc.t(String(entry[0])),
					Loc.t("ON") if bool(Save.setting(key)) else Loc.t("OFF")
				]
			)
		refresh.call()
		b.pressed.connect(
			func() -> void:
				Save.set_setting(key, not bool(Save.setting(key)))
				refresh.call()
		)
		p[1].add_child(b)
	for entry in [
		["Colour-blind mode", "colorblind"],
		["High contrast", "high_contrast"],
		["Reduce motion", "reduce_motion"]
	]:
		var akey: String = entry[1]
		var ab := UIKit.btn("", accent, 110, 34)
		var arefresh := func() -> void:
			ab.text = (
				"%s:  %s"
				% [
					Loc.t(String(entry[0])),
					Loc.t("ON") if bool(Save.setting(akey)) else Loc.t("OFF")
				]
			)
		arefresh.call()
		ab.pressed.connect(
			func() -> void:
				Save.set_setting(akey, not bool(Save.setting(akey)))
				CosmeticFx.apply_settings(Save.data["settings"])
				arefresh.call()
		)
		p[1].add_child(ab)
	var ts := UIKit.btn("", accent, 110, 34)
	var ts_refresh := func() -> void:
		ts.text = "%s:  %d%%" % [Loc.t("Large text"), int(CosmeticFx.text_scale * 100.0)]
	ts_refresh.call()
	ts.pressed.connect(
		func() -> void:
			var nxt := (
				1.0
				if CosmeticFx.text_scale >= 1.25
				else (CosmeticFx.text_scale + 0.125 if CosmeticFx.text_scale >= 1.0 else 1.0)
			)
			Save.set_setting("text_scale", nxt)
			CosmeticFx.apply_settings(Save.data["settings"])
			main.show_screen("settings")
	)
	p[1].add_child(ts)
	var lang := UIKit.btn("", accent, 110, 34)
	var lang_refresh := func() -> void:
		lang.text = (
			"%s:  %s"
			% [Loc.t("Language"), Loc.t(String(Loc.NAMES[String(Save.setting("language"))]))]
		)
	lang_refresh.call()
	lang.pressed.connect(
		func() -> void:
			var i := Loc.LANGUAGES.find(String(Save.setting("language")))
			var nxt: String = Loc.LANGUAGES[(i + 1) % Loc.LANGUAGES.size()]
			Save.set_setting("language", nxt)
			Loc.apply(nxt)
			main.show_screen("settings")
	)
	p[1].add_child(lang)
	var reset := UIKit.btn("Reset all progress", Color("ff5252"), 110, 34)
	var armed_reset := [false]
	reset.pressed.connect(
		func() -> void:
			if armed_reset[0]:
				Save.reset_all()
				main.show_screen("settings")
			else:
				armed_reset[0] = true
				reset.text = Loc.t("Really delete everything? Tap again")
	)
	p[1].add_child(reset)
	if Consent.required() or Consent.asked(Save.data["settings"]):
		p[1].add_child(
			UIKit.btn("Ads and analytics", accent, 110, 34, main.show_screen.bind("consent"))
		)
	var links := UIKit.hbox(14)
	for entry in [["Privacy", "privacy"], ["Support", "support"], ["About", "about"]]:
		var b := UIKit.btn(entry[0], Color(1, 1, 1, 0.7), 100, 32, main.show_screen.bind(entry[1]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		links.add_child(b)
	p[1].add_child(links)
	return p[0]
