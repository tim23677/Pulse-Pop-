class_name Cosmetics
extends RefCounted
## Catalogue of purely visual items. None of them changes rules, scoring or difficulty.
## An item is available when the player level is high enough (`level`), when it was bought
## with coins (`price`), or when it was earned (`source`: "season", "achievement").

const CATEGORIES := ["theme", "skin", "background", "pulse_fx", "particles", "frame", "combo"]
const CATEGORY_NAMES := {
	"theme": "Colour themes",
	"skin": "Stone skins",
	"background": "Backgrounds",
	"pulse_fx": "Pulse effects",
	"particles": "Particles",
	"frame": "Profile frames",
	"combo": "Combo effects"
}
const RARITY_COLORS := {
	"common": Color("b0b8c8"),
	"rare": Color("4aa8ff"),
	"epic": Color("c36bff"),
	"legendary": Color("ffb938")
}
const DEFAULTS := {
	"theme": "neon",
	"skin": "classic",
	"background": "orbs",
	"pulse_fx": "classic_fx",
	"particles": "round",
	"frame": "none",
	"combo": "classic_combo"
}

const THEMES: Dictionary = {
	"neon":
	{
		"colors":
		[
			Color("27e1ff"),
			Color("ff3ea5"),
			Color("ff9a2e"),
			Color("b266ff"),
			Color("ffe94d"),
			Color("3dff8a")
		],
		"bg": Color("07061a"),
		"bg2": Color("1a1240"),
		"accent": Color("27e1ff")
	},
	"sunset":
	{
		"colors":
		[
			Color("ffd166"),
			Color("ef476f"),
			Color("ff7b3a"),
			Color("c77dff"),
			Color("fff3b0"),
			Color("06d6a0")
		],
		"bg": Color("160a1e"),
		"bg2": Color("4a1a3a"),
		"accent": Color("ff7b3a")
	},
	"ocean":
	{
		"colors":
		[
			Color("4cc9f0"),
			Color("f72585"),
			Color("ffb703"),
			Color("7209b7"),
			Color("e9ff70"),
			Color("2ec4b6")
		],
		"bg": Color("03111f"),
		"bg2": Color("0b3556"),
		"accent": Color("4cc9f0")
	},
	"aurora":
	{
		"colors":
		[
			Color("7df9ff"),
			Color("ff5dc8"),
			Color("ffa94d"),
			Color("9d7bff"),
			Color("f4ff61"),
			Color("5dff9d")
		],
		"bg": Color("050b14"),
		"bg2": Color("0f3b3a"),
		"accent": Color("5dff9d")
	},
	"contrast":
	{
		"colors":
		[
			Color("00e5ff"),
			Color("ff2d95"),
			Color("ff8a00"),
			Color("b57bff"),
			Color("ffee00"),
			Color("00e676")
		],
		"bg": Color("000000"),
		"bg2": Color("101010"),
		"accent": Color("ffffff")
	},
	"candy":
	{
		"colors":
		[
			Color("6ee7ff"),
			Color("ff6ec7"),
			Color("ffb347"),
			Color("b388ff"),
			Color("fff176"),
			Color("69f0ae")
		],
		"bg": Color("1b1030"),
		"bg2": Color("4a2a6a"),
		"accent": Color("ff6ec7")
	},
	"royal":
	{
		"colors":
		[
			Color("5ad1ff"),
			Color("ff4f8b"),
			Color("ffc43d"),
			Color("8f6bff"),
			Color("f7f26b"),
			Color("4be39a")
		],
		"bg": Color("0a0820"),
		"bg2": Color("2a1b5a"),
		"accent": Color("ffc43d")
	},
	"ember":
	{
		"colors":
		[
			Color("63e6ff"),
			Color("ff4d6d"),
			Color("ff9f1c"),
			Color("a06cff"),
			Color("ffe66d"),
			Color("52e08a")
		],
		"bg": Color("120805"),
		"bg2": Color("3a1408"),
		"accent": Color("ff9f1c")
	},
}

