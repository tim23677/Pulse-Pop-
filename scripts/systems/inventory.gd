class_name Inventory
extends RefCounted
## Ownership, coins and equipment. Operates on the save dictionary so it is testable without nodes.
## Coins are a soft currency earned by playing; they cannot be bought in this version.


static func coins(data: Dictionary) -> int:
	return int(data["inventory"]["coins"])


static func add_coins(data: Dictionary, amount: int) -> void:
	data["inventory"]["coins"] = maxi(0, coins(data) + amount)


static func level_of(data: Dictionary) -> int:
	return SaveStore.level_for_xp(int(data["xp"]))


static func owns(data: Dictionary, id: String) -> bool:
	var it := Cosmetics.item(id)
	if it.is_empty():
		return false
	if data["inventory"]["owned"].has(id):
		return true
	return it.has("level") and level_of(data) >= int(it["level"])


## "owned", "buyable", "locked_level", "season" (earn it in a season) or "unknown".
static func status(data: Dictionary, id: String) -> String:
	var it := Cosmetics.item(id)
	if it.is_empty():
		return "unknown"
	if owns(data, id):
		return "owned"
	if it.has("price"):
		return "buyable"
	if it.has("level"):
		return "locked_level"
	return "season"


const MAX_HISTORY := 100


static func buy(data: Dictionary, id: String, day: int = 0) -> Dictionary:
	var st := status(data, id)
	if st == "owned":
		return {"ok": false, "reason": "already_owned"}
	if st != "buyable":
		return {"ok": false, "reason": "not_for_sale"}
	var price := int(Cosmetics.item(id)["price"])
	if coins(data) < price:
		return {"ok": false, "reason": "not_enough_coins"}
	add_coins(data, -price)
	data["inventory"]["owned"][id] = true
	var history: Array = data["inventory"]["history"]
	history.append({"id": id, "day": day, "price": price})
	if history.size() > MAX_HISTORY:
		history.pop_front()
	return {"ok": true, "price": price}


static func grant(data: Dictionary, id: String) -> bool:
	if Cosmetics.item(id).is_empty() or data["inventory"]["owned"].has(id):
		return false
	data["inventory"]["owned"][id] = true
	return true


static func equip(data: Dictionary, id: String) -> bool:
	if not owns(data, id):
		return false
	data["inventory"]["equipped"][Cosmetics.item(id)["cat"]] = id
	return true


static func equipped(data: Dictionary, category: String) -> String:
	var id: String = data["inventory"]["equipped"].get(category, Cosmetics.DEFAULTS[category])
	return id if owns(data, id) else String(Cosmetics.DEFAULTS[category])
