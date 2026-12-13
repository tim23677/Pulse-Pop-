class_name Cosmetics
extends RefCounted
## Purely visual unlocks. None of them changes rules, scoring or difficulty.
## Stone colours stay distinguishable by shape in every theme.

const THEMES: Dictionary = {
	"neon": {"name": "Neon", "level": 1,
		"colors": [Color("27e1ff"), Color("ff3ea5"), Color("ff9a2e"), Color("b266ff"), Color("ffe94d"), Color("3dff8a")],
		"bg": Color("07061a"), "bg2": Color("1a1240"), "accent": Color("27e1ff")},
	"sunset": {"name": "Sunset", "level": 3,
		"colors": [Color("ffd166"), Color("ef476f"), Color("ff7b3a"), Color("c77dff"), Color("fff3b0"), Color("06d6a0")],
		"bg": Color("160a1e"), "bg2": Color("4a1a3a"), "accent": Color("ff7b3a")},
	"ocean": {"name": "Ocean", "level": 5,
		"colors": [Color("4cc9f0"), Color("f72585"), Color("ffb703"), Color("7209b7"), Color("e9ff70"), Color("2ec4b6")],
		"bg": Color("03111f"), "bg2": Color("0b3556"), "accent": Color("4cc9f0")},
	"aurora": {"name": "Aurora", "level": 8,
		"colors": [Color("7df9ff"), Color("ff5dc8"), Color("ffa94d"), Color("9d7bff"), Color("f4ff61"), Color("5dff9d")],
		"bg": Color("050b14"), "bg2": Color("0f3b3a"), "accent": Color("5dff9d")},
	"contrast": {"name": "High Contrast", "level": 12,
		"colors": [Color("00e5ff"), Color("ff2d95"), Color("ff8a00"), Color("b57bff"), Color("ffee00"), Color("00e676")],
		"bg": Color("000000"), "bg2": Color("101010"), "accent": Color("ffffff")},
	"candy": {"name": "Candy", "level": 15,
		"colors": [Color("6ee7ff"), Color("ff6ec7"), Color("ffb347"), Color("b388ff"), Color("fff176"), Color("69f0ae")],
		"bg": Color("1b1030"), "bg2": Color("4a2a6a"), "accent": Color("ff6ec7")},
}

## Pulse effect styles: number of rings and whether sparks are drawn.
const PULSE_FX: Dictionary = {
	"classic": {"name": "Classic", "level": 1, "rings": 1, "sparks": false},
	"double": {"name": "Double Ring", "level": 4, "rings": 2, "sparks": false},
	"spark": {"name": "Spark Burst", "level": 7, "rings": 2, "sparks": true},
}


static func theme(id: String) -> Dictionary:
	return THEMES.get(id, THEMES["neon"])


static func stone_color(theme_id: String, color_index: int) -> Color:
	return theme(theme_id)["colors"][color_index]
