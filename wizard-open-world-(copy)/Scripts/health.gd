class_name Health
extends Node

signal damaged(amount: float)
signal healed(amount: float)
signal died

@export var max_health := 100.0
@export var invulnerable := false
@export var free_parent_on_death := false ## Deletes the parent when health hits 0

var current_health := 0.0
var is_dead := false


func _ready() -> void:
	current_health = max_health


func take_damage(amount: float) -> void:
	if is_dead or invulnerable:
		return
	current_health = max(current_health - amount, 0.0)
	damaged.emit(amount)
	if current_health <= 0.0:
		is_dead = true
		died.emit()
		if free_parent_on_death:
			get_parent().queue_free()


func heal(amount: float) -> void:
	if is_dead:
		return
	current_health = min(current_health + amount, max_health)
	healed.emit(amount)
	
func revive() -> void:
	is_dead = false
	current_health = max_health
	healed.emit(0.0) # makes the health bar refresh
