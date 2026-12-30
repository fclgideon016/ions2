extends Node

signal changed

const SLOTS := 5

# Zur Auswahl am Start: die gewöhnlichen Waffen
const WEAPONS := {
	"pulslaser": {"name": "Pulslaser", "damage": 6, "speed": 1.2, "type": "Kinetisch"},
	"autokanone": {"name": "Autokanone", "damage": 4, "speed": 1.6, "type": "Kinetisch"},
	"splitter": {"name": "Splittergeschütz", "damage": 10, "speed": 0.8, "type": "Kinetisch"},
	"plasma": {"name": "Plasmawerfer", "damage": 12, "speed": 0.6, "type": "Feuer"},
	"ionenblaster": {"name": "Ionenblaster", "damage": 7, "speed": 1.0, "type": "Ionen", "pierce": 20},
	"saeure": {"name": "Säurespritze", "damage": 4, "speed": 1.7, "type": "Ätz"},
}

const CHIPS := {
	"taktchip": {"name": "Taktchip", "speed_pct": 5},
	"fokuslinse": {"name": "Fokuslinse", "damage_pct": 6},
	"sprengkopf": {"name": "Sprengkopf", "damage_flat": 2},
		"ionenkern": {"name": "Ionenkern", "type": "Ionen", "pierce": 10},
}

var weapons: Array[Dictionary] = []
var chip_inventory: Array[String] = []


func _ready() -> void:
	reset()


func reset() -> void:
	weapons.clear()
	for i in SLOTS:
		weapons.append({})
	chip_inventory.clear()
	changed.emit()


func add_weapon(id: String) -> bool:
	for i in SLOTS:
		if weapons[i].is_empty():
			weapons[i] = {"id": id, "chip": ""}
			changed.emit()
			return true
	return false  # alle Slots belegt


func socket_chip(slot: int, chip_id: String) -> void:
	if weapons[slot].is_empty() or chip_id not in chip_inventory:
		return
	unsocket_chip(slot)  # alter Chip geht zurück ins Inventar
	chip_inventory.erase(chip_id)
	weapons[slot]["chip"] = chip_id
	changed.emit()


func unsocket_chip(slot: int) -> void:
	if weapons[slot].is_empty() or weapons[slot]["chip"] == "":
		return
	chip_inventory.append(weapons[slot]["chip"])
	weapons[slot]["chip"] = ""
	changed.emit()


func get_stats(slot: int) -> Dictionary:
	var stats: Dictionary = WEAPONS[weapons[slot]["id"]].duplicate()
	var chip: Dictionary = CHIPS.get(weapons[slot]["chip"], {})
	stats["damage"] = (stats["damage"] + chip.get("damage_flat", 0)) * (1.0 + chip.get("damage_pct", 0) / 100.0)
	stats["speed"] *= 1.0 + chip.get("speed_pct", 0) / 100.0
	stats["type"] = chip.get("type", stats["type"])
	if stats["type"] == "Ionen":
		stats["pierce"] = stats.get("pierce", chip.get("pierce", 0))
	else:
		stats["pierce"] = 0
	return stats
