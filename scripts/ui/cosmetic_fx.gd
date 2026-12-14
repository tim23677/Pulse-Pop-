class_name CosmeticFx
extends RefCounted
## Visual side of the cosmetics. Every purchasable item of the categories skin, background, particles, frame and combo
## maps to one entry in VISUALS, so tests/suite_cosmetics.gd can prove that no item exists without a visible effect.
## Themes and pulse effects are handled by Cosmetics.THEMES and Cosmetics.PULSE_FX.

const VISUALS := {
	"classic": {"cat": "skin", "style": "glow"},
	"flat": {"cat": "skin", "style": "flat"},
	"crystal": {"cat": "skin", "style": "crystal"},
	"orbs": {"cat": "background", "style": "orbs"},
	"grid": {"cat": "background", "style": "grid"},
	"stars": {"cat": "background", "style": "stars"},
	"plain": {"cat": "background", "style": "plain"},
	"round": {"cat": "particles", "shape": "circle"},
	"square": {"cat": "particles", "shape": "square"},
	"star": {"cat": "particles", "shape": "star"},
	"none": {"cat": "frame", "style": "none"},
	"frame_cyan": {"cat": "frame", "style": "ring"},
	"frame_gold": {"cat": "frame", "style": "double"},
	"frame_pink": {"cat": "frame", "style": "pulse"},
	"frame_rainbow": {"cat": "frame", "style": "rainbow"},
	"event_winter": {"cat": "frame", "style": "ring", "tint": Color("dff4ff")},
	"event_spring": {"cat": "particles", "shape": "star", "tint": Color("ff9ecb")},
	"event_summer": {"cat": "combo", "style": "burst", "tint": Color("ffd23f")},
	"event_autumn": {"cat": "frame", "style": "double", "tint": Color("d9822b")},
	"boss_1": {"cat": "frame", "style": "double", "tint": Color("9aa7bd")},
	"boss_2": {"cat": "particles", "shape": "square", "tint": Color("ff6a3d")},
	"boss_3": {"cat": "combo", "style": "burst", "tint": Color("8ee8ff")},
	"boss_4": {"cat": "frame", "style": "rainbow", "tint": Color("c36bff")},
	"boss_5": {"cat": "combo", "style": "burst", "tint": Color("ff3d6e")},
	"premium_a": {"cat": "frame", "style": "pulse", "tint": Color("ffb86b")},
	"premium_b": {"cat": "frame", "style": "pulse", "tint": Color("4cc9f0")},
	"premium_c": {"cat": "frame", "style": "pulse", "tint": Color("ff6b3d")},
	"premium_d": {"cat": "frame", "style": "pulse", "tint": Color("a8e6ff")},
	"classic_combo": {"cat": "combo", "style": "classic"},
	"shock": {"cat": "combo", "style": "shock"},
	"rainbow": {"cat": "combo", "style": "rainbow"},
}
const SEASON_TINTS := {
	"a": Color("ffb86b"), "b": Color("4cc9f0"), "c": Color("ff6b3d"), "d": Color("a8e6ff")
}
const SEASON_SHAPES := {"a": "star", "b": "circle", "c": "square", "d": "star"}

## Colour-blind safe palette (Okabe-Ito), used instead of the theme colours when the setting is on.
const COLORBLIND_COLORS := [
	Color("56b4e9"),
	Color("cc79a7"),
	Color("e69f00"),
	Color("0072b2"),
	Color("f0e442"),
	Color("009e73")
]

## Accessibility flags, applied from the settings by CosmeticFx.apply_settings().
static var colorblind := false
static var high_contrast := false
static var reduce_motion := false
static var text_scale := 1.0
static var _textures: Dictionary = {}


static func apply_settings(settings: Dictionary) -> void:
	colorblind = bool(settings.get("colorblind", false))
	high_contrast = bool(settings.get("high_contrast", false))
	reduce_motion = bool(settings.get("reduce_motion", false))
	var ts: Variant = settings.get("text_scale", 1.0)
	text_scale = clampf(float(ts), 0.8, 1.5) if typeof(ts) in [TYPE_INT, TYPE_FLOAT] else 1.0


