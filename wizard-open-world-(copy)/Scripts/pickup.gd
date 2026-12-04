extends StaticBody3D

@export var item: ItemData ## Leave empty to roll from the loot table
@export var loot_table: LootTable
@export var amount := 1


func _ready() -> void:
	if item == null and loot_table != null:
		item = loot_table.roll()

	collision_layer = 2
	collision_mask = 0
	var mesh := get_node_or_null("MeshInstance3D") as MeshInstance3D
	if mesh and item:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = item.color
		mesh.material_override = mat


func get_prompt() -> String:
	return "E: Pick up %s" % (item.display_name if item else "?")


func interact(inventory: Inventory) -> void:
	if item == null or inventory == null:
		return
	inventory.add_item(item, amount)
	queue_free()
