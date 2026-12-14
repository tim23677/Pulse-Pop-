class_name RewardsPage
extends RefCounted
## Daily reward, quests and season.


static func build(main: Control) -> Control:
	var p := Screens.page(main, "Rewards")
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
		var label := UIKit.lbl(line, 30, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
		v.add_child(CheckMark.row(tier >= t, label, 34))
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
