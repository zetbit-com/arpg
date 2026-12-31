extends Node3D
## Strikes the monster you aim at, then leaps to others close to it.

const Effects := preload("res://scripts/effects.gd")

var stats := {}
var way := Vector3.FORWARD
var mine := true   # false: made by another player, it only looks real


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Sound.play("lightning")
	var points := PackedVector3Array([global_position])
	var struck: Array[Node3D] = []
	var target := _first_target()
	while target and struck.size() <= stats.jumps:
		struck.append(target)
		points.append(target.global_position + Vector3.UP * 0.9)
		target = _next_target(target, struck)
	if struck.is_empty():
		points.append(_open_end())
	if not mine:
		_show_bolt(points)
		return
	for i in struck.size():
		var push := (points[i + 1] - points[i]).normalized()
		struck[i].take_hit(stats.damage, push * Tuning.lightning_knockback, false, stats.element, stats.power)
	if not struck.is_empty():
		get_viewport().get_camera_3d().shake()
	_show_bolt(points)


func _first_target() -> Node3D:
	var best: Node3D = null
	var best_score := INF
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap := enemy.global_position - global_position
		gap.y = 0.0
		var angle := way.angle_to(gap)
		if gap.length() > Tuning.lightning_range or (angle > 0.45 and gap.length() > 1.5):
			continue
		var score := gap.length() + angle * 12.0
		if score < best_score and _clear(global_position, enemy):
			best_score = score
			best = enemy
	return best


func _next_target(from: Node3D, struck: Array[Node3D]) -> Node3D:
	var best: Node3D = null
	var best_distance: float = Tuning.lightning_jump_range
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var distance := enemy.global_position.distance_to(from.global_position)
		if distance < best_distance and not struck.has(enemy) \
				and _clear(from.global_position + Vector3.UP * 0.9, enemy):
			best_distance = distance
			best = enemy
	return best


func _clear(from: Vector3, enemy: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, enemy.global_position + Vector3.UP * 0.9, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## With no monster in reach the bolt ends in the air, or at a wall.
func _open_end() -> Vector3:
	var goal := global_position + way * 6.0
	var wall := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(global_position, goal, 1))
	return goal if wall.is_empty() else wall.position


func _show_bolt(points: PackedVector3Array) -> void:
	for i in range(1, points.size()):
		Effects.burst.call_deferred(get_parent(), points[i], Color(0.95, 0.97, 1.0), Color(0.45, 0.5, 1.0, 0.1), 8, 6.0, 0.1, 0.3)
		Effects.mark.call_deferred(get_parent(), points[i], 0.5, Color(0.12, 0.1, 0.25, 0.4), 1.2)
	Effects.flash.call_deferred(get_parent(), points[1], Color(0.6, 0.65, 1.0), 7.0)
	var tween := create_tween().set_parallel()
	for look: Array in [[0.3, Color(0.25, 0.35, 1.0, 0.8)], [0.1, Color(0.95, 0.97, 1.0, 1.0)]]:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.albedo_color = look[1]
		var visual := MeshInstance3D.new()
		visual.mesh = _bolt_mesh(points, look[0])
		visual.material_override = material
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(visual)
		tween.tween_property(material, "albedo_color:a", 0.0, 0.25)
	tween.chain().tween_callback(queue_free)


## A flat zigzag ribbon through all points.
func _bolt_mesh(points: PackedVector3Array, width: float) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = get_instance_id()   # both layers get the same zigzag
	var line := PackedVector3Array()
	for i in points.size() - 1:
		var step := points[i + 1] - points[i]
		var side := step.cross(Vector3.UP).normalized()
		var bends := maxi(int(step.length() / 0.5), 2)
		for k in bends:
			var off := 0.0 if k == 0 else dice.randf_range(-0.28, 0.28)
			line.append(points[i] + step * k / bends + side * off - global_position)
	line.append(points[points.size() - 1] - global_position)
	var ribbon := PackedVector3Array()
	for i in line.size() - 1:
		var side := (line[i + 1] - line[i]).cross(Vector3.UP).normalized() * width / 2.0
		ribbon.append_array([line[i] - side, line[i] + side, line[i + 1] + side,
				line[i] - side, line[i + 1] + side, line[i + 1] - side])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = ribbon
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