static func stone_tint(theme_id: String, color_index: int) -> Color:
	if colorblind:
		return COLORBLIND_COLORS[color_index % COLORBLIND_COLORS.size()]
	return Cosmetics.stone_color(theme_id, color_index)


## Visual description of an item id (including the season items), or an empty dictionary.
static func visual(id: String) -> Dictionary:
	if VISUALS.has(id):
		return VISUALS[id]
	if id.begins_with("season_") and id.length() == 9:
		var letter := id.substr(7, 1)
		if SEASON_TINTS.has(letter):
			var tint: Color = SEASON_TINTS[letter]
			match id.substr(8, 1):
				"1":
					return {"cat": "frame", "style": "double", "tint": tint}
				"2":
					return {"cat": "particles", "shape": SEASON_SHAPES[letter], "tint": tint}
				"3":
					return {"cat": "combo", "style": "burst", "tint": tint}
	return {}


static func rainbow(t: float) -> Color:
	return Color.from_hsv(fmod(t, 1.0), 0.65, 1.0)


## Small white texture for CPUParticles2D. The particle colour ramp tints it.
static func particle_texture(shape: String) -> Texture2D:
	if shape == "square":
		return null  # untextured particles are squares
	if _textures.has(shape):
		return _textures[shape]
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := (n - 1) / 2.0
	for y in n:
		for x in n:
			var p := Vector2(x - c, y - c)
			var inside := false
			if shape == "star":
				var ang := atan2(p.y, p.x) + PI / 2.0
				var k := fmod(absf(ang) * 5.0 / TAU * 2.0, 1.0)
				var rr := lerpf(c * 0.45, c * 0.98, absf(k * 2.0 - 1.0))
				inside = p.length() <= rr
			else:
				inside = p.length() <= c
			img.set_pixel(x, y, Color.WHITE if inside else Color(1, 1, 1, 0))
	var tex := ImageTexture.create_from_image(img)
	_textures[shape] = tex
	return tex


## Draws the page background for the equipped background item. `t` is the animation time, `low` switches animation off.
static func draw_background(
	ci: CanvasItem, area: Vector2, bg_id: String, theme: Dictionary, t: float, low: bool
) -> void:
	var top: Color = theme["bg2"] if not high_contrast else Color(0.02, 0.02, 0.04)
	var bottom: Color = theme["bg"] if not high_contrast else Color(0, 0, 0)
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(area.x, 0), area, Vector2(0, area.y)])
	ci.draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))
	var acc: Color = theme["accent"]
	match String(visual(bg_id).get("style", "orbs")):
		"plain":
			return
		"grid":
			var step := area.x / 9.0
			var shift := 0.0 if low else fmod(t * 12.0, step)
			var x := -shift
			while x < area.x:
				ci.draw_line(Vector2(x, 0), Vector2(x, area.y), Color(acc, 0.07), 2.0)
				x += step
			var y := -shift
			while y < area.y:
				ci.draw_line(Vector2(0, y), Vector2(area.x, y), Color(acc, 0.07), 2.0)
				y += step
		"stars":
			for i in 70:
				var fx := fmod(i * 0.6180339 + 0.13, 1.0)
				var fy := fmod(i * 0.4142135 + 0.37, 1.0)
				var tw := 1.0 if low else 0.55 + 0.45 * sin(t * 1.4 + i * 1.7)
				ci.draw_circle(
					Vector2(fx * area.x, fy * area.y), 1.5 + float(i % 3), Color(1, 1, 1, 0.55 * tw)
				)
		_:
			if low:
				return
			for i in 4:
				var phase := t * 0.15 + i * 1.7
				var c := Vector2(
					area.x * (0.5 + 0.4 * sin(phase * 1.3 + i)),
					area.y * (0.5 + 0.4 * cos(phase + i * 2.0))
				)
				ci.draw_circle(c, area.x * 0.35, Color(acc, 0.035))
				ci.draw_circle(c, area.x * 0.2, Color(acc, 0.04))
