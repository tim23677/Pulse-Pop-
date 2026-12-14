class_name SuiteOnline
extends RefCounted
## Cloud save merge and the online service with a mock transport (no network). run() finishes synchronously
## because the mock never suspends the caller for good. run_http() needs the node stub server and frames; it is
## started by tests/online_http_test.gd.

const SESSION := "user://test_online_session.json"
const CONFIG := "user://test_online_config.json"
const SAVE := "user://test_online_save.dat"
const URL := "https://example.invalid"


class MockTransport:
	extends OnlineService.Transport
	signal release
	var reachable := true
	var hold := false
	var server_revision := 0
	var server_payload: Dictionary = {}
	var requests: Array = []
	var issued := 0
	## Number of save_cloud calls that another device gets in ahead of.
	var conflicts := 0
	var next_seed := 500
	var valid_token := ""
	var refresh_reply: Dictionary = {}
	var delete_status := 204
	var submit_reply := {"status": 200, "body": {"status": "recorded", "verified": true}}

	func _session() -> Dictionary:
		issued += 1
		valid_token = "access-%d" % issued
		return {
			"status": 200,
			"body":
			{
				"access_token": valid_token,
				"refresh_token": "refresh-%d" % issued,
				"expires_in": 3600
			}
		}

	func request(method: String, url: String, headers: Dictionary, body: Variant) -> Dictionary:
		requests.append({"method": method, "url": url, "headers": headers, "body": body})
		if hold:
			await release
		if not reachable:
			return {"status": 0, "body": null}
		if url.ends_with("/auth/v1/signup"):
			return _session()
		if url.contains("/auth/v1/token"):
			return refresh_reply if not refresh_reply.is_empty() else _session()
		if url.contains("/rest/v1/leaderboard"):
			return {
				"status": 200,
				"body": [{"display_name": "A", "score": 10}, {"display_name": 5}, "junk"]
			}
		if url.ends_with("/auth/v1/otp"):
			return {"status": 200, "body": {}}
		if url.ends_with("/auth/v1/verify") and body["type"] == "email":
			return _session() if body["token"] == "123456" else {"status": 403, "body": {"message": "otp_expired"}}
		if headers["Authorization"] != "Bearer " + valid_token:
			return {"status": 401, "body": {"message": "bad jwt"}}
		if url.ends_with("/auth/v1/user"):
			return {"status": 200, "body": {}}
		if url.ends_with("/auth/v1/verify"):
			return _session() if body["token"] == "123456" else {"status": 403, "body": {"message": "otp_expired"}}
		if url.ends_with("/rpc/set_display_name"):
			return {"status": 200, "body": body["new_name"]}
		if url.contains("/auth/v1/logout"):
			return {"status": 204, "body": null}
		if url.ends_with("/rpc/delete_my_account"):
			return {"status": delete_status, "body": null}
		if url.ends_with("/rpc/report_player"):
			return {"status": 204, "body": null}
		if url.ends_with("/rpc/issue_ranked_seed"):
			next_seed += 1
			return {"status": 200, "body": {"seed": next_seed}}
		if url.ends_with("/functions/v1/submit-score"):
			return submit_reply
		if url.contains("/rest/v1/saves"):
			if server_revision == 0:
				return {"status": 200, "body": []}
			return {
				"status": 200, "body": [{"revision": server_revision, "payload": server_payload}]
			}
		if url.ends_with("/rpc/save_cloud"):
			if conflicts > 0:
				conflicts -= 1
				server_revision += 1
			if int(body["expected_revision"]) != server_revision:
				return {"status": 400, "body": {"message": "revision_conflict"}}
			server_revision += 1
			server_payload = body["data"]
			return {"status": 200, "body": server_revision}
		return {"status": 404, "body": null}


func _svc(tr: MockTransport) -> OnlineService:
	var s := OnlineService.new()
	s.transport = tr
	s.session_path = SESSION
	s.base_url = URL
	s.anon_key = "anon-test-value"
	return s


