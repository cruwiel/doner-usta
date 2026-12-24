extends Node
## Holds the mutable runtime state of the current playthrough.

const SAVE_VERSION: int = 1

var current_day: int = 1
var money: int = 250
var debt: int = 400
var debt_due_day: int = 5
var reputation: int = 50
var hygiene: int = 85
var knife_sharpness: int = 100

var bribe_count: int = 0
var unlocked_stations: Dictionary = {
	"chicken_doner": true,
	"beef_doner": false,
	"ocakbasi": false,
}
var upgrades: Dictionary = {
	"tray_warmer": false,
	"pro_masat": false,
	"fast_toaster": false,
	"big_kettle": false,
	"fancy_sign": false,
	"vent_hood": false,
}

var story_flags: Dictionary = {}
var relationships: Dictionary = {}


func reset_new_game() -> void:
	current_day = 1
	money = 250
	debt = 400
	debt_due_day = 5
	reputation = 50
	hygiene = 85
	knife_sharpness = 100
	bribe_count = 0
	unlocked_stations = {
		"chicken_doner": true,
		"beef_doner": false,
		"ocakbasi": false,
	}
	upgrades = {
		"tray_warmer": false,
		"pro_masat": false,
		"fast_toaster": false,
		"big_kettle": false,
		"fancy_sign": false,
		"vent_hood": false,
	}
	story_flags = {}
	relationships = {}
	EventBus.money_changed.emit(money, 0)
	EventBus.debt_changed.emit(debt, 0)
	EventBus.reputation_changed.emit(reputation, 0)


func add_money(delta: int) -> void:
	money += delta
	EventBus.money_changed.emit(money, delta)


func add_debt(delta: int) -> void:
	debt = maxi(0, debt + delta)
	EventBus.debt_changed.emit(debt, delta)


func add_reputation(delta: int) -> void:
	reputation = clampi(reputation + delta, 0, 100)
	EventBus.reputation_changed.emit(reputation, delta)


func record_bribe(target_id: String, amount: int, accepted: bool) -> void:
	bribe_count += 1
	set_relationship_flag(target_id, "bribe_history", get_relationship_flag(target_id, "bribe_history", 0) + 1)
	if accepted:
		add_money(-amount)
	EventBus.bribe_attempted.emit(target_id, amount, accepted)


func get_relationship_flag(character_id: String, key: String, default_value: Variant = null) -> Variant:
	var data: Dictionary = relationships.get(character_id, {})
	return data.get(key, default_value)


func set_relationship_flag(character_id: String, key: String, value: Variant) -> void:
	if not relationships.has(character_id):
		relationships[character_id] = {}
	relationships[character_id][key] = value


func to_dict() -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"current_day": current_day,
		"money": money,
		"debt": debt,
		"debt_due_day": debt_due_day,
		"reputation": reputation,
		"hygiene": hygiene,
		"knife_sharpness": knife_sharpness,
		"bribe_count": bribe_count,
		"unlocked_stations": unlocked_stations.duplicate(true),
		"upgrades": upgrades.duplicate(true),
		"story_flags": story_flags.duplicate(true),
		"relationships": relationships.duplicate(true),
	}


func from_dict(data: Dictionary) -> void:
	current_day = int(data.get("current_day", 1))
	money = int(data.get("money", 250))
	debt = int(data.get("debt", 400))
	debt_due_day = int(data.get("debt_due_day", 5))
	reputation = clampi(int(data.get("reputation", 50)), 0, 100)
	hygiene = clampi(int(data.get("hygiene", 85)), 0, 100)
	knife_sharpness = clampi(int(data.get("knife_sharpness", 100)), 0, 100)
	bribe_count = maxi(0, int(data.get("bribe_count", 0)))

	var loaded_stations: Variant = data.get("unlocked_stations", {})
	if loaded_stations is Dictionary:
		unlocked_stations = {
			"chicken_doner": bool(loaded_stations.get("chicken_doner", true)),
			"beef_doner": bool(loaded_stations.get("beef_doner", false)),
			"ocakbasi": bool(loaded_stations.get("ocakbasi", false)),
		}

	var loaded_upgrades: Variant = data.get("upgrades", {})
	if loaded_upgrades is Dictionary:
		for k in upgrades.keys():
			upgrades[k] = bool(loaded_upgrades.get(k, false))

	var loaded_flags: Variant = data.get("story_flags", {})
	story_flags = loaded_flags.duplicate(true) if loaded_flags is Dictionary else {}

	var loaded_rels: Variant = data.get("relationships", {})
	relationships = loaded_rels.duplicate(true) if loaded_rels is Dictionary else {}

	EventBus.money_changed.emit(money, 0)
	EventBus.debt_changed.emit(debt, 0)
	EventBus.reputation_changed.emit(reputation, 0)
