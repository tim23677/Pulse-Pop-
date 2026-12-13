class_name Analytics
extends RefCounted
## Privacy-friendly event buffer. Nothing is recorded without explicit consent, only allow-listed event names with
## allow-listed numeric or short string properties are accepted, and there is no user id, device id or free text.
## Events wait in a bounded offline buffer until a sender (an HTTP endpoint the publisher configures) takes them.
## No endpoint is configured in this repository, so by default nothing ever leaves the device.

const ALLOWED := {
	"round_end": ["mode", "score", "pulses", "chain", "duration_s"],
	"tutorial_done": ["skipped"],
	"challenge_end": ["level", "won", "stars"],
	"special_used": ["kind"],
}
const MAX_BUFFER := 200

var consent := false
var buffer: Array = []


func track(event: String, props: Dictionary = {}) -> bool:
	if not consent or not ALLOWED.has(event):
		return false
	var clean := {}
	for k in props:
		if not ALLOWED[event].has(k):
			continue
		var v: Variant = props[k]
		if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_BOOL:
			clean[k] = v
		elif typeof(v) == TYPE_STRING and String(v).length() <= 24:
			clean[k] = v
	buffer.append({"e": event, "p": clean, "t": int(Time.get_unix_time_from_system())})
	if buffer.size() > MAX_BUFFER:
		buffer.pop_front()
	return true


func set_consent(value: bool) -> void:
	consent = value
	if not value:
		buffer.clear()


## sender: Callable(events: Array) -> bool. Events are removed from the buffer only if it returns true.
func flush(sender: Callable) -> bool:
	if not consent or buffer.is_empty() or not sender.is_valid():
		return false
	var batch := buffer.duplicate(true)
	if bool(sender.call(batch)):
		buffer = buffer.slice(batch.size())
		return true
	return false
