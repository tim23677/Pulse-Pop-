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
var _sending := false
var _mutex := Mutex.new()


func _init(path: String = PATH) -> void:
	_path = path
	if FileAccess.file_exists(path):
		var source := FileAccess.open(path, FileAccess.READ)
		if source == null or source.get_length() > 131072:
			return
		var parser := JSON.new()
		if parser.parse(source.get_as_text()) != OK or not parser.data is Array:
			return
		for e in parser.data:
			if not e is Dictionary or not e.get("message") is String:
				continue
			if not e.get("file") is String or not e.get("function") is String:
				continue
			if typeof(e.get("count")) not in [TYPE_INT, TYPE_FLOAT]:
				continue
			if typeof(e.get("line")) not in [TYPE_INT, TYPE_FLOAT]:
				continue
			_entries.append({
				"file": _source(e.file), "function": clean(e.function).left(80),
				"message": clean(e.message), "line": clampi(int(e.line), 0, 1000000), "count": clampi(int(e.count), 1, 1000000)
			})
		_entries = _entries.slice(-MAX_ENTRIES)


static func _source(file: String) -> String:
	if file.begins_with("res://") and file == file.simplify_path() and "?" not in file:
		return file.left(MAX_TEXT)
	return clean(file)


static func clean(message: String) -> String:
	var text := RegEx.create_from_string("'[^']*'|\"[^\"]*\"").sub(message, "'?'", true)
	text = RegEx.create_from_string("(user://|/|[A-Za-z]:\\\\)\\S*").sub(text.replace("res://", "res:"), "?", true)
	return text.left(MAX_TEXT)


func add(file: String, line: int, function: String, message: String) -> void:
	_mutex.lock()
	line = clampi(line, 0, 1000000)
	var entry := {
		"file": _source(file), "line": line, "function": clean(function).left(80), "message": clean(message), "count": 1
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
	if not Consent.crash_allowed(settings) or not sender.is_valid():
		return false
	_mutex.lock()
	if _sending or _entries.is_empty():
		_mutex.unlock()
		return false
	_sending = true
	# Keep identities so a clear or eviction during upload cannot remove a new occurrence.
	var original := _entries.duplicate()
	var batch := _entries.duplicate(true)
	_mutex.unlock()
	@warning_ignore("redundant_await")
	var sent := bool(await sender.call(batch.duplicate(true)))
	_mutex.lock()
	if sent:
		for i in original.size():
			for j in _entries.size():
				if is_same(original[i], _entries[j]):
					_entries[j].count -= batch[i].count
					if _entries[j].count <= 0:
						_entries.remove_at(j)
					break
		_write()
	_sending = false
	_mutex.unlock()
	return sent


func _write() -> void:
	var f := FileAccess.open(_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_entries))
