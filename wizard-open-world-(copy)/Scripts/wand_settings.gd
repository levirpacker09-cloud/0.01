extends CanvasLayer

@export var wand: Node3D
@export var woods: Array[WandMaterial] = [] ## Drag your wood .tres files here
@export var stones: Array[WandMaterial] = [] ## Drag your stone .tres files here

const TIER_NAMES := ["None", "Common", "Uncommon", "Rare", "Legendary"]

# [label, property, min, max, step]
const ROWS := [
	["Carve Length (wood)", "carve_length", 0.3, 3.0, 0.05],
	["Cooldown (sec)", "cooldown", 0.05, 2.0, 0.01],
	["Damage", "projectile_damage", 1.0, 100.0, 1.0],
	["Projectile Speed", "projectile_speed", 5.0, 100.0, 1.0],
	["Projectile Lifetime", "projectile_lifetime", 0.5, 10.0, 0.1],
	["Projectile Gravity", "projectile_gravity", 0.0, 30.0, 0.1],
	["Projectile Scale", "projectile_scale", 0.2, 5.0, 0.1],
	["Projectiles Per Shot", "projectiles_per_shot", 1, 20, 1],
	["Spread (degrees)", "spread_degrees", 0.0, 45.0, 0.5],
	["Aim Range", "aim_range", 20.0, 500.0, 5.0],
]

var panel: PanelContainer
var sliders := {} # prop -> [slider, value_label]


func _ready() -> void:
	if wand == null:
		push_error("WandSettings: assign the Wand node in the Inspector.")
		return

	wand.apply_crafting() # make sure stats match the materials before reading them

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
	title.text = "Wand Settings (Tab to close)"
	vbox.add_child(title)

	_add_material_dropdown(vbox, "Wood", woods, wand.wood_material, func(m): wand.wood_material = m)
	_add_material_dropdown(vbox, "Stone", stones, wand.stone_material, func(m): wand.stone_material = m)
	_add_tier_dropdown(vbox)

	var auto_box := CheckBox.new()
	auto_box.text = "Automatic (hold to fire)"
	auto_box.button_pressed = wand.automatic
	auto_box.toggled.connect(func(on: bool): wand.automatic = on)
	vbox.add_child(auto_box)

	for row in ROWS:
		_add_slider(vbox, row[0], row[1], row[2], row[3], row[4])


func _add_material_dropdown(parent: Control, label_text: String, items: Array[WandMaterial], current: WandMaterial, setter: Callable) -> void:
	var hbox := HBoxContainer.new()
	parent.add_child(hbox)

	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 160
	hbox.add_child(label)

	var option := OptionButton.new()
	option.custom_minimum_size.x = 220
	option.add_item("None")
	for m in items:
		option.add_item(m.display_name)
	option.select(items.find(current) + 1) # find() is -1 when not found, so that selects "None"
	option.item_selected.connect(func(i: int):
		setter.call(null if i == 0 else items[i - 1])
		wand.apply_crafting()
		_refresh_sliders()
	)
	hbox.add_child(option)


func _add_tier_dropdown(parent: Control) -> void:
	var hbox := HBoxContainer.new()
	parent.add_child(hbox)

	var label := Label.new()
	label.text = "Crystal Tier"
	label.custom_minimum_size.x = 160
	hbox.add_child(label)

	var option := OptionButton.new()
	option.custom_minimum_size.x = 220
	for n in TIER_NAMES:
		option.add_item(n)
	option.select(wand.crystal_tier)
	option.item_selected.connect(func(i: int):
		wand.crystal_tier = i
		wand.apply_crafting()
		_refresh_sliders()
	)
	hbox.add_child(option)


func _add_slider(parent: Control, label_text: String, prop: String, min_v: float, max_v: float, step: float) -> void:
	var hbox := HBoxContainer.new()
	parent.add_child(hbox)

	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 160
	hbox.add_child(label)

	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.custom_minimum_size = Vector2(220, 20)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(slider)

	var value_label := Label.new()
	value_label.custom_minimum_size.x = 55
	hbox.add_child(value_label)

	sliders[prop] = [slider, value_label]
	slider.value = _read(prop)
	value_label.text = "%.2f" % slider.value

	slider.value_changed.connect(func(v: float):
		value_label.text = "%.2f" % v
		_apply(prop, v)
	)


func _read(prop: String) -> float:
	if prop == "cooldown":
		return 1.0 / wand.fire_rate
	return wand.get(prop)


func _refresh_sliders() -> void:
	for prop in sliders:
		var pair: Array = sliders[prop]
		pair[0].set_value_no_signal(_read(prop))
		pair[1].text = "%.2f" % pair[0].value


func _apply(prop: String, value: float) -> void:
	if prop == "cooldown":
		wand.fire_rate = 1.0 / value
	elif prop == "carve_length":
		wand.carve_length = value
		wand.apply_crafting()
		_refresh_sliders()
	elif typeof(wand.get(prop)) == TYPE_INT:
		wand.set(prop, int(value))
	else:
		wand.set(prop, value)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		panel.visible = not panel.visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if panel.visible else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if panel and panel.visible and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		panel.visible = false
