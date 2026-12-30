extends PanelContainer

signal closed

const UPGRADES := {
	"stahl": {"name": "Stahlplatten I (+15 Hülle)", "stat": "hull", "value": 15},
	"schild": {"name": "Schildzelle I (+10 Schild)", "stat": "shield", "value": 10},
	"duesen": {"name": "Manöverdüsen I (+2 % Ausweichen)", "stat": "evade", "value": 2},
}
const PRICES := {"weapon": 60, "chip": 40, "upgrade": 50}

var offers: Array[Dictionary] = []
var box: VBoxContainer


func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(900, 600)
	var scroll := ScrollContainer.new()
	add_child(scroll)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)


func open() -> void:
	offers.clear()
	_add_offers("weapon", Loadout.WEAPONS, 2)
	_add_offers("chip", Loadout.CHIPS, 2)
	_add_offers("upgrade", UPGRADES, 2)
	_refresh()
	visible = true


func _add_offers(kind: String, source: Dictionary, count: int) -> void:
	var ids := source.keys()
	ids.shuffle()
	for id in ids.slice(0, count):
		offers.append({"kind": kind, "id": id, "name": source[id]["name"]})


func _refresh() -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()

	_label(box, "SHOP – Credits: %d" % RunState.credits)
	for offer in offers:
		var price: int = PRICES[offer.kind]
		var button := _button(box, "%s – %d Credits" % [offer.name, price], _buy.bind(offer))
		var slots_full: bool = offer.kind == "weapon" and not Loadout.weapons.has({})
		button.disabled = RunState.credits < price or slots_full

	_label(box, "Deine Waffen")
	for slot in Loadout.SLOTS:
		var row := HBoxContainer.new()
		box.add_child(row)
		var weapon: Dictionary = Loadout.weapons[slot]
		if weapon.is_empty():
			_label(row, "Slot %d: leer" % (slot + 1))
			continue
		var chip_name: String = "kein Chip"
		if weapon.chip != "":
			chip_name = Loadout.CHIPS[weapon.chip]["name"]
		_label(row, "Slot %d: %s [%s]" % [slot + 1, Loadout.WEAPONS[weapon.id]["name"], chip_name])
		if weapon.chip != "":
			_button(row, "Entsockeln", _unsocket.bind(slot))
		for chip_id in Loadout.chip_inventory:
			_button(row, "+ " + Loadout.CHIPS[chip_id]["name"], _socket.bind(slot, chip_id))

	_button(box, "Shop verlassen", _leave)


func _label(parent: Node, text: String) -> void:
	var label := Label.new()
	label.text = text
	parent.add_child(label)


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _buy(offer: Dictionary) -> void:
	match offer.kind:
		"weapon":
			Loadout.add_weapon(offer.id)
		"chip":
			Loadout.chip_inventory.append(offer.id)
		"upgrade":
			_apply_upgrade(UPGRADES[offer.id])
	RunState.credits -= PRICES[offer.kind]
	offers.erase(offer)
	_refresh()


func _apply_upgrade(upgrade: Dictionary) -> void:
	match upgrade.stat:
		"hull":
			PlayerStats.current_max_hull += upgrade.value
			PlayerStats.hull += upgrade.value
		"shield":
			PlayerStats.current_shield += upgrade.value
			PlayerStats.shield = PlayerStats.current_shield
		"evade":
			PlayerStats.current_evade += upgrade.value
			PlayerStats.evade = PlayerStats.current_evade


func _socket(slot: int, chip_id: String) -> void:
	Loadout.socket_chip(slot, chip_id)
	_refresh()


func _unsocket(slot: int) -> void:
	Loadout.unsocket_chip(slot)
	_refresh()


func _leave() -> void:
	visible = false
	closed.emit()
