class_name ErrorLogger
extends Logger
## Hands script and engine errors to the crash log. May be called from any thread. Release builds report few
## script errors, so engine errors are kept as well.

var crash_log: CrashLog
var _busy := false


func _init(target: CrashLog) -> void:
	crash_log = target


func _log_error(
	function: String,
	file: String,
	line: int,
	code: String,
	rationale: String,
	_editor_notify: bool,
	error_type: int,
	_script_backtraces: Array[ScriptBacktrace]
) -> void:
	# an error while logging must not log itself again
	if error_type not in [ERROR_TYPE_SCRIPT, ERROR_TYPE_ERROR] or _busy:
		return
	_busy = true
	crash_log.add(file, line, function, rationale if rationale != "" else code)
	_busy = false
