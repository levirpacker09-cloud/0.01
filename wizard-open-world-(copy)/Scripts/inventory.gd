class_name Inventory
extends Node

signal changed

@export var starting_items: Array[ItemData] = []

var items := {} # ItemData -> count


func _ready() -> void:
	for item in starting_items:
		add_item(item)


func add_item(item: ItemData, amount := 1) -> void:
	items[item] = count_of(item) + amount
	changed.emit()


func remove_item(item: ItemData, amount := 1) -> bool:
	if count_of(item) < amount:
		return false
	items[item] -= amount
	if items[item] <= 0:
		items.erase(item)
	changed.emit()
	return true


func count_of(item: ItemData) -> int:
	return items.get(item, 0)
