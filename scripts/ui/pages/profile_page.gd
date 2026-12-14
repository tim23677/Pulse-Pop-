class_name ProfilePage
extends RefCounted
## Level, statistics and mastery.


static func build(main: Control) -> Control:
	var p := Screens.page(main, "Profile")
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
