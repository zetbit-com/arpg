extends Node3D
## Flies straight, explodes on the first monster or wall, and burns everything close by.

var way := Vector3.FORWARD
var _flown := 0.0


func _ready() -> void:
	add_child(_ball(0.28, Color(1.0, 0.55, 0.12), 1.0))
	add_child(_ball(0.42, Color(1.0, 0.3, 0.05), 0.35))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.15)
	light.light_energy = 3.0
	light.omni_range = 5.0
	add_child(light)


func _physics_process(delta: float) -> void:
	var step: Vector3 = way * Tuning.fireball_speed * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + step, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		# Stay just outside the wall, so the blast is not blocked by it.
		global_position = wall.position - way * 0.1
		_explode()
		return
	global_position += step
	_flown += step.length()
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if _flat_distance(enemy) < Tuning.fireball_catch:
			_explode()
			return
	if _flown > Tuning.fireball_range:
		_explode()


func _explode() -> void:
	set_physics_process(false)
	var hit_something := false
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if _flat_distance(enemy) > Tuning.fireball_blast + 0.45:
			continue
		var target := enemy.global_position
		target.y = global_position.y
		var query := PhysicsRayQueryParameters3D.create(global_position, target, 1)
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		var push := target - global_position
		push = (push.normalized() + way).normalized()
		enemy.take_hit(Tuning.fireball_damage, push * Tuning.fireball_knockback)
		hit_something = true
	if hit_something:
		get_viewport().get_camera_3d().shake()

	var blast := _ball(1.0, Color(1.0, 0.5, 0.1), 0.6)
	blast.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	blast.scale = Vector3.ONE * 0.4
	get_parent().add_child(blast)
	blast.global_position = global_position
	var tween := blast.create_tween().set_parallel()
	tween.tween_property(blast, "scale", Vector3.ONE * Tuning.fireball_blast, 0.22) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(blast.material_override, "albedo_color:a", 0.0, 0.25)
	tween.chain().tween_callback(blast.queue_free)
	queue_free()


func _flat_distance(enemy: Node3D) -> float:
	var gap := enemy.global_position - global_position
	gap.y = 0.0
	return gap.length()


func _ball(radius: float, color: Color, alpha: float) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color, alpha)
	var ball := MeshInstance3D.new()
	ball.mesh = mesh
	ball.material_override = material
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ball
