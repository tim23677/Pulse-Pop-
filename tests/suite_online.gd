class_name SuiteOnline
extends RefCounted
## Cloud save merge and the online service with a mock transport (no network).


class MockTransport:
	extends OnlineService.Transport
	var reachable := true
	var server_revision := 0
	var server_payload: Dictionary = {}
	var requests: Array = []

	func request(method: String, url: String, headers: Dictionary, body: Variant) -> Dictionary:
		requests.append({"method": method, "url": url, "headers": headers, "body": body})
		if not reachable:
			return {"status": 0, "body": null}
		if url.ends_with("/auth/v1/signup"):
			return {"status": 200, "body": {"access_token": "tok"}}
		if url.contains("/rest/v1/saves"):
			if server_revision == 0:
				return {"status": 200, "body": []}
			return {
				"status": 200, "body": [{"revision": server_revision, "payload": server_payload}]
			}
		if url.ends_with("/rpc/save_cloud"):
			if int(body["expected_revision"]) != server_revision:
				return {"status": 400, "body": {"message": "revision_conflict"}}
			server_revision += 1
			server_payload = body["data"]
			return {"status": 200, "body": server_revision}
		if url.contains("/rest/v1/leaderboard"):
			return {"status": 200, "body": [{"display_name": "A", "score": 10}]}
		return {"status": 404, "body": null}


func _svc(tr: MockTransport) -> OnlineService:
	var s := OnlineService.new()
	s.transport = tr
	s.base_url = "https://example.invalid"
	s.anon_key = "anon-test-value"
	return s


func run(t: Object) -> void:
	_merge(t)
	_service(t)


func _merge(t: Object) -> void:
	print("[save merge]")
	var a := SaveStore.default_data()
	var b := SaveStore.default_data()
	a["xp"] = 5000
	a["inventory"]["coins"] = 300
	a["highscores"]["classic"] = 100
	a["challenges"]["1"] = 1
	a["inventory"]["owned"]["frame_gold"] = true
	b["xp"] = 800
	b["inventory"]["coins"] = 900
	b["highscores"]["classic"] = 700
	b["challenges"]["1"] = 3
	b["challenges"]["2"] = 2
	b["achievements"]["first_pulse"] = true
	b["inventory"]["owned"]["rainbow"] = true
	var m := SaveMerge.merge(a, b)
	t.check(int(m["xp"]) == 5000, "the save with more xp is the base")
	t.check(int(m["inventory"]["coins"]) == 300, "coins are taken from the base only, never added")
	t.check(int(m["highscores"]["classic"]) == 700, "best highscore kept")
	t.check(
		int(m["challenges"]["1"]) == 3 and int(m["challenges"]["2"]) == 2,
		"best stars kept, other level added"
	)
	t.check(m["achievements"].has("first_pulse"), "achievements united")
	t.check(
		m["inventory"]["owned"].has("frame_gold") and m["inventory"]["owned"].has("rainbow"),
		"owned items united"
	)
	t.check(
		SaveMerge.merge(b, a)["xp"] == 5000, "merge result does not depend on the argument order"
	)
	t.check(int(a["highscores"]["classic"]) == 100, "inputs are not modified")


func _service(t: Object) -> void:
	print("[online service]")
	var tr := MockTransport.new()
	var s := _svc(tr)
	t.check(not OnlineService.new().configured(), "unconfigured service is disabled")
	t.check(
		OnlineService.new().sign_in_anonymously()["reason"] == "not_configured",
		"unconfigured sign-in refused without network call"
	)
	t.check(not bool(s.download_save()["ok"]), "no cloud access before sign-in")
	t.check(bool(s.sign_in_anonymously()["ok"]), "anonymous sign-in")
	var local := SaveStore.default_data()
	local["xp"] = 1000
	var r1 := s.sync(local, 0)
	t.check(
		bool(r1["ok"]) and int(r1["revision"]) == 1 and not bool(r1["merged"]), "first sync uploads"
	)
	# another device uploads, then this device syncs with a stale revision
	var other := SaveStore.default_data()
	other["xp"] = 3000
	other["achievements"]["first_pulse"] = true
	tr.server_payload = other
	tr.server_revision = 2
	var r2 := s.sync(local, 1)
	t.check(
		(
			bool(r2["ok"])
			and bool(r2["merged"])
			and int(r2["data"]["xp"]) == 3000
			and r2["data"]["achievements"].has("first_pulse")
		),
		"stale revision is merged, not overwritten"
	)
	t.check(int(r2["revision"]) == 3, "merged result uploaded with the new revision")
	tr.reachable = false
	var r3 := s.sync(local, 3)
	t.check(
		not bool(r3["ok"]) and r3["reason"] == "offline" and r3["data"] == local,
		"offline: local data untouched"
	)
	tr.reachable = true
	var up := s.upload_save(local, 99)
	t.check(
		not bool(up["ok"]) and up["reason"] == "conflict",
		"wrong expected revision reports conflict"
	)
	var lb := s.fetch_leaderboard("daily", "20600")
	t.check(bool(lb["ok"]) and lb["rows"].size() == 1, "leaderboard rows returned")
	t.check(String(tr.requests[-1]["url"]).contains("mode=eq.daily"), "daily board filters its mode")
	s.fetch_leaderboard("weekly", "3", 10, "endless")
	t.check(String(tr.requests[-1]["url"]).contains("mode=eq.endless"), "modes are not mixed")
	var leaked := false
	for req in tr.requests:
		if "service_role" in str(req["headers"]).to_lower():
			leaked = true
	t.check(not leaked, "no service role credential is ever sent by the client")
