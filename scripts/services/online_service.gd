class_name OnlineService
extends RefCounted
## Optional cloud features. Everything is off until a project URL and the public (anon) key are configured by the
## person who runs the backend (user://online_config.json). No key or URL is stored in this repository.
## All calls go through a Transport so that tests can use a mock. Request methods are coroutines: call them with
## await. Tokens are never logged and never written to the save file; the refresh token lives in its own file.

## Sign-in state or the running operation changed.
signal changed
## A token renewal finished; other requests waiting for it receive the same answer.
signal refresh_done(result: Dictionary)

const CONFIG_PATH := "user://online_config.json"
const SESSION_PATH := "user://online_session.json"
## An access token is renewed this long before it runs out.
const REFRESH_MARGIN_SECONDS := 60
## Parts of the save that belong to this device and are never uploaded or taken from the cloud.
const LOCAL_ONLY_KEYS := ["settings", "resume", "daily_run", "entitlements"]
## Limits of the submit-score function (backend/supabase/functions/_shared/verify.ts).
const MAX_LOG_ENTRIES := 2000
const MAX_SEED := 2147483646
const MAX_SUBMIT_SCORE := 1000000000
const LOOPBACK_HOSTS := ["localhost", "127.0.0.1", "[::1]"]
## Error codes of submit-score that are passed on to the caller. Anything else counts as "rejected".
const SUBMIT_ERRORS := [
	"not_authenticated",
	"rate_limited",
	"duplicate_run",
	"already_submitted",
	"wrong_day",
	"wrong_rules_version",
	"log_too_large",
	"unknown_seed",
	"score_mismatch",
	"run_not_finished",
	"server_error",
]
## The client gives a fetched seed back a little before the server would drop it (24 hours).
const SEED_LIFE_SECONDS := 23 * 3600
## Markers in an auth error answer which mean that the stored refresh token will never work again.
const DEAD_SESSION_MARKERS := [
	"invalid_grant",
	"refresh_token_",
	"session_not_found",
	"session_expired",
	"user_not_found",
	"user_banned"
]


class Transport:
	extends RefCounted

	## Returns {"status": int, "body": Variant}. status 0 means no usable answer; "error" may name the cause
	## ("offline", "timeout", "too_large", "insecure_url"). Implementations may be coroutines.
	func request(_method: String, _url: String, _headers: Dictionary, _body: Variant) -> Dictionary:
		return {"status": 0, "body": null}


class HttpTransport:
	extends Transport
	## Real HTTPS transport on HTTPRequest. Redirects are not followed, so credentials cannot be forwarded to
	## another host. Certificates are verified by the engine's default TLS options.

	const METHODS := {
		"GET": HTTPClient.METHOD_GET,
		"POST": HTTPClient.METHOD_POST,
		"PUT": HTTPClient.METHOD_PUT,
		"PATCH": HTTPClient.METHOD_PATCH,
		"DELETE": HTTPClient.METHOD_DELETE,
	}

	var timeout_seconds := 10.0
	var max_body_bytes := 1024 * 1024

	func request(method: String, url: String, headers: Dictionary, body: Variant) -> Dictionary:
		if not OnlineService.is_allowed_url(url) or not METHODS.has(method):
			return {"status": 0, "body": null, "error": "insecure_url"}
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null:
			return {"status": 0, "body": null, "error": "offline"}
		var node := HTTPRequest.new()
		node.timeout = timeout_seconds
		node.body_size_limit = max_body_bytes
		node.max_redirects = 0
		node.accept_gzip = false
		node.process_mode = Node.PROCESS_MODE_ALWAYS
		# deferred: the root may be busy while a screen is being built
		tree.root.add_child.call_deferred(node)
		while not node.is_inside_tree():
			await tree.process_frame
		var lines := PackedStringArray()
		for key in headers:
			lines.append("%s: %s" % [key, headers[key]])
		var text := "" if body == null else JSON.stringify(body)
		if node.request(url, lines, METHODS[method], text) != OK:
			node.queue_free()
			return {"status": 0, "body": null, "error": "offline"}
		var done: Array = await node.request_completed
		node.queue_free()
		return _answer(done[0], done[1], done[3])

	static func _answer(result: int, status: int, raw: PackedByteArray) -> Dictionary:
		match result:
			HTTPRequest.RESULT_SUCCESS:
				pass
			HTTPRequest.RESULT_TIMEOUT:
				return {"status": 0, "body": null, "error": "timeout"}
			HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED:
				return {"status": 0, "body": null, "error": "too_large"}
			HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED:
				return {"status": status, "body": null}
			_:
				return {"status": 0, "body": null, "error": "offline"}
		var parsed: Variant = null
		if not raw.is_empty():
			var json := JSON.new()
			if json.parse(raw.get_string_from_utf8()) == OK:
				parsed = json.data
		return {"status": status, "body": parsed}


