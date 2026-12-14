class_name ChallengesPage
extends RefCounted
## The list of challenges.


static func build(main: Control) -> Control:
	var p := Screens.page(main, "Challenges")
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
