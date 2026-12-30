extends Node2D

@export var player_damage_mult: float = 1.0  # zum Testen
@export var enemy_hull: float = 40
@export var enemy_shield: float = 15
@export var enemy_damage: int = 10
@export var enemy_interval: float = 1.5:
	set(value):
		enemy_interval = value
		if enemy_timer:
			enemy_timer.wait_time = value

@export var projectile_texture: Texture2D
@export var flight_time: float = 0.35

const COLORS := {
	"Kinetisch": Color.WHITE, "Feuer": Color.ORANGE,
	"Ionen": Color.CYAN, "Ätz": Color.GREEN_YELLOW,
}

var over: bool = false
var enemy_timer: Timer


func _ready() -> void:
	$Win.visible = false
	$Lose.visible = false
	PlayerStats.shield = PlayerStats.current_shield  # Schild lädt vor jedem Kampf auf
	PlayerStats.hull_changed.connect(_update_labels.unbind(2))
	PlayerStats.shield_changed.connect(_update_labels.unbind(2))
	PlayerStats.hull_depleted.connect(_on_player_destroyed)

	for slot in Loadout.SLOTS:
		if not Loadout.weapons[slot].is_empty():
			var speed: float = Loadout.get_stats(slot)["speed"]
			_start_timer(1.0 / speed, _player_attack.bind(slot))

	enemy_timer = _start_timer(enemy_interval, _enemy_attack)
	_update_labels()


func _start_timer(interval: float, action: Callable) -> Timer:
	var timer := Timer.new()
	timer.wait_time = interval
	timer.autostart = true
	timer.timeout.connect(action)
	add_child(timer)
	return timer


func _player_attack(slot: int) -> void:
	if over:
		return
	var stats := Loadout.get_stats(slot)
	var from: Vector2 = $PlayerShip.global_position + Vector2(0, (slot - 2) * 18)
	var damage: float = stats["damage"] * player_damage_mult
	_shoot(from, $EnemyShip.global_position, COLORS[stats["type"]],
		_hit_enemy.bind(damage, stats["pierce"]))


func _enemy_attack() -> void:
	if over:
		return
	var from: Vector2 = $EnemyShip.global_position
	var to: Vector2 = $PlayerShip.global_position
	if randi_range(1, 100) <= PlayerStats.evade:
		_shoot(from, from.lerp(to, 1.4) + Vector2(0, -120), Color.ORANGE_RED, func(): pass)
	else:
		_shoot(from, to, Color.ORANGE_RED, _hit_player)


func _shoot(from: Vector2, to: Vector2, color: Color, on_arrival: Callable) -> void:
	var shot := _create_shot(color)
	shot.add_to_group("shots")
	add_child(shot)
	shot.global_position = from
	shot.rotation = from.angle_to_point(to)

	var tween := shot.create_tween()
	tween.tween_property(shot, "global_position", to, flight_time)
	tween.tween_callback(on_arrival)
	tween.tween_callback(shot.queue_free)


func _create_shot(color: Color) -> Node2D:
	if projectile_texture:
		var sprite := Sprite2D.new()
		sprite.texture = projectile_texture
		sprite.modulate = color
		return sprite
	var line := Line2D.new()
	line.points = PackedVector2Array([Vector2(-20, 0), Vector2(20, 0)])
	line.width = 6.0
	line.default_color = color
	return line


func _hit_enemy(damage: float, pierce: float) -> void:
	if over:
		return
	var direct := damage * pierce / 100.0  # geht am Schild vorbei
	var rest := damage - direct
	var absorbed := minf(enemy_shield, rest)
	enemy_shield -= absorbed
	enemy_hull = maxf(0.0, enemy_hull - direct - (rest - absorbed))
	_flash($EnemyShip)
	_update_labels()
	if enemy_hull <= 0.0:
		RunState.credits += PlayerStats.profit
		_end_battle($EnemyShip, $Win)


func _hit_player() -> void:
	if over:
		return
	_flash($PlayerShip)
	var absorbed := mini(PlayerStats.shield, enemy_damage)
	PlayerStats.shield -= absorbed
	PlayerStats.hull -= enemy_damage - absorbed


func _flash(ship: CanvasItem) -> void:
	ship.modulate = Color(1, 0.3, 0.3)
	ship.create_tween().tween_property(ship, "modulate", Color.WHITE, 0.2)


func _on_player_destroyed() -> void:
	if not over:
		_end_battle($PlayerShip, $Lose)


func _end_battle(destroyed_ship: CanvasItem, result_screen: CanvasItem) -> void:
	over = true
	for child in get_children():
		if child is Timer:
			child.stop()
	get_tree().call_group("shots", "queue_free")
	destroyed_ship.visible = false
	result_screen.visible = true


func _update_labels() -> void:
	%PlayerLabel.text = "Hull: %d/%d  Shield: %d/%d" % [
		PlayerStats.hull, PlayerStats.current_max_hull,
		PlayerStats.shield, PlayerStats.current_shield]
	%EnemyLabel.text = "Hull: %d  Shield: %d" % [ceili(enemy_hull), ceili(enemy_shield)]


func _on_continue_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/map.tscn")


func _on_back_2_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")
