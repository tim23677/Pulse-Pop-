class_name CrashLog
extends RefCounted
## Script and engine errors of this device, kept in a small local file. They leave the device only with consent (and an age of
## 16 or more). Messages are stripped of quoted values and file paths outside the game. Hard crashes are not
## seen here; the store consoles report those.

const PATH := "user://crash_log.json"
const MAX_ENTRIES := 20
const MAX_TEXT := 200

var _path: String
var _entries: Array = []
var _mutex := Mutex.new()


func _init(path: String = PATH) -> void:
	_path = path
	if FileAccess.file_exists(path):
		var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if stored is Array:
			_entries = stored.filter(func(e: Variant) -> bool: return e is Dictionary and e.has("message"))


static func clean(message: String) -> String:
	var text := RegEx.create_from_string("'[^']*'|\"[^\"]*\"").sub(message, "'?'", true)
	text = RegEx.create_from_string("(user://|/|[A-Za-z]:\\\\)\\S*").sub(text.replace("res://", "res:"), "?", true)
	return text.left(MAX_TEXT)


func add(file: String, line: int, function: String, message: String) -> void:
	_mutex.lock()
	var entry := {
		"file": file.left(MAX_TEXT), "line": line, "function": function.left(80), "message": clean(message), "count": 1
	}
	var known := false
	for e in _entries:
		if e["file"] == entry["file"] and int(e["line"]) == line and e["message"] == entry["message"]:
			e["count"] = mini(int(e["count"]) + 1, 1000000)
			known = true
			break
	if not known:
		_entries.append(entry)
		if _entries.size() > MAX_ENTRIES:
			_entries.pop_front()
	_write()
	_mutex.unlock()


func entries() -> Array:
	_mutex.lock()
	var copy := _entries.duplicate(true)
	_mutex.unlock()
	for e in copy:
		e["count"] = int(e["count"])
		e["line"] = int(e["line"])
	return copy


func clear() -> void:
	_mutex.lock()
	_entries = []
	_write()
	_mutex.unlock()


## sender: Callable(entries: Array) -> bool. Entries are removed only if it returns true.
func flush(settings: Dictionary, sender: Callable) -> bool:
	if not Consent.crash_allowed(settings) or _entries.is_empty() or not sender.is_valid():
		return false
	var batch := entries()
	@warning_ignore("redundant_await")
	if not bool(await sender.call(batch)):
		return false
	clear()
	return true


func _write() -> void:
	var f := FileAccess.open(_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_entries))
