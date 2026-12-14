class_name DuelCode
extends RefCounted
## A duel as a short text: mode, seed, score to beat, rules version and a check sum. No server involved, so a code
## proves nothing about who reached the score; duel rounds therefore never count for records or leaderboards.

const PREFIX := "PP-"
## The clock mode depends on time, and the Daily already is the same board for everyone.
const MODES := ["classic", "endless", "survival"]
## Crockford base32: no I, L, O or U, so a code can be typed from a screen.
const ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const PAYLOAD_BYTES := 10
const CHECK_BYTES := 3


static func encode(mode: String, seed_value: int, target: int, rules: int = PulseGame.RULES_VERSION) -> String:
	var index := MODES.find(mode)
	if index < 0 or seed_value < 0 or seed_value > 0x7fffffff or target < 0:
		return ""
	var bytes := PackedByteArray()
	bytes.resize(PAYLOAD_BYTES)
	bytes[0] = index
	bytes[1] = rules
	bytes.encode_u32(2, seed_value)
	bytes.encode_u32(6, mini(target, PulseGame.MAX_SCORE))
	bytes.append_array(_check(bytes))
	var text := _to_base32(bytes)
	var groups: PackedStringArray = []
	for i in range(0, text.length(), 7):
		groups.append(text.substr(i, 7))
	return PREFIX + "-".join(groups)


## {"mode", "seed", "target"}, or {"error": "invalid" | "version"}. The code may sit inside a longer message.
static func decode(text: String) -> Dictionary:
	var found := RegEx.create_from_string("PP-[0-9A-Z]{7}-[0-9A-Z]{7}-[0-9A-Z]{7}").search(text.to_upper())
	if found == null:
		return {"error": "invalid"}
	var bytes := _from_base32(found.get_string().substr(PREFIX.length()).replace("-", ""))
	if bytes.size() != PAYLOAD_BYTES + CHECK_BYTES:
		return {"error": "invalid"}
	var payload := bytes.slice(0, PAYLOAD_BYTES)
	if bytes.slice(PAYLOAD_BYTES) != _check(payload) or payload[0] >= MODES.size():
		return {"error": "invalid"}
	if payload[1] != PulseGame.RULES_VERSION:
		return {"error": "version"}
	return {"mode": MODES[payload[0]], "seed": payload.decode_u32(2), "target": payload.decode_u32(6)}


static func _check(payload: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(payload)
	return context.finish().slice(0, CHECK_BYTES)


## 13 bytes are 104 bits, written as 21 characters of 5 bits (the last one holds one unused bit).
static func _to_base32(bytes: PackedByteArray) -> String:
	var out := ""
	var buffer := 0
	var bits := 0
	for b in bytes:
		buffer = (buffer << 8) | b
		bits += 8
		while bits >= 5:
			bits -= 5
			out += ALPHABET[(buffer >> bits) & 31]
		buffer &= (1 << bits) - 1
	if bits > 0:
		out += ALPHABET[(buffer << (5 - bits)) & 31]
	return out


static func _from_base32(text: String) -> PackedByteArray:
	var out := PackedByteArray()
	var buffer := 0
	var bits := 0
	for c in text:
		var value := ALPHABET.find(c)
		if value < 0:
			return PackedByteArray()
		buffer = (buffer << 5) | value
		bits += 5
		if bits >= 8:
			bits -= 8
			out.append((buffer >> bits) & 255)
		buffer &= (1 << bits) - 1
	# the unused bit must be zero, otherwise two texts would mean the same code
	return out if buffer == 0 else PackedByteArray()
