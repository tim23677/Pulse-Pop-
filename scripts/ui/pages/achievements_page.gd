class_name AchievementsPage
extends RefCounted
## Trophies.


static func build(main: Control) -> Control:
	var p := Screens.page(main, "Trophies")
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
		var name_label := UIKit.lbl(
			Loc.t(a[1]), 40, Color.WHITE if ok else Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_LEFT
		)
		v.add_child(CheckMark.row(ok, name_label, 40))
		v.add_child(UIKit.lbl(a[2], 28, Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_LEFT))
		if not ok:
			var pr := Achievements.progress(stats, a)
			v.add_child(UIKit.bar(float(pr[0]) / float(pr[1]), UIKit.accent(), 12))
			v.add_child(UIKit.value("%d / %d" % [pr[0], pr[1]], 26, Color(1, 1, 1, 0.55)))
		c.add_child(UIKit.pad(v, 16))
		p[1].add_child(c)
	return p[0]
