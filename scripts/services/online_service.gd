class_name OnlineService
extends RefCounted
## Optional cloud features. Everything is off until a project URL and the public (anon) key are configured by the
## person who runs the backend (user://online_config.json). No key or URL is stored in this repository.
## All calls go through a Transport so tests can use a mock; the real HTTP transport is not covered by tests here.


class Transport:
	extends RefCounted

	## Returns {"status": int, "body": Variant}. status 0 means the network is unreachable.
	func request(_method: String, _url: String, _headers: Dictionary, _body: Variant) -> Dictionary:
		return {"status": 0, "body": null}


var transport: Transport = Transport.new()
var base_url := ""
var anon_key := ""
var access_token := ""


func configured() -> bool:
	return base_url != "" and anon_key != ""


func load_config(path: String = "user://online_config.json") -> bool:
	if not FileAccess.file_exists(path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary) or not parsed.has("url") or not parsed.has("anon_key"):
		return false
	base_url = String(parsed["url"]).rstrip("/")
	anon_key = String(parsed["anon_key"])
	return configured()


func _headers() -> Dictionary:
	var h := {"apikey": anon_key, "Content-Type": "application/json"}
	h["Authorization"] = "Bearer " + (access_token if access_token != "" else anon_key)
	return h


## Guest play needs no account. Signing in is only needed for cloud save and leaderboards.
func sign_in_anonymously() -> Dictionary:
	if not configured():
		return {"ok": false, "reason": "not_configured"}
	var r := transport.request("POST", base_url + "/auth/v1/signup", _headers(), {})
	if int(r["status"]) == 0:
		return {"ok": false, "reason": "offline"}
	if (
		int(r["status"]) != 200
		or not (r["body"] is Dictionary)
		or not r["body"].has("access_token")
	):
		return {"ok": false, "reason": "rejected"}
	access_token = String(r["body"]["access_token"])
	return {"ok": true}


func download_save() -> Dictionary:
	if not configured() or access_token == "":
		return {"ok": false, "reason": "not_signed_in"}
	var r := transport.request(
		"GET", base_url + "/rest/v1/saves?select=revision,payload", _headers(), null
	)
	if int(r["status"]) == 0:
		return {"ok": false, "reason": "offline"}
	if int(r["status"]) != 200 or not (r["body"] is Array):
		return {"ok": false, "reason": "rejected"}
	if r["body"].is_empty():
		return {"ok": true, "revision": 0, "payload": {}}
	return {
		"ok": true, "revision": int(r["body"][0]["revision"]), "payload": r["body"][0]["payload"]
	}


func upload_save(data: Dictionary, expected_revision: int) -> Dictionary:
	if not configured() or access_token == "":
		return {"ok": false, "reason": "not_signed_in"}
	var body := {
		"expected_revision": expected_revision, "version": int(data["version"]), "data": data
	}
	var r := transport.request("POST", base_url + "/rest/v1/rpc/save_cloud", _headers(), body)
	if int(r["status"]) == 0:
		return {"ok": false, "reason": "offline"}
	if int(r["status"]) == 200:
		return {"ok": true, "revision": int(r["body"])}
	if "revision_conflict" in str(r["body"]):
		return {"ok": false, "reason": "conflict"}
	return {"ok": false, "reason": "rejected"}


## Full sync: download, merge on conflict, upload. Local data is never replaced by an empty or invalid remote save.
## Returns {"ok", "data", "revision", "merged"}; on failure `data` is the unchanged local save.
func sync(local: Dictionary, known_revision: int) -> Dictionary:
	var remote := download_save()
	if not bool(remote["ok"]):
		return {
			"ok": false,
			"reason": remote["reason"],
			"data": local,
			"revision": known_revision,
			"merged": false
		}
	var merged := false
	var data := local
	if (
		int(remote["revision"]) != known_revision
		and not (remote["payload"] as Dictionary).is_empty()
	):
		var candidate: Dictionary = remote["payload"]
		var probe := SaveStore.default_data()
		SaveStore._merge_into(probe, candidate)
		SaveStore._migrate(probe)
		SaveStore._sanitize(probe)
		data = SaveMerge.merge(local, probe)
		merged = true
	var up := upload_save(data, int(remote["revision"]))
	if not bool(up["ok"]):
		return {
			"ok": false,
			"reason": up["reason"],
			"data": local,
			"revision": known_revision,
			"merged": false
		}
	return {"ok": true, "data": data, "revision": int(up["revision"]), "merged": merged}


## Each mode has its own table. Without a mode the daily board uses "daily", the other boards "classic".
func fetch_leaderboard(board: String, period_key: String, limit: int = 50, mode: String = "") -> Dictionary:
	var mode_id := mode if mode != "" else ("daily" if board == "daily" else "classic")
	if not configured():
		return {"ok": false, "reason": "not_configured", "rows": []}
	var url := (
		"%s/rest/v1/leaderboard?board=eq.%s&period_key=eq.%s&mode=eq.%s&order=score.desc&limit=%d"
		% [base_url, board.uri_encode(), period_key.uri_encode(), mode_id.uri_encode(), clampi(limit, 1, 100)]
	)
	var r := transport.request("GET", url, _headers(), null)
	if int(r["status"]) == 0:
		return {"ok": false, "reason": "offline", "rows": []}
	if int(r["status"]) != 200 or not (r["body"] is Array):
		return {"ok": false, "reason": "rejected", "rows": []}
	return {"ok": true, "rows": r["body"]}
