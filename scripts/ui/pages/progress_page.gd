class_name ProgressPage
extends RefCounted
## Everything about the player, apart from the game modes on the menu.


static func build(main: Control) -> Control:
	var p := Screens.page(main, "PROGRESS")
	for entry in [
		["PROFILE", "profile"],
		["TROPHIES", "achievements"],
		["REWARDS", "rewards"],
		["LOOKS", "cosmetics"],
		["SCORES", "leaderboards"]
	]:
		p[1].add_child(UIKit.btn(entry[0], UIKit.accent(), 130, 44, main.show_screen.bind(entry[1])))
	return p[0]
