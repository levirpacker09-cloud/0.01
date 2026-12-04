extends CanvasLayer

@export var inventory: Inventory
@export var reach := 3.0

var prompt: Label
var current: Object


func _ready() -> void:
	prompt = Label.new()
	prompt.set_anchors_preset(Control.PRESET_FULL_RECT)
	prompt.offset_top = 70.0 # a bit below the crosshair
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(prompt)


func _physics_process(_delta: float) -> void:
	current = null
	prompt.text = ""

	var cam := get_viewport().get_camera_3d()
	if cam == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	var from := cam.global_position
	var to := from + (-cam.global_transform.basis.z) * reach
	var query := PhysicsRayQueryParameters3D.create(from, to, 2) # layer 2 = pickups
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(query)

	if not hit.is_empty() and hit.collider.has_method("interact"):
		current = hit.collider
		prompt.text = current.get_prompt() if current.has_method("get_prompt") else "E: Interact"


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		if current != null and is_instance_valid(current):
			current.interact(inventory)
