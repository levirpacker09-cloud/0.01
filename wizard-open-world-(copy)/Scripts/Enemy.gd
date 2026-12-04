extends CharacterBody3D

var flip_cooldown := 0.0
@export var move_speed := 3.0
@export var detection_range := 20.0 ## Won't chase beyond this distance
@export var attack_range := 1.8
@export var attack_damage := 10.0
@export var attack_cooldown := 1.0 ## Seconds between hits
@export var path_update_interval := 0.25 ## How often the route is recalculated

@export_group("Crowding")
@export var circle_step := 0.6 ## Radians ahead on the ring to aim for (bigger = faster orbit)
@export var separation_radius := 2.0 ## Enemies closer than this push each other apart
@export var separation_strength := 1.5
@export var circle_range := 6.0 ## Inside this distance, enemies orbit instead of rushing in
@export var circle_strength := 1.0
@export var lunge_interval := Vector2(2.0, 5.0) ## Random seconds between attack lunges
@export var lunge_duration := 1.5 ## How long a lunge lasts

@onready var nav: NavigationAgent3D = $NavigationAgent3D

var target: Node3D
var attack_timer := 0.0
var path_timer := 0.0
var lunge_timer := 0.0
var lunge_left := 0.0
var circle_dir := 1.0


func _ready() -> void:
	add_to_group("enemies")
	target = get_tree().get_first_node_in_group("player")
	circle_dir = 1.0 if randf() > 0.5 else -1.0
	lunge_timer = randf_range(lunge_interval.x, lunge_interval.y)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	attack_timer = max(attack_timer - delta, 0.0)
	path_timer -= delta

	var move_dir := Vector3.ZERO

	if target != null:
		var to_target := target.global_position - global_position
		to_target.y = 0.0
		var dist := to_target.length()

		if dist <= detection_range:
			var lunging := lunge_left > 0.0
			if lunging:
				lunge_left -= delta
			elif dist <= circle_range:
				lunge_timer -= delta
				if lunge_timer <= 0.0:
					lunge_left = lunge_duration
					lunge_timer = randf_range(lunge_interval.x, lunge_interval.y)

			if dist > circle_range or lunging:
				# Chase along the navigation path
				if dist > attack_range:
						move_dir = _path_direction(target.global_position)
			else:
				# Circle: aim for a point a bit further around the ring, snapped to the navmesh
				var from_player := global_position - target.global_position
				from_player.y = 0.0
				var angle := atan2(from_player.z, from_player.x) + circle_step * circle_dir
				var ring := circle_range * 0.7
				var ring_point := target.global_position + Vector3(cos(angle), 0.0, sin(angle)) * ring
				var map := nav.get_navigation_map()
				ring_point = NavigationServer3D.map_get_closest_point(map, ring_point)
				move_dir = _path_direction(ring_point)

				# Still bumped a wall? Orbit the other way for a while
				flip_cooldown -= delta
				if is_on_wall() and flip_cooldown <= 0.0:
					circle_dir *= -1.0
					flip_cooldown = 1.0

			# Face the player
			if dist > 0.1:
				var face := to_target.normalized()
				rotation.y = lerp_angle(rotation.y, atan2(-face.x, -face.z), 10.0 * delta)

			if dist <= attack_range and attack_timer <= 0.0:
				_attack()

	# Push away from other enemies
	var push := Vector3.ZERO
	for other in get_tree().get_nodes_in_group("enemies"):
		if other == self:
			continue
		var offset: Vector3 = global_position - other.global_position
		offset.y = 0.0
		var d := offset.length()
		if d < separation_radius and d > 0.001:
			push += offset.normalized() * (1.0 - d / separation_radius)

	move_dir += push * separation_strength
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	if move_dir.length() > 0.05:
		velocity.x = move_dir.x * move_speed
		velocity.z = move_dir.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed)
		velocity.z = move_toward(velocity.z, 0.0, move_speed)

	move_and_slide()


func _path_direction(dest: Vector3) -> Vector3:
	if path_timer <= 0.0:
		path_timer = path_update_interval
		nav.target_position = dest

	if nav.is_navigation_finished():
		return Vector3.ZERO

	var dir := nav.get_next_path_position() - global_position
	dir.y = 0.0
	if dir.length() < 0.05:
		return Vector3.ZERO
	return dir.normalized()


func _attack() -> void:
	attack_timer = attack_cooldown
	var h := target.get_node_or_null("Health")
	if h and h.has_method("take_damage"):
		h.take_damage(attack_damage)
