extends StaticBody3D

enum State { IDLE, POWER, TIMING }

@export var wand: Node3D
@export_range(0.0, 1.0) var skill := 0.0 ## Later: raise this as the player crafts more wands
@export var meter_speed := 1.2 ## Sweeps per second (skill slows it a bit)
@export var min_cut := 0.05 ## Length removed at 0% power
@export var max_cut := 0.6 ## Length removed at 100% power
@export var start_length := 3.0 ## Length of an uncarved log

var inventory: Inventory
var woods: Array[ItemData] = []
var current_item: ItemData
var length := 3.0
var state := State.IDLE
var t := 0.0
var power := 0.0
var zone_center := 0.5
var zone_width := 0.2

var layer: CanvasLayer
var option: OptionButton
var length_label: Label
var result_label: Label
var hint_label: Label
var power_meter: Meter
var timing_meter: Meter


# Simple bar that draws a fill, a sweet zone, and a moving marker
class Meter extends Control:
	var value := 0.0
	var fill := false
	var zone_center := -1.0
	var zone_width := 0.0

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.1, 0.1, 0.9))
		if fill:
			draw_rect(Rect2(0, 0, value * size.x, size.y), Color(0.9, 0.6, 0.2))
		if zone_center >= 0.0:
			var x := (zone_center - zone_width / 2.0) * size.x
			draw_rect(Rect2(x, 0, zone_width * size.x, size.y), Color(0.2, 0.7, 0.3, 0.8))
		draw_rect(Rect2(value * size.x - 2.0, 0, 4.0, size.y), Color.WHITE)


func _ready() -> void:
	collision_layer = 3 # solid, and the interactor can still see it (layer 2)
	collision_mask = 0
	_build_ui()


func get_prompt() -> String:
	return "E: Use carver"


func interact(inv: Inventory) -> void:
	inventory = inv
	woods.clear()
	option.clear()
	for item: ItemData in inventory.items:
		if item.kind == ItemData.Kind.WOOD:
			woods.append(item)
			option.add_item(item.display_name)

	if woods.is_empty():
		hint_label.text = "You need a piece of wood to carve. (Stone can't be carved.)"
		current_item = null
	else:
		_select(0)

	layer.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _select(index: int) -> void:
	current_item = woods[index]
	length = start_length
	state = State.IDLE
	_reset_meters()
	result_label.text = ""
	hint_label.text = "Press F to start a strike."
	_update_length_label()


func _build_ui() -> void:
	layer = CanvasLayer.new()
	layer.visible = false
	add_child(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(20, 20)
	layer.add_child(panel)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "Carver"
	vbox.add_child(title)

	option = OptionButton.new()
	option.focus_mode = Control.FOCUS_NONE
	option.item_selected.connect(_select)
	vbox.add_child(option)

	length_label = Label.new()
	vbox.add_child(length_label)

	var power_label := Label.new()
	power_label.text = "Power"
	vbox.add_child(power_label)
	power_meter = Meter.new()
	power_meter.fill = true
	power_meter.custom_minimum_size = Vector2(320, 22)
	vbox.add_child(power_meter)

	var timing_label := Label.new()
	timing_label.text = "Timing (stop in the green)"
	vbox.add_child(timing_label)
	timing_meter = Meter.new()
	timing_meter.custom_minimum_size = Vector2(320, 22)
	vbox.add_child(timing_meter)

	hint_label = Label.new()
	vbox.add_child(hint_label)

	result_label = Label.new()
	vbox.add_child(result_label)

	var buttons := HBoxContainer.new()
	vbox.add_child(buttons)
	buttons.add_child(_make_button("Strike (F)", _strike))
	buttons.add_child(_make_button("Reset log", func(): if current_item: _select(option.selected)))
	buttons.add_child(_make_button("Done", _finish))
	buttons.add_child(_make_button("Close", _close))


func _make_button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE # stops Space from also pressing it (and jumping)
	b.pressed.connect(action)
	return b


func _process(delta: float) -> void:
	if not layer.visible:
		return
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_close()
		return

	if state == State.IDLE:
		return

	t += delta * meter_speed * (1.0 - skill * 0.4)
	var v := 1.0 - absf(fmod(t, 2.0) - 1.0) # ping-pongs 0 -> 1 -> 0
	if state == State.POWER:
		power_meter.value = v
		power_meter.queue_redraw()
	elif state == State.TIMING:
		timing_meter.value = v
		timing_meter.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if layer.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F:
		_strike()
		get_viewport().set_input_as_handled()


func _strike() -> void:
	if current_item == null:
		return
	match state:
		State.IDLE:
			if length <= WandMaterial.MIN_LENGTH + 0.001:
				hint_label.text = "It can't be carved any shorter."
				return
			state = State.POWER
			t = 0.0
			power_meter.value = 0.0
			timing_meter.zone_center = -1.0
			timing_meter.value = 0.0
			hint_label.text = "Press F to lock the power."
		State.POWER:
			power = power_meter.value
			state = State.TIMING
			t = 0.0
			zone_width = 0.12 + 0.2 * skill
			zone_center = randf_range(0.2, 0.8)
			timing_meter.zone_center = zone_center
			timing_meter.zone_width = zone_width
			hint_label.text = "Press F when the marker is in the green."
		State.TIMING:
			_resolve(timing_meter.value)
			state = State.IDLE
			hint_label.text = "Press F to start another strike."
	power_meter.queue_redraw()
	timing_meter.queue_redraw()


func _resolve(timing_value: float) -> void:
	var err := absf(timing_value - zone_center)
	var half := zone_width / 2.0
	var accuracy := 1.0
	if err > half:
		accuracy = clampf(1.0 - (err - half) / 0.3, 0.0, 1.0)

	var intended := lerpf(min_cut, max_cut, power)
	var actual := intended * (1.0 + randf_range(-1.0, 1.0) * (1.0 - accuracy) * 0.6)
	actual = clampf(actual, 0.0, length - WandMaterial.MIN_LENGTH)
	length -= actual

	var quality := "Perfect" if accuracy > 0.95 else ("Good" if accuracy > 0.6 else "Sloppy")
	result_label.text = "%s! Aimed %.2f, cut %.2f" % [quality, intended, actual]
	_update_length_label()


func _update_length_label() -> void:
	length_label.text = "Length: %.2f (min %.1f, max %.1f)" % [length, WandMaterial.MIN_LENGTH, start_length]


func _reset_meters() -> void:
	power_meter.value = 0.0
	timing_meter.value = 0.0
	timing_meter.zone_center = -1.0
	power_meter.queue_redraw()
	timing_meter.queue_redraw()


func _finish() -> void:
	if current_item == null or wand == null:
		return
	wand.wood_material = current_item.wand_material
	wand.carve_length = length
	wand.apply_crafting()
	_close()


func _close() -> void:
	layer.visible = false
	state = State.IDLE
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