func _wipe() -> void:
	for p in [SESSION, SESSION + ".tmp", CONFIG, SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func run(t: Object) -> void:
	_wipe()
	_merge(t)
	_urls_and_config(t)
	await _service(t)
	await _session_tests(t)
	await _seed_tests(t)
	await _sync_tests(t)
	await _recovery_tests(t)
	await _account_tests(t)
	await _score_tests(t)
	_wipe()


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


func _jwt(role: String) -> String:
	var claims := Marshalls.utf8_to_base64(JSON.stringify({"role": role}))
	return "h." + claims.replace("+", "-").replace("/", "_").rstrip("=") + ".s"


func _write_config(url: String, key: String) -> void:
	var f := FileAccess.open(CONFIG, FileAccess.WRITE)
	f.store_string(JSON.stringify({"url": url, "anon_key": key}))
	f.close()


func _urls_and_config(t: Object) -> void:
	print("[online config]")
	for url in [
		"https://abc.supabase.co",
		"http://localhost:54321",
		"http://127.0.0.1:8000/x?y=1",
		"http://[::1]:9"
	]:
		t.check(OnlineService.is_allowed_url(url), "allowed url " + url)
	for url in [
		"http://abc.supabase.co",
		"http://127.0.0.1.example.com",
		"http://localhost.example.com",
		"http://localhost@example.com",
		"http://localhost:80@example.com",
		"ftp://localhost",
		"https://a b.com",
		"abc.supabase.co",
		""
	]:
		t.check(not OnlineService.is_allowed_url(url), "refused url '%s'" % url)
	t.check(OnlineService.is_public_key("sb_publishable_abc"), "publishable key accepted")
	t.check(OnlineService.is_public_key(_jwt("anon")), "anon jwt accepted")
	t.check(not OnlineService.is_public_key(_jwt("service_role")), "privileged jwt refused")
	t.check(not OnlineService.is_public_key("sb_secret_" + "abc"), "secret key refused")
	t.check(not OnlineService.is_public_key("a\r\nX-Evil: 1"), "key with line breaks refused")
	var s := OnlineService.new()
	t.check(
		not s.load_config("user://does_not_exist.json") and not s.configured(),
		"no file: not configured"
	)
	_write_config("http://abc.supabase.co", "k")
	t.check(not s.load_config(CONFIG) and not s.configured(), "plain http server: not configured")
	_write_config("https://abc.supabase.co", "sb_secret_" + "abc")
	t.check(
		not s.load_config(CONFIG) and not s.configured(), "secret key in the config: not configured"
	)
	_write_config("https://abc.supabase.co/", "sb_publishable_abc")
	t.check(s.load_config(CONFIG) and s.base_url == "https://abc.supabase.co", "valid config loads")


func _service(t: Object) -> void:
	print("[online service]")
	var tr := MockTransport.new()
	var s := _svc(tr)
	var off := OnlineService.new()
	off.transport = tr
	t.check(not off.configured(), "unconfigured service is disabled")
	var refused: Dictionary = await off.sign_in_anonymously()
	t.check(
		refused["reason"] == "not_configured" and tr.requests.is_empty(),
		"unconfigured: no network call"
	)
	var early: Dictionary = await s.download_save()
	t.check(not early["ok"] and tr.requests.is_empty(), "no cloud access before sign-in")
	var signed: Dictionary = await s.sign_in_anonymously()
	t.check(signed["ok"] and s.signed_in(), "anonymous sign-in")
	await s.sign_in_anonymously()
	t.check(tr.requests.size() == 1, "a signed-in player never gets a second guest account")
	var lb: Dictionary = await s.fetch_leaderboard("daily", "20600")
	t.check(lb["ok"] and lb["rows"].size() == 1, "malformed leaderboard rows are dropped")
	t.check(
		String(tr.requests[-1]["url"]).contains("mode=eq.daily"), "daily board filters its mode"
	)
	t.check(
		tr.requests[-1]["headers"]["Authorization"] == "Bearer anon-test-value",
		"leaderboard is read without the player's token"
	)
	await s.fetch_leaderboard("weekly", "3", 10, "endless")
	t.check(String(tr.requests[-1]["url"]).contains("mode=eq.endless"), "modes are not mixed")
	tr.reachable = false
	var lost: Dictionary = await s.fetch_leaderboard("daily", "20600")
	t.check(not lost["ok"] and lost["reason"] == "offline", "leaderboard offline")
	var real := OnlineService.HttpTransport.new()
	var plain: Dictionary = await real.request("GET", "http://example.invalid/", {}, null)
	t.check(plain["error"] == "insecure_url", "real transport refuses plain http")


func _session_tests(t: Object) -> void:
	print("[online session]")
	_wipe()
	var tr := MockTransport.new()
	var s := _svc(tr)
	await s.sign_in_anonymously()
	var stored := FileAccess.get_file_as_string(SESSION)
	t.check(
		stored.contains("refresh-1") and not stored.contains("access-1"),
		"only the refresh token is stored"
	)
	var again := _svc(tr)
	t.check(
		again.load_session() and again.refresh_token == "refresh-1",
		"session restored from its own file"
	)
	var elsewhere := _svc(tr)
	elsewhere.base_url = "https://other.invalid"
	t.check(
		not elsewhere.load_session() and not elsewhere.signed_in(),
		"token is not reused for another server"
	)
	var down: Dictionary = await again.download_save()
	t.check(
		down["ok"] and tr.requests[-2]["url"].contains("grant_type=refresh_token"),
		"token renewed after restart"
	)
	t.check(
		FileAccess.get_file_as_string(SESSION).contains("refresh-2"),
		"rotated refresh token is stored"
	)
	again.expires_at = 1
	var before := tr.requests.size()
	await again.download_save()
	t.check(
		tr.requests.size() == before + 2 and again.access_token == "access-3",
		"expired token is renewed first"
	)
	tr.valid_token = "revoked"
	var retried: Dictionary = await again.download_save()
	t.check(
		retried["ok"] and again.access_token == "access-4",
		"a 401 renews the token and repeats once"
	)
	again.expires_at = 1
	tr.reachable = false
	var off: Dictionary = await again.download_save()
	t.check(off["reason"] == "offline" and again.signed_in(), "offline renewal keeps the session")
	tr.reachable = true
	tr.refresh_reply = {"status": 401, "body": {"message": "Invalid API key"}}
	await again.download_save()
	t.check(again.signed_in(), "a refused api key does not throw the account away")
	tr.refresh_reply = {"status": 400, "body": {"error_code": "refresh_token_not_found"}}
	var dead: Dictionary = await again.download_save()
	t.check(
		dead["reason"] == "session_expired" and not again.signed_in(), "dead session is cleared"
	)
	t.check(not FileAccess.file_exists(SESSION), "dead session file removed")
	# two requests that both find the token expired share one renewal
	await again.sign_in_anonymously()
	again.expires_at = 1
	var seen := tr.requests.size()
	var answers: Array = []
	var ask := func() -> void: answers.append(await again.download_save())
	tr.refresh_reply = {}
	tr.hold = true
	ask.call()
	ask.call()
	tr.hold = false
	for i in 4:
		tr.release.emit()
	var renewals := tr.requests.slice(seen).filter(
		func(r: Dictionary) -> bool: return String(r["url"]).contains("grant_type=refresh_token")
	)
	t.check(renewals.size() == 1, "one renewal for two requests (%d sent)" % renewals.size())
	t.check(
		answers.size() == 2 and answers[0]["ok"] and answers[1]["ok"],
		"both requests succeed after the shared renewal"
	)


func _seed_tests(t: Object) -> void:
	print("[online seeds]")
	_wipe()
	var tr := MockTransport.new()
	var s := _svc(tr)
	await s.fetch_seed("classic")
	t.check(tr.requests.is_empty() and s.take_seed("classic") == -1, "signed out: no seed")
	await s.sign_in_anonymously()
	await s.fetch_seed("classic")
	await s.fetch_seed("classic")
	await s.fetch_seed("daily")
	await s.fetch_seed("zen")
	t.check(tr.requests.size() == 2, "one request, none while a seed is in stock or for unseeded modes")
	var later := _svc(tr)
	later.load_session()
	t.check(later.take_seed("classic") == 501, "the fetched seed survives a restart")
	t.check(later.take_seed("classic") == -1, "a seed is handed out once")
	var third := _svc(tr)
	third.load_session()
	t.check(third.take_seed("classic") == -1, "a used seed is not restored")
	await s.fetch_seed("survival")
	s.seeds["survival"]["at"] = 0
	t.check(s.take_seed("survival") == -1, "an old seed is not used")
	tr.reachable = false
	await s.fetch_seed("endless")
	t.check(s.take_seed("endless") == -1, "offline: no seed, the round stays local")
	tr.reachable = true
	var id := "123e4567-e89b-42d3-a456-426614174000"
	var sent: Dictionary = await s.report_player(id)
	t.check(sent["ok"] and tr.requests[-1]["body"] == {"p_public_id": id}, "report sent")
	var junk: Dictionary = await s.report_player("x")
	t.check(not junk["ok"], "a malformed id is not sent")


func _sync_tests(t: Object) -> void:
	print("[online sync]")
	_wipe()
	var tr := MockTransport.new()
	var s := _svc(tr)
	await s.sign_in_anonymously()
	var local := SaveStore.default_data()
	local["xp"] = 1000
	local["settings"]["language"] = "de"
	local["daily_run"] = {"mode": "daily"}
	local["entitlements"]["products"]["remove_ads"] = true
	var r1: Dictionary = await s.sync(local, 0)
	t.check(r1["ok"] and int(r1["revision"]) == 1 and not r1["merged"], "first sync uploads")
	var private := false
	for key in OnlineService.LOCAL_ONLY_KEYS:
		private = private or tr.server_payload.has(key)
	t.check(not private, "settings, unfinished rounds and purchases are not uploaded")
	# another device uploads, then this device syncs with a stale revision
	var other := SaveStore.default_data()
	other["xp"] = 3000
	other["achievements"]["first_pulse"] = true
	other["entitlements"]["products"]["season_pass"] = true
	tr.server_payload = other
	tr.server_revision = 2
	var r2: Dictionary = await s.sync(local, 1)
	t.check(
		(
			r2["ok"]
			and r2["merged"]
			and int(r2["data"]["xp"]) == 3000
			and r2["data"]["achievements"].has("first_pulse")
		),
		"stale revision is merged, not overwritten"
	)
	t.check(int(r2["revision"]) == 3, "merged result uploaded with the new revision")
	t.check(
		r2["data"]["settings"]["language"] == "de" and r2["data"]["daily_run"] == {"mode": "daily"},
		"a merge keeps this device's settings and unfinished daily round"
	)
	t.check(
		not r2["data"]["entitlements"]["products"].has("season_pass"),
		"a cloud save cannot grant a purchase"
	)
	var reset: Dictionary = await s.sync(SaveStore.default_data(), 3)
	t.check(
		int(reset["data"]["xp"]) == 3000,
		"a reset or damaged local save does not destroy the cloud save"
	)
	tr.server_payload = {"version": SaveStore.FORMAT_VERSION + 1, "xp": 9}
	var newer: Dictionary = await s.sync(local, 0)
	t.check(
		newer["reason"] == "newer_version" and tr.server_payload["xp"] == 9,
		"newer cloud save left alone"
	)
	tr.server_payload = other
	tr.reachable = false
	var r3: Dictionary = await s.sync(local, 3)
	t.check(
		not r3["ok"] and r3["reason"] == "offline" and r3["data"] == local,
		"offline: local data untouched"
	)
	tr.reachable = true
	tr.conflicts = 1
	var raced: Dictionary = await s.sync(local, s.save_revision)
	t.check(raced["ok"] and raced["merged"], "a conflict is retried once")
	tr.conflicts = 2
	raced = await s.sync(local, s.save_revision)
	t.check(not raced["ok"] and raced["reason"] == "conflict", "a second conflict is reported")
	tr.conflicts = 0
	var up: Dictionary = await s.upload_save(local, 99)
	t.check(not up["ok"] and up["reason"] == "conflict", "wrong expected revision reports conflict")
	var store := SaveStore.new()
	store.path = SAVE
	store.data = SaveStore.default_data()
	var before := JSON.stringify(store.data)
	var result: Dictionary = await s.sync(store.data.duplicate(true))
	t.check(
		s.apply_sync(store, before, result) and int(store.data["xp"]) == 3000, "sync result stored"
	)
	t.check(s.save_revision == int(result["revision"]), "revision remembered after storing")
	var restored := _svc(tr)
	restored.load_session()
	t.check(restored.save_revision == s.save_revision, "revision survives a restart")
	store.data["xp"] = 4000
	t.check(
		not s.apply_sync(store, before, result) and int(store.data["xp"]) == 4000,
		"progress made during a sync is not replaced"
	)
	store.free()


func _account_tests(t: Object) -> void:
	print("[online account]")
	_wipe()
	var tr := MockTransport.new()
	var s := _svc(tr)
	await s.sign_in_anonymously()
	tr.delete_status = 500
	var failed: Dictionary = await s.delete_account()
	t.check(
		failed["reason"] == "server_error" and s.signed_in(), "failed deletion keeps the account"
	)
	tr.delete_status = 204
	var gone: Dictionary = await s.delete_account()
	t.check(
		gone["ok"] and not s.signed_in() and not FileAccess.file_exists(SESSION), "account deleted"
	)
	t.check(
		tr.requests[-1]["url"].ends_with("/rest/v1/rpc/delete_my_account"), "deletion uses the rpc"
	)
	await s.sign_in_anonymously()
	var out: Dictionary = await s.sign_out()
	t.check(out["ok"] and out["server_reached"] and not s.signed_in(), "sign out")
	await s.sign_in_anonymously()
	tr.reachable = false
	out = await s.sign_out()
	t.check(
		out["ok"] and not out["server_reached"] and not FileAccess.file_exists(SESSION),
		"sign out offline"
	)
	tr.reachable = true
	# while one operation waits for the server, a second one is refused
	tr.hold = true
	s.sign_in_anonymously()
	var count := tr.requests.size()
	var second: Dictionary = await s.sign_in_anonymously()
	t.check(
		s.busy and second["reason"] == "busy" and tr.requests.size() == count,
		"no parallel operations"
	)
	tr.hold = false
	tr.release.emit()
	t.check(not s.busy and s.signed_in(), "the held operation completes")


func _finished_game(mode: String, seed_value: int) -> PulseGame:
	var g := PulseGame.new()
	g.setup(seed_value, GameModes.config(mode))
	while not g.game_over:
		var cell := g.suggest()
		if cell.x < 0:
			break
		g.apply_pulse(cell.x, cell.y)
	return g


func _recovery_tests(t: Object) -> void:
	print("[online names and recovery]")
	_wipe()
	for good in ["Ab", "Puls Fan_1", "Jürgen.K", "abcdefghijklmnopqrst"]:
		t.check(OnlineService.is_valid_display_name(good), "name '%s' is accepted" % good)
	for bad in ["a", " ab", "ab ", "<b>", "a\nb", "abcdefghijklmnopqrstu"]:
		t.check(not OnlineService.is_valid_display_name(bad), "name '%s' is refused" % bad.c_escape())
	var tr := MockTransport.new()
	var s := _svc(tr)
	await s.sign_in_anonymously()
	var sent := tr.requests.size()
	t.check((await s.set_display_name("<x>"))["reason"] == "invalid_name", "bad names are not sent")
	t.check(tr.requests.size() == sent, "no request for a bad name")
	t.check((await s.set_display_name("Puls Fan"))["ok"], "name is saved")
	t.check((await s.link_email("a@example.com"))["ok"], "e-mail link requested")
	t.check(tr.requests[-1]["method"] == "PUT", "the address is added to the current account")
	t.check((await s.confirm_email("a@example.com", "000000"))["reason"] == "invalid_code", "wrong code")
	t.check((await s.confirm_email("a@example.com", "123456"))["ok"], "right code confirms")
	t.check((await s.request_recovery("a@example.com"))["reason"] == "already_signed_in", "no recovery while signed in")
	s.clear_session()
	t.check((await s.request_recovery("a@example.com"))["ok"], "sign-in code requested")
	t.check(tr.requests[-1]["body"]["create_user"] == false, "recovery never creates an account")
	t.check((await s.recover_account("a@example.com", "000000"))["reason"] == "invalid_code", "wrong recovery code")
	t.check((await s.recover_account("a@example.com", "123456"))["ok"] and s.signed_in(), "account restored")
	_wipe()


func _score_tests(t: Object) -> void:
	print("[online scores]")
	_wipe()
	var g := _finished_game("classic", 1234)
	var run_data := OnlineService.ranked_run("classic", g)
	var body := OnlineService.build_submission(run_data)
	var keys := body.keys()
	keys.sort()
	t.check(
		keys == ["mode", "rules_version", "run_nonce", "score", "seed", "tap_log"], "classic fields"
	)
	t.check(
		body["seed"] == 1234 and body["score"] == g.score and body["tap_log"] == g.tap_log,
		"run values"
	)
	var uuid := RegEx.create_from_string(
		"^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$"
	)
	t.check(uuid.search(body["run_nonce"]) != null, "run_nonce is a random uuid")
	t.check(
		run_data["run_nonce"] != OnlineService.ranked_run("classic", g)["run_nonce"],
		"one nonce per run"
	)
	var daily := OnlineService.build_submission(OnlineService.ranked_run("daily", g, 20800))
	t.check(daily["day"] == 20800 and not daily.has("seed"), "daily sends the day, never a seed")
	for bad in [{"mode": "zen"}, {"tap_log": []}, {"tap_log": [49]}, {"score": -1}, {"seed": -1}]:
		var broken := run_data.duplicate(true)
		broken.merge(bad, true)
		t.check(OnlineService.build_submission(broken).is_empty(), "refused locally: %s" % str(bad))
	t.check(
		(
			OnlineService.offers_submission("endless")
			and not OnlineService.offers_submission("time_attack")
		),
		"time attack is not offered"
	)
	var tr := MockTransport.new()
	var s := _svc(tr)
	var anon: Dictionary = await s.submit_score(run_data)
	t.check(
		anon["reason"] == "not_signed_in" and tr.requests.is_empty(),
		"no submission without sign-in"
	)
	await s.sign_in_anonymously()
	var ok: Dictionary = await s.submit_score(run_data)
	t.check(ok["ok"] and ok["status"] == "recorded" and ok["verified"], "submission recorded")
	t.check(tr.requests[-1]["url"] == URL + "/functions/v1/submit-score", "submit-score endpoint")
	t.check(tr.requests[-1]["body"] == body, "body is exactly the built submission")
	tr.submit_reply = {"status": 409, "body": {"error": "duplicate_run"}}
	var dup: Dictionary = await s.submit_score(run_data)
	t.check(dup["reason"] == "duplicate_run", "duplicate reported")
	tr.submit_reply = {"status": 429, "body": {"error": "rate_limited"}}
	var limited: Dictionary = await s.submit_score(run_data)
	t.check(limited["reason"] == "rate_limited", "rate limit reported")
	tr.submit_reply = {"status": 422, "body": {"error": "<script>"}}
	var odd: Dictionary = await s.submit_score(run_data)
	t.check(odd["reason"] == "rejected", "unknown server text is not passed on")
	var leaked := false
	for req in tr.requests:
		if "service_role" in str(req["headers"]).to_lower():
			leaked = true
	t.check(not leaked, "no service role credential is ever sent by the client")


## Real requests against tests/online_stub_server.mjs, which runs the server's own submit-score handler.
func run_http(t: Object, base: String) -> void:
	print("[online http]")
	_wipe()
	var http := OnlineService.HttpTransport.new()
	http.timeout_seconds = 1.0
	http.max_body_bytes = 4096
	var echo: Dictionary = await http.request("POST", base + "/echo", {"X-Test": "1"}, {"a": 1})
	t.check(
		(
			echo["status"] == 200
			and echo["body"]["method"] == "POST"
			and echo["body"]["header"] == "1"
		),
		"POST with header reaches the server"
	)
	t.check(echo["body"]["body"] == '{"a":1}', "body sent as JSON")
	var empty: Dictionary = await http.request("POST", base + "/empty", {}, {})
	t.check(empty["status"] == 204 and empty["body"] == null, "204 without body")
	var text: Dictionary = await http.request("GET", base + "/notjson", {}, null)
	t.check(text["status"] == 200 and text["body"] == null, "non JSON body becomes null")
	var big: Dictionary = await http.request("GET", base + "/big", {}, null)
	t.check(big["status"] == 0 and big["error"] == "too_large", "response size limit")
	var slow: Dictionary = await http.request("GET", base + "/slow", {}, null)
	t.check(slow["status"] == 0 and slow["error"] == "timeout", "timeout")
	var moved: Dictionary = await http.request("GET", base + "/redirect", {}, null)
	t.check(moved["status"] == 302, "redirects are not followed")
	var down: Dictionary = await http.request("GET", "http://127.0.0.1:1/", {}, null)
	t.check(down["status"] == 0, "nobody listening counts as no connection")

	var s := OnlineService.new()
	s.transport = OnlineService.HttpTransport.new()
	s.session_path = SESSION
	s.base_url = base
	s.anon_key = "anon-test-value"
	var signed: Dictionary = await s.sign_in_anonymously()
	t.check(signed["ok"], "sign-in over http")
	var day := SaveStore.day_number()
	for mode in ["classic", "daily", "endless", "survival"]:
		var g := _finished_game(mode, SaveStore.daily_seed(day) if mode == "daily" else 98765)
		var sent: Dictionary = await s.submit_score(OnlineService.ranked_run(mode, g, day))
		t.check(
			sent["ok"] and sent.get("status") == "recorded",
			"the server's verifier accepts a %s run (%s)" % [mode, str(sent)]
		)
	var cheat := OnlineService.ranked_run("classic", _finished_game("classic", 5))
	cheat["score"] += 10
	var caught: Dictionary = await s.submit_score(cheat)
	t.check(caught["reason"] == "score_mismatch", "a changed score is refused")
	_wipe()
