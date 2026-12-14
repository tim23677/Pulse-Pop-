extends Control
## Root: owns the background, safe-area margins and screen switching.

var holder: MarginContainer
var bg: Control
var current: Control
var on_menu := false


func _ready() -> void:
	Loc.apply(String(Save.setting("language")))
	CosmeticFx.apply_settings(Save.data["settings"])
	OS.add_logger(ErrorLogger.new(Services.crashes))
	Services.analytics.set_consent(Consent.analytics_allowed(Save.data["settings"]))
	ReminderService.refresh(Save)
	_send_crash_reports()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg = BackgroundFx.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder = MarginContainer.new()
	add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_safe_area()
	get_tree().root.size_changed.connect(_apply_safe_area)
	Save.changed.connect(func() -> void: bg.queue_redraw())
	show_splash()


func _apply_safe_area() -> void:
	var win := Vector2(get_tree().root.size)
	var safe := DisplayServer.get_display_safe_area()
	var screen := Vector2(DisplayServer.screen_get_size())
	var scale_x := size.x / maxf(win.x, 1.0)
	var scale_y := size.y / maxf(win.y, 1.0)
	var left := maxf(0.0, safe.position.x) * scale_x * (win.x / maxf(screen.x, 1.0))
	var top := maxf(0.0, safe.position.y) * scale_y * (win.y / maxf(screen.y, 1.0))
	var right := maxf(0.0, screen.x - safe.end.x) * scale_x * (win.x / maxf(screen.x, 1.0))
	var bottom := maxf(0.0, screen.y - safe.end.y) * scale_y * (win.y / maxf(screen.y, 1.0))
	holder.add_theme_constant_override("margin_left", int(left) + 40)
	holder.add_theme_constant_override("margin_right", int(right) + 40)
	holder.add_theme_constant_override("margin_top", int(top) + 40)
	holder.add_theme_constant_override("margin_bottom", int(bottom) + 40)


func _swap(screen: Control) -> void:
	if current != null:
		current.queue_free()
	current = screen
	on_menu = false
	screen.modulate.a = 0.0
	holder.add_child(screen)
	var tw := screen.create_tween()
	tw.tween_property(screen, "modulate:a", 1.0, 0.18)


func show_splash() -> void:
	var s := Control.new()
	var title := UIKit.lbl("PULSE POP", 120, UIKit.accent())
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.size = Vector2(900, 160)
	title.position = Vector2(-450, -80)
	s.add_child(title)
	var sub := UIKit.lbl("one tap. one pulse. a chain reaction.", 34, Color(1, 1, 1, 0.6))
	sub.set_anchors_preset(Control.PRESET_CENTER)
	sub.size = Vector2(900, 60)
	sub.position = Vector2(-450, 80)
	s.add_child(sub)
	_swap(s)
	s.gui_input.connect(
		func(event: InputEvent) -> void:
			var tapped := event is InputEventMouseButton or event is InputEventScreenTouch
			if tapped and event.pressed:
				_leave_splash(s)
	)
	var tw := title.create_tween().set_loops(2)
	title.pivot_offset = Vector2(450, 80)
	tw.tween_property(title, "scale", Vector2(1.05, 1.05), 0.4)
	tw.tween_property(title, "scale", Vector2.ONE, 0.4)
	Sfx.play("pulse")
	await get_tree().create_timer(1.3).timeout
	if is_instance_valid(s):
		_leave_splash(s)


## Does nothing once another screen has taken the splash's place.
func _leave_splash(splash: Control) -> void:
	if current != splash:
		return
	if bool(Save.setting("tutorial_done")):
		show_menu()
	else:
		start_tutorial()


func show_menu() -> void:
	# stock up for the next ranked rounds; does nothing while signed out or already stocked
	for mode in GameModes.RANKED:
		OnlineService.shared().fetch_seed(mode)
	if Consent.required() and not Consent.asked(Save.data["settings"]):
		show_screen("consent")
		return
	Sfx.start_music("menu")
	_swap(MenuPage.build(self))
	on_menu = true


func show_screen(screen_name: String, arg: Variant = null) -> void:
	_swap(Screens.build(self, screen_name, arg))


func start_tutorial() -> void:
	var t := TutorialScreen.new()
	t.setup(self)
	_swap(t)


func start_game(mode: String, opts: Dictionary = {}) -> void:
	var g := GameScreen.new()
	if OnlineService.needs_seed(mode) and not opts.has("resume") and not opts.has("replay"):
		opts = opts.duplicate()
		opts.erase("ranked_seed")
		var online := OnlineService.shared()
		var value := online.take_seed(mode)
		if value >= 0:
			opts["ranked_seed"] = value
		online.fetch_seed(mode)
	Sfx.start_music("game")
	g.setup(self, mode, opts)
	_swap(g)


## Android back button. A running round handles it itself (pause and continue).
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or current is GameScreen:
		return
	if current is TutorialScreen:
		current._finish()  # leaving counts as skipping, or it would return on every start
	elif on_menu:
		get_tree().quit()
	else:
		show_menu()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not (current is GameScreen):
		show_menu()


## Only with consent and a configured server; otherwise the entries stay on the device.
func _send_crash_reports() -> void:
	await Services.crashes.flush(Save.data["settings"], OnlineService.shared().send_crash_reports)
