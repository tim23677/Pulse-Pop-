class_name LeaderboardsPage
extends RefCounted
## Local best scores.


static func build(main: Control) -> Control:
	var p := Screens.page(main, "Scores")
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
