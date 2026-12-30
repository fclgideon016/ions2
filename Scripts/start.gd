extends Node2D

@onready var hull_value: Label = %HullValue
@onready var shield_value: Label = %ShieldValue
@onready var evade_value: Label = %EvadeValue
@onready var profit_value: Label = %ProfitValue


func _ready() -> void:
	hull_value.text = str(PlayerStats.current_max_hull)
	shield_value.text = str(PlayerStats.current_shield)
	evade_value.text = str(PlayerStats.current_evade)
	profit_value.text = str(PlayerStats.current_profit)
	Loadout.reset()
	_build_weapon_buttons()

func _build_weapon_buttons() -> void:
	var group := ButtonGroup.new()  # nur eine Waffe wählbar
	for id in Loadout.WEAPONS:
		var weapon: Dictionary = Loadout.WEAPONS[id]
		var button := Button.new()
		button.text = "%s\n%d Schaden, %.1f/s\n%s" % [weapon.name, weapon.damage, weapon.speed, weapon.type]
		button.toggle_mode = true
		button.button_group = group
		button.pressed.connect(_select_weapon.bind(id))
		%WeaponGrid.add_child(button)


func _select_weapon(id: String) -> void:
	Loadout.reset()
	Loadout.add_weapon(id)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")


func _on_continue_pressed() -> void:
	$Crew.visible = false
	$Weapons.visible = true


func _on_start_run_pressed() -> void:
	if Loadout.weapons[0].is_empty():
		return
	RunState.reset()
	PlayerStats.current_max_hull = PlayerStats.base_max_hull
	PlayerStats.current_shield = PlayerStats.base_shield
	PlayerStats.current_evade = PlayerStats.base_evade
	PlayerStats.setup_pstats()
	get_tree().change_scene_to_file("res://Scenes/map.tscn")
