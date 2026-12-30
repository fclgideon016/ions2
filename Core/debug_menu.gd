extends CanvasLayer

var panel: PanelContainer
var grid: GridContainer
var fields: Array = []
var was_paused: bool = false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = PanelContainer.new()
	panel.position = Vector2(20, 20)
	panel.visible = false
	add_child(panel)
	grid = GridContainer.new()
	grid.columns = 2
	panel.add_child(grid)


func _input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		_toggle()
		get_viewport().set_input_as_handled()


func _toggle() -> void:
	if panel.visible:
		for field in fields:
			field.spin.apply()  # getippte Werte übernehmen
		panel.visible = false
		get_tree().paused = was_paused
	else:
		_build()
		panel.visible = true
		was_paused = get_tree().paused
		get_tree().paused = true


func _build() -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	fields.clear()

	_add_row("Max Hull", PlayerStats, "current_max_hull", 1)
	_add_row("Hull", PlayerStats, "hull", 0)
	_add_row("Max Shield", PlayerStats, "current_shield", 0)
	_add_row("Shield", PlayerStats, "shield", 0)
	_add_row("Evade %", PlayerStats, "current_evade", 0)
	_add_row("Profit", PlayerStats, "current_profit", 0)

	var scene := get_tree().current_scene
	if scene and "enemy_hull" in scene:
		_add_row("Damage Mult", scene, "player_damage_mult", 0.1, 0.1)
		_add_row("Enemy Shield", scene, "enemy_shield", 0)
		_add_row("Enemy Hull", scene, "enemy_hull", 1)
		_add_row("Enemy Damage", scene, "enemy_damage", 0)
		_add_row("Enemy Interval", scene, "enemy_interval", 0.1, 0.1)


func _add_row(title: String, target: Object, property: String, minimum: float, step: float = 1.0) -> void:
	var label := Label.new()
	label.text = title
	grid.add_child(label)

	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = 9999
	spin.step = step
	spin.set_value_no_signal(target.get(property))
	spin.value_changed.connect(_on_value_changed.bind(target, property))
	grid.add_child(spin)
	fields.append({"spin": spin, "target": target, "property": property})


func _on_value_changed(value: float, target: Object, property: String) -> void:
	target.set(property, value)

	if target == PlayerStats:
		match property:
			"current_evade":
				PlayerStats.evade = int(value)
			"current_profit":
				PlayerStats.profit = int(value)
			_:
				PlayerStats.hull = PlayerStats.hull        # neu begrenzen
				PlayerStats.shield = PlayerStats.shield

	var scene := get_tree().current_scene
	if scene and scene.has_method("_update_labels"):
		scene._update_labels()

	for field in fields:
		field.spin.set_value_no_signal(field.target.get(field.property))