static var _shared: OnlineService

var transport: Transport = Transport.new()
var base_url := ""
var anon_key := ""
var session_path := SESSION_PATH
var access_token := ""
var refresh_token := ""
## Unix time at which the access token runs out, 0 if unknown.
var expires_at := 0
## Cloud save revision this device last stored locally.
var save_revision := 0
## Seeds fetched for the next ranked round, per mode: {"seed": int, "at": unix time}.
var seeds := {}
var _fetching := {}
## True while a sign-in, sync, submission, sign-out or deletion is running. A second one is refused.
var busy := false
var _refreshing := false


## The one instance the game uses, with the real transport. It makes no request by itself.
static func shared() -> OnlineService:
	if _shared == null:
		_shared = OnlineService.new()
		_shared.transport = HttpTransport.new()
		if _shared.load_config():
			_shared.load_session()
	return _shared


## https only; plain http is accepted for this machine alone, for local test servers.
static func is_allowed_url(url: String) -> bool:
	var rx := RegEx.create_from_string(
		"^(https?)://(\\[[0-9A-Fa-f:]+\\]|[A-Za-z0-9.-]+)(:[0-9]{1,5})?([/?][^\\s#\\\\]*)?$"
	)
	var m := rx.search(url)
	if m == null:
		return false
	return m.get_string(1) == "https" or m.get_string(2) in LOOPBACK_HOSTS


## Refuses keys that must never be on a player's device: Supabase secret keys and JWT keys of any other role
## than "anon".
static func is_public_key(key: String) -> bool:
	if key == "" or key.begins_with("sb_secret_") or not _is_header_safe(key):
		return false
	var parts := key.split(".")
	if parts.size() != 3:
		return true
	var b64 := parts[1].replace("-", "+").replace("_", "/")
	while b64.length() % 4 != 0:
		b64 += "="
	var claims: Variant = JSON.parse_string(Marshalls.base64_to_utf8(b64))
	return claims is Dictionary and str(claims.get("role", "")) == "anon"


static func _is_header_safe(value: String) -> bool:
	return RegEx.create_from_string("\\s").search(value) == null


func configured() -> bool:
	return base_url != "" and anon_key != ""


