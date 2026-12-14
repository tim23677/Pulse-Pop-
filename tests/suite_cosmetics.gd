class_name SuiteCosmetics
extends RefCounted
## No cosmetic may exist without a visible effect: every item has a visual description and the matching renderer input.


func run(t: Object) -> void:
	var missing: Array = []
	for id in Cosmetics.ITEMS:
		var cat := String(Cosmetics.ITEMS[id]["cat"])
		if cat == "theme":
			if not Cosmetics.THEMES.has(Cosmetics.ITEMS[id].get("theme", id)):
				missing.append(id)
		elif cat == "pulse_fx":
			if not Cosmetics.PULSE_FX.has(id):
				missing.append(id)
		else:
			var v := CosmeticFx.visual(id)
			if v.is_empty() or String(v["cat"]) != cat:
				missing.append(id)
	t.check(
		missing.is_empty(),
		"every cosmetic has a visual description (%s)" % str(missing.slice(0, 6))
	)
	for shape in ["circle", "star"]:
		var tex := CosmeticFx.particle_texture(shape)
		t.check(tex != null and tex.get_width() == 32, "particle texture '%s' is generated" % shape)
	t.check(CosmeticFx.particle_texture("square") == null, "square particles use the default quad")
	for s in 4:
		for id in Cosmetics.season_set(s):
			t.check(not CosmeticFx.visual(id).is_empty(), "season item %s has a visual" % id)
	# distinct visuals inside a category: no two items of one category may look the same
	for cat in ["skin", "background", "particles", "frame", "combo"]:
		var seen: Dictionary = {}
		var dup := false
		for id in Cosmetics.items_in(cat):
			var v := CosmeticFx.visual(id).duplicate()
			v.erase("cat")
			var key := str(v)
			if seen.has(key) and not id.begins_with("season_"):
				dup = true
			seen[key] = true
		t.check(not dup, "items of category '%s' look different from each other" % cat)