## id -> {cat, name, rarity, level, price, source}
const ITEMS: Dictionary = {
	"neon": {"cat": "theme", "name": "Neon", "rarity": "common", "level": 1},
	"sunset": {"cat": "theme", "name": "Sunset", "rarity": "common", "level": 3},
	"ocean": {"cat": "theme", "name": "Ocean", "rarity": "rare", "level": 5},
	"aurora": {"cat": "theme", "name": "Aurora", "rarity": "rare", "level": 8},
	"contrast": {"cat": "theme", "name": "High Contrast", "rarity": "rare", "level": 12},
	"candy": {"cat": "theme", "name": "Candy", "rarity": "epic", "level": 15},
	"royal": {"cat": "theme", "name": "Royal Gold", "rarity": "epic", "price": 600},
	"ember": {"cat": "theme", "name": "Ember", "rarity": "rare", "price": 300},
	"classic": {"cat": "skin", "name": "Classic Glow", "rarity": "common", "level": 1},
	"flat": {"cat": "skin", "name": "Flat", "rarity": "common", "level": 6},
	"crystal": {"cat": "skin", "name": "Crystal", "rarity": "rare", "price": 350},
	"orbs": {"cat": "background", "name": "Drifting Orbs", "rarity": "common", "level": 1},
	"grid": {"cat": "background", "name": "Neon Grid", "rarity": "rare", "level": 7},
	"stars": {"cat": "background", "name": "Starfield", "rarity": "rare", "price": 250},
	"plain": {"cat": "background", "name": "Plain", "rarity": "common", "level": 1},
	"classic_fx": {"cat": "pulse_fx", "name": "Classic Ring", "rarity": "common", "level": 1},
	"double": {"cat": "pulse_fx", "name": "Double Ring", "rarity": "common", "level": 4},
	"spark": {"cat": "pulse_fx", "name": "Spark Burst", "rarity": "rare", "level": 7},
	"round": {"cat": "particles", "name": "Round", "rarity": "common", "level": 1},
	"square": {"cat": "particles", "name": "Pixels", "rarity": "common", "level": 5},
	"star": {"cat": "particles", "name": "Stardust", "rarity": "rare", "price": 200},
	"none": {"cat": "frame", "name": "No frame", "rarity": "common", "level": 1},
	"frame_cyan": {"cat": "frame", "name": "Cyan Ring", "rarity": "common", "level": 2},
	"frame_gold": {"cat": "frame", "name": "Gold Ring", "rarity": "epic", "level": 20},
	"frame_pink": {"cat": "frame", "name": "Pink Pulse", "rarity": "rare", "price": 150},
	"frame_rainbow": {"cat": "frame", "name": "Prism", "rarity": "legendary", "price": 900},
	"classic_combo": {"cat": "combo", "name": "Classic Pop", "rarity": "common", "level": 1},
	"shock": {"cat": "combo", "name": "Shockwave", "rarity": "rare", "level": 9},
	"rainbow": {"cat": "combo", "name": "Rainbow Text", "rarity": "epic", "price": 450},
	# Seasonal events (earned by winning the event of that time of year)
	"event_winter": {"cat": "frame", "name": "Snowfall Ring", "rarity": "epic", "source": "event"},
	"event_spring": {"cat": "particles", "name": "Blossom", "rarity": "epic", "source": "event"},
	"event_summer": {"cat": "combo", "name": "Sunburst", "rarity": "epic", "source": "event"},
	"event_autumn": {"cat": "frame", "name": "Harvest Ring", "rarity": "epic", "source": "event"},
	# Boss trophies (first win)
	"boss_1": {"cat": "frame", "name": "Vault Frame", "rarity": "rare", "source": "boss"},
	"boss_2": {"cat": "particles", "name": "Blast Shards", "rarity": "rare", "source": "boss"},
	"boss_3": {"cat": "combo", "name": "Bolt Flare", "rarity": "epic", "source": "boss"},
	"boss_4": {"cat": "frame", "name": "Chroma Frame", "rarity": "epic", "source": "boss"},
	"boss_5": {"cat": "combo", "name": "Core Breaker", "rarity": "legendary", "source": "boss"},
	# Premium season track (needs the season pass, one frame per season set)
	"premium_a": {"cat": "frame", "name": "Dawn Crown", "rarity": "legendary", "source": "premium"},
	"premium_b": {"cat": "frame", "name": "Tide Crown", "rarity": "legendary", "source": "premium"},
	"premium_c": {"cat": "frame", "name": "Ember Crown", "rarity": "legendary", "source": "premium"},
	"premium_d": {"cat": "frame", "name": "Frost Crown", "rarity": "legendary", "source": "premium"},
	# Season rewards (4 rotating sets of 3, granted by the season track)
	"season_a1": {"cat": "frame", "name": "Dawn Ring", "rarity": "rare", "source": "season"},
	"season_a2": {"cat": "particles", "name": "Dawn Dust", "rarity": "epic", "source": "season"},
	"season_a3": {"cat": "combo", "name": "Dawn Burst", "rarity": "legendary", "source": "season"},
	"season_b1": {"cat": "frame", "name": "Tide Ring", "rarity": "rare", "source": "season"},
	"season_b2": {"cat": "particles", "name": "Tide Dust", "rarity": "epic", "source": "season"},
	"season_b3": {"cat": "combo", "name": "Tide Burst", "rarity": "legendary", "source": "season"},
	"season_c1": {"cat": "frame", "name": "Ember Ring", "rarity": "rare", "source": "season"},
	"season_c2": {"cat": "particles", "name": "Ember Dust", "rarity": "epic", "source": "season"},
	"season_c3": {"cat": "combo", "name": "Ember Burst", "rarity": "legendary", "source": "season"},
	"season_d1": {"cat": "frame", "name": "Frost Ring", "rarity": "rare", "source": "season"},
	"season_d2": {"cat": "particles", "name": "Frost Dust", "rarity": "epic", "source": "season"},
	"season_d3": {"cat": "combo", "name": "Frost Burst", "rarity": "legendary", "source": "season"},
}

## Visual parameters for non-theme items.
const FRAME_STYLES := {
	"none": [Color(0, 0, 0, 0), 0],
	"frame_cyan": [Color("27e1ff"), 6],
	"frame_gold": [Color("ffc43d"), 8],
	"frame_pink": [Color("ff3ea5"), 6],
	"frame_rainbow": [Color("ffffff"), 8],
	"season_a1": [Color("ffb86b"), 6],
	"season_b1": [Color("4cc9f0"), 6],
	"season_c1": [Color("ff6b3d"), 6],
	"season_d1": [Color("a8e6ff"), 6]
}
const PULSE_FX: Dictionary = {
	"classic_fx": {"rings": 1, "sparks": false},
	"double": {"rings": 2, "sparks": false},
	"spark": {"rings": 2, "sparks": true}
}


static func item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func items_in(category: String) -> Array:
	var out: Array = []
	for id in ITEMS:
		if ITEMS[id]["cat"] == category:
			out.append(id)
	return out


static func theme(id: String) -> Dictionary:
	return THEMES.get(id, THEMES["neon"])


static func stone_color(theme_id: String, color_index: int) -> Color:
	return theme(theme_id)["colors"][color_index]


static func season_set(season_index: int) -> Array:
	var letter: String = ["a", "b", "c", "d"][season_index % 4]
	return ["season_%s1" % letter, "season_%s2" % letter, "season_%s3" % letter]