func load_config(path: String = CONFIG_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (
		parsed is Dictionary and parsed.get("url") is String and parsed.get("anon_key") is String
	):
		return false
	var url := String(parsed["url"]).strip_edges().rstrip("/")
	var key := String(parsed["anon_key"]).strip_edges()
	if not is_allowed_url(url) or url.contains("?") or not is_public_key(key):
		return false
	base_url = url
	anon_key = key
	return true


# ---- session -------------------------------------------------------------------------------------------


func signed_in() -> bool:
	return refresh_token != "" or access_token != ""


## Restores the refresh token. A session made for another server URL is ignored, so that a changed
## configuration never sends the token somewhere else.
func load_session() -> bool:
	if not FileAccess.file_exists(session_path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(session_path))
	if not (
		parsed is Dictionary
		and parsed.get("url") is String
		and parsed.get("refresh_token") is String
	):
		return false
	if String(parsed["url"]) != base_url or not _is_header_safe(parsed["refresh_token"]):
		return false
	refresh_token = parsed["refresh_token"]
	var rev: Variant = parsed.get("save_revision", 0)
	save_revision = maxi(0, int(rev)) if _is_number(rev) else 0
	seeds = {}
	var stored: Variant = parsed.get("seeds", {})
	if stored is Dictionary:
		for mode in stored:
			var entry: Variant = stored[mode]
			if entry is Dictionary and _is_number(entry.get("seed")) and _is_number(entry.get("at")):
				seeds[mode] = {"seed": int(entry["seed"]), "at": int(entry["at"])}
	return signed_in()


func _store_session() -> void:
	if refresh_token == "":
		return
	var tmp := session_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Pulse Pop: the online session could not be stored")
		return
	f.store_string(
		JSON.stringify(
			{
				"url": base_url,
				"refresh_token": refresh_token,
				"save_revision": save_revision,
				"seeds": seeds
			}
		)
	)
	f.close()
	DirAccess.rename_absolute(tmp, session_path)


func clear_session() -> void:
	access_token = ""
	refresh_token = ""
	expires_at = 0
	save_revision = 0
	seeds = {}
	for p in [session_path, session_path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	changed.emit()


## Call after the data returned by sync() has been written to disk.
func remember_revision(revision: int) -> void:
	save_revision = revision
	_store_session()


func _accept_session(body: Variant) -> bool:
	if not (
		body is Dictionary
		and body.get("access_token") is String
		and body.get("refresh_token") is String
	):
		return false
	var access: String = body["access_token"]
	var refresh: String = body["refresh_token"]
	if access == "" or refresh == "" or not _is_header_safe(access) or not _is_header_safe(refresh):
		return false
	access_token = access
	refresh_token = refresh
	var life: Variant = body.get("expires_in", 0)
	expires_at = _now() + int(life) if _is_number(life) and int(life) > 0 else 0
	_store_session()
	return true


static func _now() -> int:
	return int(Time.get_unix_time_from_system())


static func _is_number(v: Variant) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(v))


# ---- requests ------------------------------------------------------------------------------------------


func _headers(token: String = "") -> Dictionary:
	var h := {"apikey": anon_key, "Content-Type": "application/json"}
	h["Authorization"] = "Bearer " + (token if token != "" else anon_key)
	return h


func _send(method: String, path: String, body: Variant, token: String = "") -> Dictionary:
	return await transport.request(method, base_url + path, _headers(token), body)


static func _reason(r: Dictionary) -> String:
	var status := int(r["status"])
	if status <= 0:
		return String(r.get("error", "offline"))
	if status == 429:
		return "rate_limited"
	if status >= 500:
		return "server_error"
	return "rejected"


## Only one renewal runs at a time: the server rotates the refresh token, so a second request with the old one
## would fail and could end the session.
func refresh_session() -> Dictionary:
	if _refreshing:
		return await refresh_done
	_refreshing = true
	var result: Dictionary = await _renew()
	_refreshing = false
	refresh_done.emit(result)
	return result


func _renew() -> Dictionary:
	if not configured() or refresh_token == "":
		return {"ok": false, "reason": "not_signed_in"}
	var r: Dictionary = await _send(
		"POST", "/auth/v1/token?grant_type=refresh_token", {"refresh_token": refresh_token}
	)
	var status := int(r["status"])
	if status == 200 and _accept_session(r["body"]):
		return {"ok": true}
	if status in [400, 401, 403]:
		var text := str(r["body"])
		for marker in DEAD_SESSION_MARKERS:
			if marker in text:
				clear_session()
				return {"ok": false, "reason": "session_expired"}
	return {"ok": false, "reason": _reason(r)}


## A request in the player's name. Renews the token when it has run out, and once more after a 401 (which the
## server answers before doing anything, so the repeat cannot write twice). A session problem is returned as
## {"status": -1, "error": reason}.
func _send_signed(method: String, path: String, body: Variant) -> Dictionary:
	var stale := (
		access_token == "" or (expires_at > 0 and _now() >= expires_at - REFRESH_MARGIN_SECONDS)
	)
	if stale and refresh_token != "":
		var fresh: Dictionary = await refresh_session()
		if not fresh["ok"]:
			return {"status": -1, "body": null, "error": fresh["reason"]}
	if access_token == "":
		return {"status": -1, "body": null, "error": "not_signed_in"}
	var r: Dictionary = await _send(method, path, body, access_token)
	if int(r["status"]) == 401 and refresh_token != "":
		var renewed: Dictionary = await refresh_session()
		if not renewed["ok"]:
			return {"status": -1, "body": null, "error": renewed["reason"]}
		r = await _send(method, path, body, access_token)
	return r


func _begin() -> void:
	busy = true
	changed.emit()


func _end(result: Dictionary) -> Dictionary:
	busy = false
	changed.emit()
	return result


# ---- account -------------------------------------------------------------------------------------------


## Guest play needs no account. Signing in is only needed for cloud save and score submission.
## With a stored session nothing is sent: a second guest account would orphan the first one.
func sign_in_anonymously() -> Dictionary:
	if not configured():
		return {"ok": false, "reason": "not_configured"}
	if busy:
		return {"ok": false, "reason": "busy"}
	if signed_in():
		return {"ok": true}
	_begin()
	var r: Dictionary = await _send("POST", "/auth/v1/signup", {})
	if int(r["status"]) == 200 and _accept_session(r["body"]):
		return _end({"ok": true})
	return _end({"ok": false, "reason": _reason(r)})


## Always forgets the session on this device. "server_reached" tells whether the server confirmed it.
## For a guest account this is final: nothing can sign in to it again.
func sign_out() -> Dictionary:
	if busy:
		return {"ok": false, "reason": "busy"}
	_begin()
	var reached := false
	if configured() and signed_in():
		var r: Dictionary = await _send_signed("POST", "/auth/v1/logout?scope=local", {})
		reached = int(r["status"]) in [200, 204]
	clear_session()
	return _end({"ok": true, "server_reached": reached})


## Deletes the account and, through the database cascade, its cloud save and scores. The local save stays.
func delete_account() -> Dictionary:
	if not configured() or not signed_in():
		return {"ok": false, "reason": "not_signed_in"}
	if busy:
		return {"ok": false, "reason": "busy"}
	_begin()
	var r: Dictionary = await _send_signed("POST", "/rest/v1/rpc/delete_my_account", {})
	if int(r["status"]) in [200, 204]:
		clear_session()
		return _end({"ok": true})
	return _end({"ok": false, "reason": _reason(r)})


# ---- display name and account recovery ------------------------------------------------------------------


## Mirrors the database constraint of migration 0003.
static func is_valid_display_name(name: String) -> bool:
	var rx := RegEx.create_from_string("^[\\p{L}\\p{N}_.-][\\p{L}\\p{N} _.-]{0,18}[\\p{L}\\p{N}_.-]$")
	return rx.search(name) != null


static func is_valid_email(email: String) -> bool:
	return email.length() <= 254 and RegEx.create_from_string("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$").search(email) != null


static func is_valid_code(code: String) -> bool:
	return RegEx.create_from_string("^[0-9]{6,10}$").search(code) != null


## Flags another player's name for the publisher to review. `public_id` is the "player" field of a
## leaderboard row.
func report_player(public_id: String) -> Dictionary:
	if public_id.length() != 36 or public_id.replace("-", "").hex_decode().size() != 16:
		return {"ok": false, "reason": "rejected"}
	return await _account_call("POST", "/rest/v1/rpc/report_player", {"p_public_id": public_id})


func set_display_name(name: String) -> Dictionary:
	if not is_valid_display_name(name):
		return {"ok": false, "reason": "invalid_name"}
	return await _account_call("POST", "/rest/v1/rpc/set_display_name", {"new_name": name})


## Step 1 of securing a guest account: the server mails a code to the address.
func link_email(email: String) -> Dictionary:
	if not is_valid_email(email):
		return {"ok": false, "reason": "invalid_email"}
	return await _account_call("PUT", "/auth/v1/user", {"email": email})


## Step 2: the code proves the address belongs to the player.
func confirm_email(email: String, code: String) -> Dictionary:
	if not is_valid_email(email) or not is_valid_code(code):
		return {"ok": false, "reason": "invalid_code"}
	if not signed_in():
		return {"ok": false, "reason": "not_signed_in"}
	if busy:
		return {"ok": false, "reason": "busy"}
	_begin()
	var body := {"type": "email_change", "email": email, "token": code}
	var r: Dictionary = await _send_signed("POST", "/auth/v1/verify", body)
	if int(r["status"]) == 200:
		_accept_session(r["body"])
		return _end({"ok": true})
	return _end({"ok": false, "reason": _code_reason(r)})


## New device, step 1: mail a sign-in code to an address that already has an account.
func request_recovery(email: String) -> Dictionary:
	if not configured():
		return {"ok": false, "reason": "not_configured"}
	if not is_valid_email(email):
		return {"ok": false, "reason": "invalid_email"}
	if signed_in():
		return {"ok": false, "reason": "already_signed_in"}
	if busy:
		return {"ok": false, "reason": "busy"}
	_begin()
	var r: Dictionary = await _send("POST", "/auth/v1/otp", {"email": email, "create_user": false})
	var status := int(r["status"])
	# an unknown address gets the same answer as a known one, so accounts cannot be probed
	if status in [200, 204, 422]:
		return _end({"ok": true})
	return _end({"ok": false, "reason": _reason(r)})


## New device, step 2.
func recover_account(email: String, code: String) -> Dictionary:
	if not configured():
		return {"ok": false, "reason": "not_configured"}
	if not is_valid_email(email) or not is_valid_code(code):
		return {"ok": false, "reason": "invalid_code"}
	if signed_in():
		return {"ok": false, "reason": "already_signed_in"}
	if busy:
		return {"ok": false, "reason": "busy"}
	_begin()
	var r: Dictionary = await _send("POST", "/auth/v1/verify", {"type": "email", "email": email, "token": code})
	if int(r["status"]) == 200 and _accept_session(r["body"]):
		return _end({"ok": true})
	return _end({"ok": false, "reason": _code_reason(r)})


static func _code_reason(r: Dictionary) -> String:
	return "invalid_code" if int(r["status"]) in [400, 401, 403, 422] else _reason(r)


func _account_call(method: String, path: String, body: Dictionary) -> Dictionary:
	if not configured() or not signed_in():
		return {"ok": false, "reason": "not_signed_in"}
	if busy:
		return {"ok": false, "reason": "busy"}
	_begin()
	var r: Dictionary = await _send_signed(method, path, body)
	if int(r["status"]) in [200, 204]:
		return _end({"ok": true})
	if "email_exists" in str(r["body"]):
		return _end({"ok": false, "reason": "email_taken"})
	if "invalid_name" in str(r["body"]):
		return _end({"ok": false, "reason": "invalid_name"})
	return _end({"ok": false, "reason": _reason(r)})


# ---- cloud save ----------------------------------------------------------------------------------------


static func cloud_payload(data: Dictionary) -> Dictionary:
	var out := data.duplicate(true)
	for key in LOCAL_ONLY_KEYS:
		out.erase(key)
	return out


func download_save() -> Dictionary:
	if not configured() or not signed_in():
		return {"ok": false, "reason": "not_signed_in"}
	var r: Dictionary = await _send_signed("GET", "/rest/v1/saves?select=revision,payload", null)
	if int(r["status"]) != 200 or not (r["body"] is Array):
		return {"ok": false, "reason": _reason(r)}
	var rows: Array = r["body"]
	if rows.is_empty():
		return {"ok": true, "revision": 0, "payload": {}}
	var row: Variant = rows[0]
	if not (
		row is Dictionary and _is_number(row.get("revision")) and row.get("payload") is Dictionary
	):
		return {"ok": false, "reason": "rejected"}
	return {"ok": true, "revision": int(row["revision"]), "payload": row["payload"]}


func upload_save(data: Dictionary, expected_revision: int) -> Dictionary:
	if not configured() or not signed_in():
		return {"ok": false, "reason": "not_signed_in"}
	var body := {
		"expected_revision": expected_revision,
		"version": int(data["version"]),
		"data": cloud_payload(data)
	}
	var r: Dictionary = await _send_signed("POST", "/rest/v1/rpc/save_cloud", body)
	if int(r["status"]) == 200 and _is_number(r["body"]):
		return {"ok": true, "revision": int(r["body"])}
	if "revision_conflict" in str(r["body"]):
		return {"ok": false, "reason": "conflict"}
	return {"ok": false, "reason": _reason(r)}


## Full sync: download, merge, upload. A cloud save is always merged in, never just overwritten, so that a
## damaged or reset local file cannot destroy it. Settings, unfinished rounds and purchases stay local.
## Returns {"ok", "data", "revision", "merged"}; on failure `data` is the unchanged local save. "merged" is true
## when another device had written since `known_revision`. The caller stores `data`, then calls
## remember_revision(revision), or uses apply_sync() which does both. If another device writes between
## download and upload, the whole exchange is repeated once.
func sync(local: Dictionary, known_revision: int = -1) -> Dictionary:
	var known := save_revision if known_revision < 0 else known_revision
	var failed := {"ok": false, "reason": "busy", "data": local, "revision": known, "merged": false}
	if busy:
		return failed
	_begin()
	var result: Dictionary = await _sync_once(local, known, failed)
	if not result["ok"] and result["reason"] == "conflict":
		result = await _sync_once(local, known, failed)
	return _end(result)


func _sync_once(local: Dictionary, known: int, failure: Dictionary) -> Dictionary:
	var failed := failure.duplicate()
	var remote: Dictionary = await download_save()
	if not remote["ok"]:
		failed["reason"] = remote["reason"]
		return failed
	var data := local
	var payload: Dictionary = remote["payload"]
	if not payload.is_empty():
		var version: Variant = payload.get("version", 1)
		if _is_number(version) and int(version) > SaveStore.FORMAT_VERSION:
			failed["reason"] = "newer_version"
			return failed
		var probe := SaveStore.default_data()
		SaveStore._merge_into(probe, payload)
		SaveStore._migrate(probe)
		SaveStore._sanitize(probe)
		data = SaveMerge.merge(local, probe)
		for key in LOCAL_ONLY_KEYS:
			if local.has(key):
				data[key] = local[key].duplicate(true)
	var up: Dictionary = await upload_save(data, int(remote["revision"]))
	if not up["ok"]:
		failed["reason"] = up["reason"]
		return failed
	var merged := not payload.is_empty() and int(remote["revision"]) != known
	return {"ok": true, "data": data, "revision": int(up["revision"]), "merged": merged}


## Writes a sync result into the save store. `before` is JSON.stringify of the data that was handed to sync().
## If the game changed the save in the meantime nothing is replaced (the next sync merges both).
func apply_sync(store: SaveStore, before: String, result: Dictionary) -> bool:
	if not result.get("ok", false) or store.read_only or JSON.stringify(store.data) != before:
		return false
	var previous := store.data
	store.data = result["data"]
	if not store.save():
		store.data = previous
		return false
	remember_revision(int(result["revision"]))
	store.changed.emit()
	return true


# ---- ranked seeds --------------------------------------------------------------------------------------


## Ranked rounds other than Daily are built from a seed the server hands out, so that it cannot be picked.
static func needs_seed(mode: String) -> bool:
	return mode in GameModes.RANKED and mode != "daily"


func _has_fresh_seed(mode: String) -> bool:
	return seeds.has(mode) and _now() - int(seeds[mode]["at"]) < SEED_LIFE_SECONDS


## Fetches the seed for the next round of the mode, unless one is in stock. Safe to call without awaiting.
func fetch_seed(mode: String) -> void:
	if not needs_seed(mode) or not configured() or not signed_in():
		return
	if _has_fresh_seed(mode) or _fetching.get(mode, false):
		return
	_fetching[mode] = true
	var r: Dictionary = await _send_signed(
		"POST", "/rest/v1/rpc/issue_ranked_seed", {"p_mode": mode}
	)
	_fetching[mode] = false
	var body: Variant = r["body"]
	if int(r["status"]) == 200 and body is Dictionary and _is_number(body.get("seed")):
		seeds[mode] = {"seed": int(body["seed"]), "at": _now()}
		_store_session()


## The stored seed for this mode, or -1. It is handed out once; without one the round stays off the leaderboard.
func take_seed(mode: String) -> int:
	if not signed_in() or not _has_fresh_seed(mode):
		return -1
	var value := int(seeds[mode]["seed"])
	seeds.erase(mode)
	_store_session()
	return value


# ---- scores --------------------------------------------------------------------------------------------


## Whether a finished run of this mode can appear on a public board. Time Attack cannot: a tap log does not
## prove the clock, so the server stores such runs unverified.
static func offers_submission(mode: String) -> bool:
	return mode in GameModes.RANKED and not GameModes.uses_clock(mode)


static func new_run_nonce() -> String:
	var b := Crypto.new().generate_random_bytes(16)
	b[6] = (b[6] & 0x0f) | 0x40
	b[8] = (b[8] & 0x3f) | 0x80
	var h := b.hex_encode()
	return "-".join(
		[h.substr(0, 8), h.substr(8, 4), h.substr(12, 4), h.substr(16, 4), h.substr(20, 12)]
	)


## Snapshot of a finished round for submit_score(). Keep the dictionary for retries: the same run_nonce makes a
## repeat harmless. `day` is the UTC day of the board for Daily Pulse.
static func ranked_run(mode: String, game: PulseGame, day: int = 0) -> Dictionary:
	var run := {
		"mode": mode,
		"rules_version": PulseGame.RULES_VERSION,
		"run_nonce": new_run_nonce(),
		"score": game.score,
		"tap_log": game.tap_log.duplicate(),
	}
	if mode == "daily":
		run["day"] = day
	else:
		run["seed"] = game.initial_seed
	return run


## The exact request body submit-score accepts, or {} if the server would refuse the run as malformed.
static func build_submission(run: Dictionary) -> Dictionary:
	var mode := str(run.get("mode", ""))
	var nonce := str(run.get("run_nonce", ""))
	var taps: Variant = run.get("tap_log")
	if not mode in GameModes.RANKED or nonce.length() != 36 or not (taps is Array):
		return {}
	if taps.is_empty() or taps.size() > MAX_LOG_ENTRIES:
		return {}
	var log: Array = []
	for t in taps:
		if not _is_whole(t, -1, PulseGame.CELLS - 1):
			return {}
		log.append(int(t))
	var score: Variant = run.get("score")
	if (
		not _is_whole(score, 0, MAX_SUBMIT_SCORE)
		or not _is_whole(run.get("rules_version"), 1, 100000)
	):
		return {}
	var body := {
		"mode": mode,
		"rules_version": int(run["rules_version"]),
		"run_nonce": nonce,
		"score": int(score),
		"tap_log": log,
	}
	var key := "day" if mode == "daily" else "seed"
	if not _is_whole(run.get(key), 0, 1000000 if mode == "daily" else MAX_SEED):
		return {}
	body[key] = int(run[key])
	return body


static func _is_whole(v: Variant, lo: int, hi: int) -> bool:
	return _is_number(v) and float(v) == floorf(float(v)) and int(v) >= lo and int(v) <= hi


## Returns {"ok": true, "status": "recorded" | "not_improved", "verified": bool} or {"ok": false, "reason"}.
func submit_score(run: Dictionary) -> Dictionary:
	if not configured() or not signed_in():
		return {"ok": false, "reason": "not_signed_in"}
	if busy:
		return {"ok": false, "reason": "busy"}
	var body := build_submission(run)
	if body.is_empty():
		return {"ok": false, "reason": "invalid_run"}
	_begin()
	var r: Dictionary = await _send_signed("POST", "/functions/v1/submit-score", body)
	var answer: Dictionary = r["body"] if r["body"] is Dictionary else {}
	var status := str(answer.get("status", ""))
	if int(r["status"]) == 200 and status in ["recorded", "not_improved"]:
		var verified: Variant = answer.get("verified")
		return _end({"ok": true, "status": status, "verified": verified is bool and verified})
	var code := str(answer.get("error", ""))
	return _end({"ok": false, "reason": code if code in SUBMIT_ERRORS else _reason(r)})


## Anonymous: no account and no token, only the cleaned entries, the game version and the platform.
func send_crash_reports(entries: Array) -> bool:
	if not configured():
		return false
	var body := {
		"version": str(ProjectSettings.get_setting("application/config/version", "")),
		"platform": OS.get_name(),
		"reports": entries
	}
	var r: Dictionary = await _send("POST", "/functions/v1/crash-report", body)
	return int(r["status"]) == 200


## Public read, sent with the public key only. Each mode has its own table. Without a mode the daily board uses
## "daily", the other boards "classic".
func fetch_leaderboard(
	board: String, period_key: String, limit: int = 50, mode: String = ""
) -> Dictionary:
	var mode_id := mode if mode != "" else ("daily" if board == "daily" else "classic")
	if not configured():
		return {"ok": false, "reason": "not_configured", "rows": []}
	var path := (
		"/rest/v1/leaderboard?board=eq.%s&period_key=eq.%s&mode=eq.%s&order=score.desc&limit=%d"
		% [board.uri_encode(), period_key.uri_encode(), mode_id.uri_encode(), clampi(limit, 1, 100)]
	)
	var r: Dictionary = await _send("GET", path, null)
	if int(r["status"]) != 200 or not (r["body"] is Array):
		return {"ok": false, "reason": _reason(r), "rows": []}
	var rows: Array = []
	for row in r["body"]:
		if row is Dictionary and row.get("display_name") is String and _is_number(row.get("score")):
			rows.append(row)
	return {"ok": true, "rows": rows}
