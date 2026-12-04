class_name LootTable
extends Resource

@export var items: Array[ItemData] = []
@export var weights: Array[float] = [] ## Same order as items. Higher = more common. Missing entries count as 1.


func roll() -> ItemData:
	if items.is_empty():
		return null

	var total := 0.0
	for i in items.size():
		total += _weight(i)

	var r := randf() * total
	for i in items.size():
		r -= _weight(i)
		if r <= 0.0:
			return items[i]
	return items.back()


func _weight(i: int) -> float:
	return weights[i] if i < weights.size() else 1.0
