extends CanvasLayer

@export var inventory: Inventory
@export var wand: Node3D
@export var health: Node

var panel: PanelContainer
var list: VBoxContainer
var equipped_label: Label
var equipped_crystal: ItemData


func _ready() -> void:
	panel = PanelContainer.new()
	panel.position = Vector2(20, 20)
	panel.visible = false
	add_child(panel)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "Inventory (I to close)"
	vbox.add_child(title)

	equipped_label = Label.new()
	vbox.add_child(equipped_label)

	list = VBoxContainer.new()
	list.custom_minimum_size.x = 320
	vbox.add_child(list)

	inventory.changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()

	if inventory.items.is_empty():
		var empty := Label.new()
		empty.text = "(empty)"
		list.add_child(empty)

	for item: ItemData in inventory.items:
		if item == null:
			continue

		var row := HBoxContainer.new()
		list.add_child(row)

		var label := Label.new()
		label.text = "%s x%d" % [item.display_name, inventory.count_of(item)]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)

		if item.kind == ItemData.Kind.HEALTH:
			var use := Button.new()
			use.text = "Use"
			use.pressed.connect(func(): _use(item))
			row.add_child(use)

		elif item.kind in [ItemData.Kind.WOOD, ItemData.Kind.STONE, ItemData.Kind.CRYSTAL]:
			var equip := Button.new()
			equip.text = "Equip"
			equip.pressed.connect(func(): _equip(item))
			row.add_child(equip)

	_update_equipped()


func _equip(item: ItemData) -> void:
	match item.kind:
		ItemData.Kind.WOOD:
			wand.wood_material = item.wand_material

		ItemData.Kind.STONE:
			wand.stone_material = item.wand_material

		ItemData.Kind.CRYSTAL:
			if equipped_crystal != null:
				inventory.add_item(equipped_crystal)

			inventory.remove_item(item)
			equipped_crystal = item
			wand.crystal_tier = item.crystal_tier

	wand.apply_crafting()
	_update_equipped()


func _use(item: ItemData) -> void:
	if health and inventory.remove_item(item):
		health.heal(item.heal_amount)


func _update_equipped() -> void:
	var wood: String = wand.wood_material.display_name if wand.wood_material else "none"
	var stone: String = wand.stone_material.display_name if wand.stone_material else "none"
	var crystal: String = equipped_crystal.display_name if equipped_crystal else "none"

	equipped_label.text = "Wood: %s | Stone: %s | Crystal: %s" % [wood, stone, crystal]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_I:
		panel.visible = not panel.visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if panel.visible else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if panel.visible and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		panel.visible = false
