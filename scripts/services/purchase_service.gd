class_name PurchaseService
extends RefCounted
## In-app purchases. An entitlement is only recorded from a verification result that the server produced
## (`verification.valid`), never from a local flag set by the UI. Without a configured server and store SDK,
## no purchase can succeed. Product ids here are placeholders until the store listings exist.

const PRODUCTS := {
	"remove_ads": {"name": "Remove ads", "type": "non_consumable"},
	"season_pass": {"name": "Season pass (cosmetic track)", "type": "season"},
}


class Provider:
	extends RefCounted

	## Returns {"ok": bool, "receipt": String, "transaction_id": String, "reason": String}.
	func purchase(_product_id: String) -> Dictionary:
		return {"ok": false, "receipt": "", "transaction_id": "", "reason": "no_provider"}

	## Returns a list of {"product_id", "receipt", "transaction_id"} the store still knows about.
	func restore() -> Array:
		return []


class TestProvider:
	extends Provider
	var counter := 0
	var owned: Array = []

	func purchase(product_id: String) -> Dictionary:
		counter += 1
		owned.append(
			{
				"product_id": product_id,
				"receipt": "r-%d" % counter,
				"transaction_id": "t-%s" % product_id
			}
		)
		return {
			"ok": true,
			"receipt": "r-%d" % counter,
			"transaction_id": "t-%s" % product_id,
			"reason": ""
		}

	func restore() -> Array:
		return owned.duplicate(true)


var provider: Provider = Provider.new()
## Callable(product_id, receipt, transaction_id) -> {"valid": bool, "product_id": String, "transaction_id": String}.
## Must call a server. The default rejects everything.
var verifier: Callable = func(_p: String, _r: String, _t: String) -> Dictionary:
	return {"valid": false}


func buy(data: Dictionary, product_id: String) -> Dictionary:
	if not PRODUCTS.has(product_id):
		return {"ok": false, "reason": "unknown_product"}
	var res := provider.purchase(product_id)
	if not bool(res.get("ok", false)):
		return {"ok": false, "reason": String(res.get("reason", "failed"))}
	return _grant(data, product_id, String(res["receipt"]), String(res["transaction_id"]))


func restore(data: Dictionary) -> Dictionary:
	var restored := 0
	for item in provider.restore():
		var r := _grant(
			data,
			String(item["product_id"]),
			String(item["receipt"]),
			String(item["transaction_id"]),
			true
		)
		if bool(r["ok"]) and bool(r["new"]):
			restored += 1
	return {"restored": restored}


func _grant(
	data: Dictionary, product_id: String, receipt: String, tx: String, allow_known: bool = false
) -> Dictionary:
	if not PRODUCTS.has(product_id):
		return {"ok": false, "reason": "unknown_product"}
	var v: Dictionary = verifier.call(product_id, receipt, tx)
	if (
		not bool(v.get("valid", false))
		or String(v.get("product_id", "")) != product_id
		or String(v.get("transaction_id", "")) != tx
	):
		return {"ok": false, "reason": "verification_failed"}
	var seen: Dictionary = data["entitlements"]["transactions"]
	if seen.has(tx) and not allow_known:
		return {"ok": false, "reason": "duplicate_transaction"}
	var is_new := not seen.has(tx)
	seen[tx] = product_id
	data["entitlements"]["products"][product_id] = true
	return {"ok": true, "reason": "", "new": is_new}


static func owns(data: Dictionary, product_id: String) -> bool:
	return bool(data["entitlements"]["products"].get(product_id, false))
