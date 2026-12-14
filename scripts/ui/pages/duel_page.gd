class_name DuelPage
extends RefCounted
## Enter a friend's duel code and play the same board against their score.


static func build(main: Control) -> Control:
	var p := Screens.page(main, "Duel")
	var content: VBoxContainer = p[1]
	content.add_child(
		UIKit.lbl(
			(
				"Paste a duel code. You play the same board and try to beat the score."
				+ " To make your own, finish a Classic, Endless or Survival round and share the result."
			),
			34,
			Color(1, 1, 1, 0.85)
		)
	)
	var field := LineEdit.new()
	field.placeholder_text = "PP-XXXXXXX-XXXXXXX-XXXXXXX"
	field.custom_minimum_size = Vector2(0, 100)
	field.add_theme_font_size_override("font_size", int(32 * CosmeticFx.text_scale))
	content.add_child(field)
	var error := UIKit.lbl("", 32, Color(1, 0.6, 0.4))
	var paste := func() -> void: field.text = DisplayServer.clipboard_get()
	content.add_child(UIKit.btn("PASTE", Color(1, 1, 1, 0.8), 100, 34, paste))
	var play := func() -> void:
		var duel := DuelCode.decode(field.text)
		if duel.has("error"):
			error.text = (
				"That code is from another version of the game. Update both."
				if duel["error"] == "version"
				else "That is not a valid duel code."
			)
			return
		main.start_game(duel["mode"], {"duel_seed": duel["seed"], "duel_target": duel["target"]})
	content.add_child(UIKit.btn("PLAY DUEL", UIKit.accent(), 130, 46, play))
	content.add_child(error)
	return p[0]
