class_name Loc
extends RefCounted
## Localisation helper. Source strings are English and are the message ids of locales/*.po (Godot's gettext
## support). Use Loc.t() wherever a string is not passed to a Control that translates itself, notably in static code.

const LANGUAGES := ["auto", "en", "de", "es", "fr"]
const NAMES := {"auto": "Automatic", "en": "English", "de": "Deutsch", "es": "Español", "fr": "Français"}


static func t(text: String) -> String:
	return TranslationServer.translate(text) if text != "" else text


## Translates and formats in one go:  Loc.f("Level %d", [3]).
static func f(text: String, args: Array) -> String:
	return t(text) % args


## Translates a text paragraph by paragraph (split at blank lines), so long help texts stay manageable.
static func paras(text: String) -> String:
	var out: PackedStringArray = []
	for part in text.split("\n\n"):
		out.append(t(part))
	return "\n\n".join(out)


static func resolve(setting: String) -> String:
	if setting != "auto" and setting in LANGUAGES:
		return setting
	var system := OS.get_locale_language()
	return system if system in LANGUAGES else "en"


static func apply(setting: String) -> void:
	TranslationServer.set_locale(resolve(setting))


static func current() -> String:
	return TranslationServer.get_locale().substr(0, 2)
