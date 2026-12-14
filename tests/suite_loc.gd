class_name SuiteLoc
extends RefCounted
## Every player-visible English source string that comes from data or a constant has a German translation.
## Dynamic format strings are checked with their placeholders intact.


func _de(text: String) -> String:
	TranslationServer.set_locale("de")
	return TranslationServer.translate(text)


func _placeholders(s: String) -> Array:
	var found: Array = []
	var rx := RegEx.new()
	rx.compile("%[sd]")
	for m in rx.search_all(s):
		found.append(m.get_string())
	return found


func run(t: Object) -> void:
	TranslationServer.set_locale("en")
	t.check(TranslationServer.translate("PLAY") == "PLAY", "english keeps the source text")
	t.check(_de("PLAY") == "SPIELEN", "german translation loads (run godot --import first)")
	var missing: Array = []
	var broken: Array = []
	var texts: Array = []
	for a in Achievements.LIST:
		texts.append(a[1])
		texts.append(a[2])
	for q in Progression.DAILY_POOL + Progression.WEEKLY_POOL:
		texts.append(q[1])
	for k in Cosmetics.ITEMS:
		texts.append(Cosmetics.ITEMS[k]["name"])
	for n in Progression.SEASON_NAMES:
		texts.append(n)
	for sp in HelpTexts.SPECIALS:
		texts.append(sp[0])
		texts.append(sp[1])
	for part in (
		HelpTexts.RULES.split("\n\n")
		+ HelpTexts.ABOUT.split("\n\n")
		+ HelpTexts.PRIVACY.split("\n\n")
		+ HelpTexts.SUPPORT.split("\n\n")
	):
		texts.append(part)
	for st in Tutorial.steps():
		texts.append(st["title"])
		texts.append(st["text"])
	for mode in GameModes.INFO:
		texts.append(GameModes.INFO[mode])
	for event in Events.WEEKLY:
		texts.append(event["name"])
		texts.append(event["rule"])
	for c in Challenges.SHAPE_NAMES:
		texts.append(c)
	for text in texts:
		var s := String(text)
		var tr_s := _de(s)
		if (
			s != ""
			and (tr_s == s)
			and not (
				s
				in [
					"Neon",
					"Aurora",
					"Pink",
					"Orange",
					"Zen",
					"Nova",
					"Ring",
					"Pulse Pop",
					"Support",
					"Boss",
					"Popper",
					"Domino",
					"Veteran",
					"Magnet"
				]
			)
		):
			missing.append(s)
		elif _placeholders(s) != _placeholders(tr_s):
			broken.append(s)
	t.check(
		missing.is_empty(),
		"all data strings have a German translation (missing: %s)" % str(missing.slice(0, 5))
	)
	t.check(
		broken.is_empty(), "translations keep their placeholders (%s)" % str(broken.slice(0, 5))
	)
	# Format strings used through Loc.t: same placeholders in both languages.
	for f in [
		"BEST %d",
		"PULSES %d",
		"LEVEL %d",
		"UNDO (%d)",
		"%d / %d XP",
		"Season: %s (%d days left)",
		"Tier %d of %d. Rewards are cosmetic and coins only.",
		"Reach %d points, %d pulses to start",
		"Pop %d stones (shape: %s), %d pulses to start",
		"%s   %d / %d   (+%d coins)"
	]:
		var tr_f := _de(f)
		t.check(tr_f != f or f in ["LEVEL %d"], "format string translated: " + f)
	TranslationServer.set_locale("en")
	_languages(t)


## msgid -> msgstr of a .po file as tools/make_po.py writes it (one line each).
func _po(language: String) -> Dictionary:
	var out := {}
	var id := ""
	for line in FileAccess.get_file_as_string("res://locales/%s.po" % language).split("\n"):
		if line.begins_with("msgid "):
			id = line.substr(7, line.length() - 8)
		elif line.begins_with("msgstr ") and id != "":
			out[id] = line.substr(8, line.length() - 9)
	return out


func _languages(t: Object) -> void:
	var rx := RegEx.create_from_string("%%|%[0-9]*[sd]")
	var marks := func(s: String) -> Array: return rx.search_all(s).map(
		func(m: RegExMatch) -> String: return m.get_string()
	)
	var german := _po("de")
	for language in ["de", "es", "fr"]:
		t.check(language in Loc.LANGUAGES, language + " can be chosen")
		var table := _po(language)
		var missing: Array = german.keys().filter(func(k: String) -> bool: return table.get(k, "") == "")
		t.check(missing.is_empty(), "%s is complete (missing: %s)" % [language, str(missing.slice(0, 3))])
		var broken: Array = table.keys().filter(
			func(k: String) -> bool: return marks.call(k) != marks.call(table[k])
		)
		t.check(broken.is_empty(), "%s keeps placeholders (%s)" % [language, str(broken.slice(0, 3))])
	TranslationServer.set_locale("es")
	t.check(TranslationServer.translate("PLAY") == "JUGAR", "spanish loads")
	TranslationServer.set_locale("fr")
	t.check(TranslationServer.translate("PLAY") == "JOUER", "french loads")
	TranslationServer.set_locale("en")
