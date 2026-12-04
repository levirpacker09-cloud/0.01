extends Area3D

var velocity := Vector3.ZERO
var damage := 10.0
var projectile_gravity := 0.0
var time_left := 3.0
var shooter: Node


func launch(dir: Vector3, speed: float, dmg: float, lifetime: float, grav: float, shooter_node: Node) -> void:
	velocity = dir * speed
	damage = dmg
	time_left = lifetime
	projectile_gravity = grav
	shooter = shooter_node


func _physics_process(delta: float) -> void:
	velocity.y -= projectile_gravity * delta

	var from := global_position
	var to := from + velocity * delta

	var query := PhysicsRayQueryParameters3D.create(from, to, collision_mask)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	if shooter is CollisionObject3D:
		query.exclude = [shooter.get_rid()]

	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit.position
		var collider: Object = hit.collider
		if collider is Node:
			var health := (collider as Node).get_node_or_null("Health")
			if health and health.has_method("take_damage"):
				health.take_damage(damage)
			elif collider.has_method("take_damage"):
				collider.take_damage(damage)
		queue_free()
		return

	global_position = to

	time_left -= delta
	if time_left <= 0.0:
		queue_free()
