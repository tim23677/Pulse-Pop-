class_name BossesPage
extends RefCounted
## The boss fights.


static func build(main: Control) -> Control:
	var p := Screens.page(main, "Bosses")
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
		var head := Loc.t(String(def["name"]))
		v.add_child(UIKit.lbl(head, 40, Color("ffb938"), HORIZONTAL_ALIGNMENT_LEFT))
		if stars > 0:
			var earned := StarRow.make(stars, 40)
			earned.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			v.add_child(earned)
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
