class_name SuiteServices
extends RefCounted
## Ad policy, rewarded ads, purchases.


func run(t: Object) -> void:
	_ad_policy(t)
	await _rewarded(t)
	await _purchases(t)
	_waiting_providers(t)
	_analytics(t)


func _ad_policy(t: Object) -> void:
	print("[ad policy]")
	var cfg := {"enabled": true}
	var state := {"rounds_total": 10, "shown_this_session": 0, "last_shown_unix": 0}
	t.check(
		AdPolicy.can_show_interstitial(state, {}, 1000, cfg), "allowed when all conditions hold"
	)
	t.check(not AdPolicy.can_show_interstitial(state, {}, 1000), "disabled by default")
	t.check(
		not AdPolicy.can_show_interstitial(
			{"rounds_total": 1, "shown_this_session": 0, "last_shown_unix": 0}, {}, 1000, cfg
		),
		"never in the first rounds of a new install"
	)
	t.check(
		not AdPolicy.can_show_interstitial(state, {"remove_ads": true}, 1000, cfg),
		"never after remove ads"
	)
	state["shown_this_session"] = 3
	t.check(not AdPolicy.can_show_interstitial(state, {}, 1000, cfg), "session cap")
	state["shown_this_session"] = 1
	state["last_shown_unix"] = 900
	t.check(not AdPolicy.can_show_interstitial(state, {}, 1000, cfg), "minimum interval")
	t.check(
		AdPolicy.can_show_interstitial(state, {}, 900 + 241, cfg),
		"allowed again after the interval"
	)
	t.check(
		not AdPolicy.can_show_interstitial(state, {}, 900 + 241, {"enabled": false}),
		"remote switch turns ads off"
	)


func _rewarded(t: Object) -> void:
	print("[rewarded ads]")
	var g := PulseGame.new()
	g.setup(1)
	var before := g.undo_charges
	var svc := AdService.new()
	t.check(
		not bool((await svc.request_rewarded_undo(g))["granted"]) and g.undo_charges == before,
		"default provider grants nothing"
	)
	var tp := AdService.TestProvider.new()
	svc.provider = tp
	tp.complete = false
	t.check(
		not bool((await svc.request_rewarded_undo(g))["granted"]) and g.undo_charges == before,
		"dismissed ad grants nothing"
	)
	tp.complete = true
	t.check(
		bool((await svc.request_rewarded_undo(g))["granted"]) and g.undo_charges == before + 1,
		"completed ad grants one undo"
	)
	var replay := AdService.Provider.new()
	svc.provider = replay
	t.check(
		not bool((await svc.request_rewarded_undo(g))["granted"]),
		"provider without completion grants nothing"
	)


func _purchases(t: Object) -> void:
	print("[purchases]")
	var d := SaveStore.default_data()
	var svc := PurchaseService.new()
	t.check(
		not bool((await svc.buy(d, "remove_ads"))["ok"]) and not PurchaseService.owns(d, "remove_ads"),
		"no provider: nothing is bought"
	)
	svc.provider = PurchaseService.TestProvider.new()
	t.check(
		not bool((await svc.buy(d, "remove_ads"))["ok"]) and not PurchaseService.owns(d, "remove_ads"),
		"store says ok but server verification missing: no entitlement"
	)
	svc.verifier = func(p: String, _r: String, tx: String) -> Dictionary:
		return {"valid": true, "product_id": p, "transaction_id": tx}
	t.check(
		bool((await svc.buy(d, "remove_ads"))["ok"]) and PurchaseService.owns(d, "remove_ads"),
		"verified purchase grants entitlement"
	)
	t.check(not bool((await svc.buy(d, "remove_ads"))["ok"]), "same transaction cannot be applied twice")
	svc.verifier = func(_p: String, _r: String, tx: String) -> Dictionary:
		return {"valid": true, "product_id": "season_pass", "transaction_id": tx}
	t.check(
		not bool((await svc.buy(d, "remove_ads"))["ok"]), "verification for another product is rejected"
	)
	t.check(not bool((await svc.buy(d, "bogus"))["ok"]), "unknown product rejected")
	svc.verifier = func(p: String, _r: String, tx: String) -> Dictionary:
		return {"valid": "false", "product_id": p, "transaction_id": tx}
	t.check(not (await svc.buy(d, "season_pass")).ok, "non-boolean verification cannot grant")
	svc.provider = PurchaseService.TestProvider.new()
	(svc.provider as PurchaseService.TestProvider).owned = [
		null, {}, {"product_id": "season_pass", "receipt": "", "transaction_id": "x"},
		{"product_id": "remove_ads", "receipt": "r", "transaction_id": "t-remove_ads"}
	]
	var fresh := SaveStore.default_data()
	svc.verifier = func(p: String, _r: String, tx: String) -> Dictionary:
		return {"valid": true, "product_id": p, "transaction_id": tx}
	t.check(
		int((await svc.restore(fresh))["restored"]) == 1 and PurchaseService.owns(fresh, "remove_ads"),
		"restore re-applies verified purchases"
	)
	var forged := SaveStore.default_data()
	forged["entitlements"]["products"]["not_a_product"] = true
	SaveStore._sanitize(forged)
	t.check(
		not forged["entitlements"]["products"].has("not_a_product"),
		"unknown entitlement dropped on load"
	)


