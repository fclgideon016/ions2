extends Node2D

@export var max_paths: int = 2

var connections: Dictionary = {}
var visited: Array[CanvasItem] = []
var current: CanvasItem
var locked: bool = false

@onready var start: CanvasItem = $CenterContainer/GridContainer/Events/Start
@onready var goal: CanvasItem = $CenterContainer/GridContainer/Events/Boss


func _ready() -> void:
	_build_paths()
	if RunState.visited.is_empty():
		RunState.visited.append("Start")
	for event_name in RunState.visited:
		visited.append($CenterContainer/GridContainer/Events.get_node(event_name))
	current = visited.back()
	%ShopPU.closed.connect(func(): locked = false)
	if RunState.shops.is_empty():
		_choose_shops()
	_update_colors()

func _choose_shops() -> void:
	var candidates: Array[String] = []
	for point in start.get_parent().get_children():
		if point != start and point != goal:
			candidates.append(String(point.name))
	candidates.shuffle()
	RunState.shops.assign(candidates.slice(0, 4))
# --- Wege ---

func _center(event: CanvasItem) -> Vector2:
	if event is Control:
		return event.position + event.size * event.scale * 0.5
	return event.position


func _progress(event: CanvasItem) -> float:
	return (_center(event) - _center(start)).dot(_center(goal) - _center(start))


func _sort_by_distance(list: Array, origin: CanvasItem) -> void:
	list.sort_custom(func(a, b): return _center(origin).distance_squared_to(_center(a)) < _center(origin).distance_squared_to(_center(b)))


func _build_paths() -> void:
	var events:= $CenterContainer/GridContainer/Events.get_children()
	events.erase(start)
	events.erase(goal)
	events.sort_custom(func(a, b): return _progress(a) < _progress(b))
	events.push_front(start)
	events.append(goal)

	for i in events.size():
		var ahead := events.slice(i + 1)
		_sort_by_distance(ahead, events[i])
		connections[events[i]] = ahead.slice(0, max_paths)

	# Punkte ohne eingehenden Weg anschließen
	for i in range(1, events.size()):
		var event: CanvasItem = events[i]
		var behind := events.slice(0, i)
		if behind.any(func(p): return event in connections[p]):
			continue
		_sort_by_distance(behind, event)
		connections[behind[0]].append(event)


# --- Bewegung ---

func _on_event_pressed() -> void:
	if locked:
		return
	for event in connections[current]:
		if event is BaseButton and event.is_hovered():
			_move_to(event)
			return


func _move_to(event: CanvasItem) -> void:
	current = event
	visited.append(event)
	RunState.visited.append(String(event.name))
	locked = true
	_update_colors()
	if event == goal:
		print("Ziel erreicht!")
	elif String(event.name) in RunState.shops:
		%ShopPU.open()
	else:
		map_event()


# --- Events ---

func map_event() -> void:
	var roll := randf()
	$CenterContainer/FightPU.visible = roll < 0.7
	$CenterContainer/WreckPU.visible = roll >= 0.7 and roll < 0.95
	$CenterContainer/CalmPU.visible = roll >= 0.95


func _close_popups() -> void:
	$CenterContainer/FightPU.visible = false
	$CenterContainer/WreckPU.visible = false
	$CenterContainer/CalmPU.visible = false
	locked = false


func _on_fight_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/fight.tscn")


func _on_loot_pressed() -> void:
	_close_popups()


func _on_breathe_pressed() -> void:
	_close_popups()


# --- Darstellung ---

func _update_colors() -> void:
	for event in connections:
		if event == current or event in connections[current]:
			event.modulate = Color.WHITE
		elif event in visited:
			event.modulate = Color(0.5, 0.5, 0.5)
		else:
			event.modulate = Color(1, 1, 1, 0.4)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	for from in connections:
		for to in connections[from]:
			var color := Color(1, 1, 1, 0.12)
			if from == current:
				color = Color(1, 0.8, 0.2, 0.9)
			elif from in visited and to in visited and visited.find(to) == visited.find(from) + 1:
				color = Color(0.3, 0.9, 1, 0.8)
			draw_line(_center(from), _center(to), color, 2.0)
		for shop_name in RunState.shops:
			var center := _center(start.get_parent().get_node(shop_name))
			draw_arc(center, 18.0, 0.0, TAU, 32, Color.GOLD, 2.0)
			draw_string(ThemeDB.fallback_font, center + Vector2(-20, 34), "SHOP",
				HORIZONTAL_ALIGNMENT_CENTER, 40, 14, Color.GOLD)

	var radius := 22.0 + sin(Time.get_ticks_msec() / 200.0) * 4.0
	draw_arc(_center(current), radius, 0.0, TAU, 32, Color.CYAN, 3.0)

func _on_pause_pressed() -> void:
	$PauseMenu.visible = true
	$ColorRect.visible = true

func _on_continue_pressed() -> void:
	$PauseMenu.visible = false
	$ColorRect.visible = false

func _on_back_2_menu_pressed() -> void:
	get_tree().change_scene_to_file(str("res://Scenes/main_menu.tscn"))


func _on_quit_pressed() -> void:
	get_tree().quit()
