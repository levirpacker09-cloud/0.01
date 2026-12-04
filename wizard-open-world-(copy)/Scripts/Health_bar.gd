extends CanvasLayer

@export var health: Health ## Drag the player's Health node here
@export var bar_size := Vector2(300, 24)
@export var margin := Vector2(20, 20)
@export var full_color := Color(0.2, 0.8, 0.3)
@export var low_color := Color(0.9, 0.2, 0.2)
@export var background_color := Color(0.1, 0.1, 0.1, 0.8)

var bar: ProgressBar
var label: Label


func _ready() -> void:
	if health == null:
		push_error("HealthBar: assign the player's Health node in the Inspector.")
		return

	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = bar_size
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = margin.x
	bar.offset_top = -margin.y - bar_size.y
	bar.offset_right = margin.x + bar_size.x
	bar.offset_bottom = -margin.y

	# Flat colored styles instead of art
	var bg := StyleBoxFlat.new()
	bg.bg_color = background_color
	bg.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	add_child(bar)

	label = Label.new()
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(label)

	health.damaged.connect(func(_a): _refresh())
	health.healed.connect(func(_a): _refresh())

	# Wait a frame so Health has set its starting value
	await get_tree().process_frame
	_refresh()


func _refresh() -> void:
	bar.max_value = health.max_health
	bar.value = health.current_health

	var fill := StyleBoxFlat.new()
	fill.bg_color = low_color.lerp(full_color, health.current_health / health.max_health)
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fill)

	label.text = "%d / %d" % [health.current_health, health.max_health]
