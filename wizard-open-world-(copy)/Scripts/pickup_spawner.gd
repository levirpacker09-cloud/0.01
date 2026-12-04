extends Node3D

@export var pickup_scene: PackedScene ## pickup.tscn
@export var loot_table: LootTable
@export var count := 30
@export var area_size := Vector2(80, 80) ## Width and depth, centered on this node
@export_flags_3d_physics var ground_mask := 1
@export var height_offset := 0.3


func _ready() -> void:
	await get_tree().physics_frame # wait until the ground's collision exists
	spawn()


func spawn() -> void:
	if pickup_scene == null or loot_table == null:
		push_warning("PickupSpawner needs a pickup scene and a loot table.")
		return

	var space := get_world_3d().direct_space_state
	var placed := 0
	var attempts := 0
	print("Spawned ", placed, " pickups")

	while placed < count and attempts < count * 5:
		attempts += 1
		var x := randf_range(-area_size.x / 2.0, area_size.x / 2.0)
		var z := randf_range(-area_size.y / 2.0, area_size.y / 2.0)
		var from := global_position + Vector3(x, 50.0, z)
		var to := from + Vector3.DOWN * 100.0

		var query := PhysicsRayQueryParameters3D.create(from, to, ground_mask)
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue # nothing below this spot, try another

		var p := pickup_scene.instantiate()
		p.loot_table = loot_table
		add_child(p)
		p.global_position = hit.position + Vector3.UP * height_offset
		placed += 1
