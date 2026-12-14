class_name SettingsPage
extends RefCounted
## Sound, accessibility, language and links.


static func build(main: Control) -> Control:
	var p := Screens.page(main, "Settings")
	var accent := UIKit.accent()
	for entry in [["Music", "music"], ["Sound effects", "sfx"]]:
		var c := UIKit.card()
		var v := UIKit.vbox(10)
		v.add_child(UIKit.lbl(entry[0], 38, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT))
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = float(Save.setting(entry[1]))
		s.custom_minimum_size = Vector2(0, 70)
		var key: String = entry[1]
		s.value_changed.connect(func(val: float) -> void: Save.set_setting(key, val))
		s.drag_ended.connect(func(_changed: bool) -> void: Sfx.play("tap"))
		v.add_child(s)
		c.add_child(UIKit.pad(v))
		p[1].add_child(c)
	for entry in [
		["Mute all sound", "mute"],
		["Vibration", "vibration"],
		["Move preview", "move_preview"],
		["Chain preview", "chain_preview"],
		["Reduced effects (saves battery)", "low_fx"]
	]:
		var key: String = entry[1]
		var b := UIKit.btn("", accent, 110, 34)
		var refresh := func() -> void:
			b.text = (
				"%s:  %s"
				% [
					Loc.t(String(entry[0])),
					Loc.t("ON") if bool(Save.setting(key)) else Loc.t("OFF")
				]
			)
		refresh.call()
		b.pressed.connect(
			func() -> void:
				Save.set_setting(key, not bool(Save.setting(key)))
				refresh.call()
		)
		p[1].add_child(b)
	for entry in [
		["Colour-blind mode", "colorblind"],
		["High contrast", "high_contrast"],
		["Reduce motion", "reduce_motion"]
	]:
		var akey: String = entry[1]
		var ab := UIKit.btn("", accent, 110, 34)
		var arefresh := func() -> void:
			ab.text = (
				"%s:  %s"
				% [
					Loc.t(String(entry[0])),
					Loc.t("ON") if bool(Save.setting(akey)) else Loc.t("OFF")
				]
			)
		arefresh.call()
		ab.pressed.connect(
			func() -> void:
				Save.set_setting(akey, not bool(Save.setting(akey)))
				CosmeticFx.apply_settings(Save.data["settings"])
				arefresh.call()
		)
		p[1].add_child(ab)
	if Services.native.can_remind():
		p[1].add_child(_reminder_button(accent))
	var ts := UIKit.btn("", accent, 110, 34)
	var ts_refresh := func() -> void:
		ts.text = "%s:  %d%%" % [Loc.t("Large text"), int(CosmeticFx.text_scale * 100.0)]
	ts_refresh.call()
	ts.pressed.connect(
		func() -> void:
			var nxt := (
				1.0
				if CosmeticFx.text_scale >= 1.25
				else (CosmeticFx.text_scale + 0.125 if CosmeticFx.text_scale >= 1.0 else 1.0)
			)
			Save.set_setting("text_scale", nxt)
			CosmeticFx.apply_settings(Save.data["settings"])
			main.show_screen("settings")
	)
	p[1].add_child(ts)
	var lang := UIKit.btn("", accent, 110, 34)
	var lang_refresh := func() -> void:
		lang.text = (
			"%s:  %s"
			% [Loc.t("Language"), Loc.t(String(Loc.NAMES[String(Save.setting("language"))]))]
		)
	lang_refresh.call()
	lang.pressed.connect(
		func() -> void:
			var i := Loc.LANGUAGES.find(String(Save.setting("language")))
			var nxt: String = Loc.LANGUAGES[(i + 1) % Loc.LANGUAGES.size()]
			Save.set_setting("language", nxt)
			Loc.apply(nxt)
			main.show_screen("settings")
	)
	p[1].add_child(lang)
	var reset := UIKit.btn("Reset all progress", Color("ff5252"), 110, 34)
	var armed_reset := [false]
	reset.pressed.connect(
		func() -> void:
			if armed_reset[0]:
				Save.reset_all()
				main.show_screen("settings")
			else:
				armed_reset[0] = true
				reset.text = Loc.t("Really delete everything? Tap again")
	)
	p[1].add_child(reset)
	if Consent.required() or Consent.asked(Save.data["settings"]) or OnlineScreen.available():
		p[1].add_child(
			UIKit.btn("Privacy choices", accent, 110, 34, main.show_screen.bind("consent"))
		)
	var links := UIKit.hbox(14)
	for entry in [["Privacy", "privacy"], ["Support", "support"], ["About", "about"]]:
		var b := UIKit.btn(entry[0], Color(1, 1, 1, 0.7), 100, 32, main.show_screen.bind(entry[1]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		links.add_child(b)
	p[1].add_child(links)
	return p[0]


static func _reminder_button(accent: Color) -> Button:
	var b := UIKit.btn("", accent, 110, 34)
	var refresh := func() -> void:
		b.text = "%s:  %s" % [Loc.t("Daily reminder"), Loc.t("ON") if bool(Save.setting("reminder")) else Loc.t("OFF")]
	refresh.call()
	b.pressed.connect(
		func() -> void:
			var on := not bool(Save.setting("reminder"))
			Save.set_setting("reminder", on)
			if on:
				Services.native.provider.ask_permission()
			ReminderService.refresh(Save)
			refresh.call()
	)
	return b
