class_name ConsentScreen
extends RefCounted
## Asks for consent to rewarded ads and analytics, with a neutral age question (a year, no suggested answer).


static func build(main: Control) -> Control:
	var p := Screens.page(main, "Privacy choices")
	var content: VBoxContainer = p[1]
	var settings: Dictionary = Save.data["settings"]
	var intro := (
		"All are optional and off until you switch them on. The game works the same without them."
		+ " You can change this later in Settings."
	)
	content.add_child(UIKit.lbl(intro, 36, Color(1, 1, 1, 0.85)))
	var now_year: int = Time.get_date_dict_from_system()["year"]
	var year: SpinBox
	if not Consent.asked(settings):
		year = SpinBox.new()
		year.min_value = now_year - 100
		year.max_value = now_year
		year.value = now_year
		year.custom_minimum_size = Vector2(0, 90)
		year.get_line_edit().add_theme_font_size_override("font_size", int(40 * CosmeticFx.text_scale))
		content.add_child(UIKit.lbl("Year of birth", 34, Color.WHITE))
		content.add_child(year)
	var choice := {
		"ads": Consent.ads_allowed(settings),
		"analytics": Consent.analytics_allowed(settings),
		"crashes": Consent.crash_allowed(settings)
	}
	for entry in [["Rewarded ads", "ads"], ["Anonymous statistics", "analytics"], ["Crash reports", "crashes"]]:
		var key: String = entry[1]
		var b := UIKit.btn("", UIKit.accent(), 110, 34)
		var refresh := func() -> void:
			b.text = "%s:  %s" % [Loc.t(String(entry[0])), Loc.t("ON") if choice[key] else Loc.t("OFF")]
		refresh.call()
		b.pressed.connect(
			func() -> void:
				choice[key] = not choice[key]
				refresh.call()
		)
		content.add_child(b)
	if String(settings.get("age_group", "")) == "minor":
		content.add_child(
			UIKit.lbl("Not available at your age.", 34, Color(1, 1, 1, 0.6))
		)
	var store := func() -> void:
		if year == null:
			Consent.update_choices(settings, choice["ads"], choice["analytics"], choice["crashes"])
		else:
			Consent.answer(settings, int(year.value), now_year, choice["ads"], choice["analytics"], choice["crashes"])
		if not Consent.crash_allowed(settings):
			Services.crashes.clear()
		Services.analytics.set_consent(Consent.analytics_allowed(settings))
		Save.save()
		main.show_menu()
	content.add_child(UIKit.btn("SAVE CHOICE", UIKit.accent(), 120, 40, store))
	content.add_child(UIKit.btn("Privacy", Color(1, 1, 1, 0.7), 100, 32, main.show_screen.bind("privacy")))
	return p[0]
