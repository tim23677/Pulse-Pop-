class_name CosmeticsPage
extends RefCounted
## Looks and coins.


static func build(main: Control) -> Control:
	var p := Screens.page(main, "Looks")
	p[1].add_child(
		UIKit.lbl(
			Loc.t("Cosmetics never change rules or score. Coins: %d") % Inventory.coins(Save.data),
			30,
			Color(1, 1, 1, 0.7)
		)
	)
	for cat in Cosmetics.CATEGORIES:
		p[1].add_child(UIKit.lbl(Cosmetics.CATEGORY_NAMES[cat], 40, Color.WHITE))
		for id in Cosmetics.items_in(cat):
			p[1].add_child(_cosmetic_row(main, id))
	var history: Array = Save.data["inventory"]["history"]
	if not history.is_empty():
		p[1].add_child(UIKit.lbl("Purchase history", 40, Color.WHITE))
		for k in mini(history.size(), 20):
			var entry: Dictionary = history[history.size() - 1 - k]
			var date := Time.get_date_string_from_unix_time(int(entry["day"]) * 86400)
			p[1].add_child(
				UIKit.lbl(
					"%s   %s   %s"
					% [date, Loc.t(String(Cosmetics.item(entry["id"])["name"])), Loc.t("%d coins") % int(entry["price"])],
					28,
					Color(1, 1, 1, 0.7)
				)
			)
	return p[0]


static func _cosmetic_row(main: Control, id: String) -> Control:
	var it := Cosmetics.item(id)
	var st := Inventory.status(Save.data, id)
	var sel: bool = Save.equipped(String(it["cat"])) == id
	var label := Loc.t(String(it["name"]))
	var col: Color = Cosmetics.RARITY_COLORS[it["rarity"]]
	match st:
		"owned":
			label += Loc.t("  (equipped)") if sel else ""
		"buyable":
			label += Loc.t("  (%d coins)") % int(it["price"])
		"locked_level":
			label += Loc.t("  (level %d)") % int(it["level"])
		_:
			label += Loc.t(
				{
					"event": "  (seasonal event)",
					"boss": "  (boss trophy)",
					"premium": "  (season pass)",
				}.get(it.get("source", ""), "  (season reward)")
			)
	var b := UIKit.btn(
		label, col if st == "owned" or st == "buyable" else Color(1, 1, 1, 0.3), 90, 32
	)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = st == "locked_level" or st == "season"
	var armed := [false]
	b.pressed.connect(
		func() -> void:
			if st == "owned":
				Save.equip(id)
				main.show_screen("cosmetics")
			elif st == "buyable":
				if not armed[0]:
					armed[0] = true
					b.text = Loc.t("Tap again to buy for %d coins") % int(it["price"])
					return
				var r := Inventory.buy(Save.data, id, SaveStore.day_number())
				if r["ok"]:
					Save.equip(id)
				main.show_screen("cosmetics")
	)
	var row := UIKit.hbox(14)
	var pv := CosmeticPreview.new()
	pv.setup(id, 90.0)
	row.add_child(pv)
	row.add_child(b)
	return row
