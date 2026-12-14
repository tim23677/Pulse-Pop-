class_name UIKit
extends RefCounted
## Small helpers to build consistent, touch-friendly UI from code.


static func accent() -> Color:
	return Cosmetics.theme(String(Save.equipped("theme")))["accent"]


static func style(
	bg: Color, border: Color = Color(0, 0, 0, 0), radius: int = 28, border_w: int = 0
) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 24
	s.content_margin_right = 24
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


static func lbl(
	text: String,
	size: int = 36,
	color: Color = Color.WHITE,
	align: int = HORIZONTAL_ALIGNMENT_CENTER
) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(size * CosmeticFx.text_scale))
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align as HorizontalAlignment
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A short value at the end of a row. It never wraps: a wrapping label gets no width of its own inside an
## HBox and would break letter by letter.
static func value(text: String, size: int, color: Color = Color.WHITE) -> Label:
	var l := lbl(text, size, color, HORIZONTAL_ALIGNMENT_RIGHT)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


static func btn(
	text: String, color: Color, height: int = 120, font: int = 44, on_press: Callable = Callable()
) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.focus_mode = Control.FOCUS_NONE
	# long translations and large text wrap instead of being cut off
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", int(font * CosmeticFx.text_scale))
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	b.add_theme_stylebox_override("normal", style(Color(color, 0.22), Color(color, 0.9), 34, 3))
	b.add_theme_stylebox_override("hover", style(Color(color, 0.32), color, 34, 3))
	b.add_theme_stylebox_override("pressed", style(Color(color, 0.55), Color.WHITE, 34, 3))
	b.add_theme_stylebox_override(
		"disabled", style(Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.2), 34, 2)
	)
	b.pressed.connect(
		func() -> void:
			Sfx.play("click")
			Sfx.vibrate(15)
	)
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


## A centred column over the whole of `parent` that scrolls once it is taller than the screen.
static func scrolling_column(parent: Control, separation: int) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var column := vbox(separation)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	scroll.add_child(column)
	return column


static func card(color: Color = Color(1, 1, 1, 0.06)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(color, Color(1, 1, 1, 0.12), 32, 2))
	return p


static func vbox(sep: int = 20) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep: int = 20) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func pad(child: Control, margin: int = 24) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", margin)
	m.add_theme_constant_override("margin_right", margin)
	m.add_theme_constant_override("margin_top", margin)
	m.add_theme_constant_override("margin_bottom", margin)
	m.add_child(child)
	return m


static func bar(value: float, color: Color, height: int = 22) -> ProgressBar:
	var b := ProgressBar.new()
	b.min_value = 0.0
	b.max_value = 1.0
	b.value = value
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_stylebox_override("background", style(Color(1, 1, 1, 0.1), Color(0, 0, 0, 0), 12))
	b.add_theme_stylebox_override("fill", style(color, Color(0, 0, 0, 0), 12))
	return b
