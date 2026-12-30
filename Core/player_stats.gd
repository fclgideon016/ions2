extends Node
class_name Pstats

signal hull_depleted
signal hull_changed(cur_hull: int, max_hull: int)
signal shield_depleted
signal shield_changed(cur_shield: int, max_shield: int)
signal evade_changed(cur_evade: int, max_evade: int)
signal profit_changed(cur_profit: int, max_profit: int)

@export var base_max_hull: int = 200
@export var base_shield: int = 50
@export var base_evade: int = 0
@export var base_profit: int = 25

@export var current_max_hull: int = 200
@export var current_shield: int = 50
@export var current_evade: int = 0
@export var current_profit: int = 25

var hull: int = 0: set = _on_hull_set
var shield: int = 0: set = _on_shield_set
var evade: int = 0: set = _on_evade_set
var profit: int = 0: set = _on_profit_set

func _init() -> void:
	setup_pstats.call_deferred()

func setup_pstats() -> void:
	hull = current_max_hull
	shield = current_shield
	evade = current_evade
	profit = current_profit

func _on_hull_set(new_value: int) -> void:
	hull = clampi(new_value, 0, current_max_hull)
	hull_changed.emit(hull, current_max_hull)
	if hull <= 0:
		hull_depleted.emit()

func _on_shield_set(new_value: int) -> void:
	shield = clampi(new_value, 0, current_shield)
	shield_changed.emit(shield, current_shield)
	if shield <= 0:
		shield_depleted.emit()

func _on_evade_set(new_value: int) -> void:
	evade = clampi(new_value, 0, current_evade)
	evade_changed.emit(evade, current_evade)

func _on_profit_set(new_value: int) -> void:
	profit = clampi(new_value, 0, current_profit)
	profit_changed.emit(profit, current_profit)
