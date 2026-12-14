class_name ChallengesPage
extends RefCounted
## The challenges as a map: a winding path per chapter.


static func build(main: Control) -> Control:
	var p := Screens.page(main, "Challenges")
	var won := int(Save.data["stats"]["challenges_won"])
	p[1].add_child(
		UIKit.lbl(Loc.t("%d / %d completed") % [won, Challenges.COUNT], 34, Color(1, 1, 1, 0.7))
	)
	var progress: Dictionary = Save.data["challenges"]
	var path: LevelPath = null
	for n in range(1, Challenges.COUNT + 1):
		if (n - 1) % 10 == 0:
			var earned := 0
			for k in range(n, n + 10):
				earned += int(progress.get(str(k), 0))
			p[1].add_child(
				UIKit.lbl(
					Loc.t("Chapter %d   %d / 30 stars") % [(n - 1) / 10 + 1, earned], 34, Color.WHITE
				)
			)
			path = LevelPath.new()
			path.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			p[1].add_child(path)
		var stars := int(progress.get(str(n), 0))
		var open := Challenges.unlocked(progress, n)
		var col := Color("b266ff") if stars == 0 else Color("ffd34d")
		var b := UIKit.btn(str(n), col, 150, 40, main.start_game.bind("challenge", {"level": n}))
		b.disabled = not open
		path.add_level(b, stars, open)
	return p[0]


# ---- bosses --------------------------------------------------------------------------------------