func _analytics(t: Object) -> void:
	print("[analytics]")
	var a := Analytics.new()
	t.check(
		not a.track("round_end", {"score": 5}) and a.buffer.is_empty(),
		"nothing recorded without consent"
	)
	a.set_consent(true)
	t.check(
		a.track(
			"round_end", {"score": 5, "mode": "classic", "name": "Tim", "note": "x".repeat(50)}
		),
		"allowed event recorded"
	)
	t.check(
		not a.buffer[0]["p"].has("name") and not a.buffer[0]["p"].has("note"),
		"unlisted properties dropped"
	)
	t.check(not a.track("login", {}), "unknown event refused")
	for i in 300:
		a.track("round_end", {"score": i})
	t.check(a.buffer.size() == Analytics.MAX_BUFFER, "buffer is bounded")
	t.check(
		(
			not a.flush(func(_e: Array) -> bool: return false)
			and a.buffer.size() == Analytics.MAX_BUFFER
		),
		"failed send keeps events"
	)
	t.check(
		a.flush(func(_e: Array) -> bool: return true) and a.buffer.is_empty(),
		"successful send clears events"
	)
	a.track("round_end", {"score": 1})
	a.set_consent(false)
	t.check(a.buffer.is_empty(), "withdrawing consent deletes the buffer")


## Real SDKs answer later, through signals.
class SlowAds:
	extends AdService.TestProvider
	signal closed

	func show_rewarded(placement: String) -> Dictionary:
		await closed
		return super.show_rewarded(placement)


class SlowStore:
	extends PurchaseService.TestProvider
	signal answered

	func purchase(product_id: String) -> Dictionary:
		await answered
		return super.purchase(product_id)


func _waiting_providers(t: Object) -> void:
	print("[waiting providers]")
	var g := PulseGame.new()
	g.setup(1)
	var before := g.undo_charges
	var ads := AdService.new()
	var slow := SlowAds.new()
	ads.provider = slow
	var answers: Array = []
	var watch := func() -> void: answers.append(await ads.request_rewarded_undo(g))
	watch.call()
	watch.call()
	t.check(answers.size() == 1 and answers[0]["reason"] == "busy", "no second ad while one is running")
	t.check(g.undo_charges == before, "nothing granted before the ad has ended")
	slow.closed.emit()
	t.check(answers.size() == 2 and bool(answers[1]["granted"]), "granted after the ad")
	t.check(g.undo_charges == before + 1, "one undo granted")

	var d := SaveStore.default_data()
	var shop := PurchaseService.new()
	var store := SlowStore.new()
	shop.provider = store
	shop.verifier = func(p: String, _r: String, tx: String) -> Dictionary:
		return {"valid": true, "product_id": p, "transaction_id": tx}
	var bought: Array = []
	var buy := func() -> void: bought.append(await shop.buy(d, "remove_ads"))
	buy.call()
	buy.call()
	t.check(bought.size() == 1 and bought[0]["reason"] == "busy", "no second purchase while one is open")
	t.check(not PurchaseService.owns(d, "remove_ads"), "nothing owned before the store answers")
	store.answered.emit()
	t.check(bought.size() == 2 and bool(bought[1]["ok"]), "bought after the store answered")
	t.check(PurchaseService.owns(d, "remove_ads"), "entitlement recorded")
