class_name EventsPage
extends RefCounted
## Weekly and seasonal events.


static func build(main: Control) -> Control:
	var p := Screens.page(main, "Events")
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
			Loc.t("Reward claimed")
			if Save.data["events"].has(level["id"])
			else Loc.t("Reward: %d coins") % int(reward["coins"])
		)
		v.add_child(UIKit.lbl(status, 32, Color(1, 0.85, 0.3)))
		if Save.data["events"].has(level["id"]):
			v.add_child(StarRow.make(stars, 40))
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
