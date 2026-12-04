extends Node3D

@export var projectile_scene: PackedScene

@export_group("Crafting")
@export var wood_material: WandMaterial
@export var stone_material: WandMaterial
@export_range(0.3, 3.0, 0.05) var carve_length := 1.0 ## Wood only
@export var crystal_tier: WandMaterial.Tier = WandMaterial.Tier.NONE
@export_group("Aiming")
@export var aim_range := 200.0 ## How far the aim ray looks for a target
@export_flags_3d_physics var aim_collision_mask := 1
@export_group("Firing")
@export var fire_rate := 4.0 ## Shots per second
@export var automatic := true ## Hold to keep firing
@export var projectiles_per_shot := 1 ## Set higher for a shotgun-style wand
@export_range(0.0, 45.0) var spread_degrees := 0.0

@export_group("Projectile")
@export var projectile_speed := 30.0
@export var projectile_damage := 10.0
@export var projectile_lifetime := 3.0
@export var projectile_gravity := 0.0 ## 0 = flies straight, 9.8 = arcs down
@export var projectile_scale := 1.0

@onready var muzzle: Marker3D = $Muzzle

var cooldown := 0.0
var shooter: Node

func apply_crafting() -> void:
	var s := WandMaterial.combine(wood_material, stone_material, carve_length, crystal_tier)
	if s.is_empty():
		return
	projectile_damage = s.damage
	fire_rate = 1.0 / s.cooldown
	projectile_lifetime = s.range / projectile_speed
	print("Wand: damage %.1f, cooldown %.2f, range %.1f" % [s.damage, s.cooldown, s.range])


func _ready() -> void:
	# Find the player (the CharacterBody3D above us) so projectiles ignore it
	var node := get_parent()
	while node and not node is CharacterBody3D:
		node = node.get_parent()
	shooter = node


func _process(delta: float) -> void:
	cooldown = max(cooldown - delta, 0.0)

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	var wants_to_shoot := Input.is_action_pressed("shoot") if automatic else Input.is_action_just_pressed("shoot")
	if wants_to_shoot and cooldown <= 0.0:
		shoot()


func shoot() -> void:
	if projectile_scene == null:
		push_warning("Wand has no projectile scene assigned.")
		return

	cooldown = 1.0 / fire_rate

	var cam := get_viewport().get_camera_3d()
	var cam_basis := cam.global_transform.basis
	var cam_forward := -cam_basis.z
	var ray_from := cam.global_position
	var ray_to := ray_from + cam_forward * aim_range

	var query := PhysicsRayQueryParameters3D.create(ray_from, ray_to, aim_collision_mask)
	query.collide_with_areas = false
	if shooter is CollisionObject3D:
		query.exclude = [shooter.get_rid()]

	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var muzzle_pos := muzzle.global_position
	var base_dir := cam_forward # fallback if nothing is hit or the target is out of reach

	if not hit.is_empty():
		var target: Vector3 = hit.position
		var flat := Vector3(target.x - muzzle_pos.x, 0.0, target.z - muzzle_pos.z)
		var d := flat.length()

		if d > 0.1:
			var h := target.y - muzzle_pos.y
			var v := projectile_speed
			var g := projectile_gravity

			if g <= 0.001:
				base_dir = (target - muzzle_pos).normalized()
			else:
				# Ballistic launch angle (low arc) so the ball lands on the target
				var disc := v * v * v * v - g * (g * d * d + 2.0 * h * v * v)
				if disc >= 0.0:
					var angle := atan((v * v - sqrt(disc)) / (g * d))
					base_dir = flat.normalized() * cos(angle) + Vector3.UP * sin(angle)

	for i in projectiles_per_shot:
		var dir := base_dir
		dir = dir.rotated(cam_basis.x, deg_to_rad(randf_range(-spread_degrees, spread_degrees)))
		dir = dir.rotated(cam_basis.y, deg_to_rad(randf_range(-spread_degrees, spread_degrees)))

		var p = projectile_scene.instantiate()
		get_tree().current_scene.add_child(p)
		p.global_position = muzzle_pos
		p.scale = Vector3.ONE * projectile_scale
		p.launch(dir.normalized(), projectile_speed, projectile_damage, projectile_lifetime, projectile_gravity, shooter)
