class_name Screens
extends RefCounted
## Opens the menu-style screens (one file per page in scripts/ui/pages) and holds what they share.


static func build(main: Control, screen_name: String, _arg: Variant = null) -> Control:
	match screen_name:
		"challenges":
			return ChallengesPage.build(main)
		"bosses":
			return BossesPage.build(main)
		"events":
			return EventsPage.build(main)
		"online":
			return OnlineScreen.build(main)
		"profile":
			return ProfilePage.build(main)
		"achievements":
			return AchievementsPage.build(main)
		"cosmetics":
			return CosmeticsPage.build(main)
		"settings":
			return SettingsPage.build(main)
		"leaderboards":
			return LeaderboardsPage.build(main)
		"shop":
			return CosmeticsPage.build(main)
		"help":
			return HelpPage.build(main)
		"progress":
			return ProgressPage.build(main)
		"rewards":
			return RewardsPage.build(main)
		"about":
			return text_page(main, "About", HelpTexts.ABOUT)
		"duel":
			return DuelPage.build(main)
		"consent":
			return ConsentScreen.build(main)
		"privacy":
			return text_page(main, "Privacy", HelpTexts.PRIVACY)
		"support":
			return text_page(main, "Support", HelpTexts.SUPPORT)
	return MenuPage.build(main)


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
