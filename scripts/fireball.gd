extends Node3D
## Flies straight, explodes on the first monster or wall, and burns everything close by.

const Effects := preload("res://scripts/effects.gd")
const Burning := preload("res://scripts/burning.gd")

var way := Vector3.FORWARD
var mine := true              # false: thrown by another player, it only looks real
var stats := {}               # damage, blast size, supports: see gems.gd
var _flown := 0.0
var _trail: CPUParticles3D
var _pierce_left := 0
var _target: Node3D           # the monster a homing ball follows
var _burned: Array[Node3D] = []   # each ball hurts a monster only once


func _ready() -> void:
	_pierce_left = stats.pierce
	var size := 1.0 if stats.blast > 1.0 else 0.6
	add_child(_ball(0.28 * size, stats.color, 1.0))
	add_child(_ball(0.42 * size, stats.color.darkened(0.2), 0.35))
	if stats.blast > 1.0:
		add_child(_ball(0.16, Color(1.0, 0.95, 0.6), 1.0))
		_trail = Effects.trail(self, Color(1.0, 0.75, 0.2, 0.95), Color(0.8, 0.15, 0.05, 0.0), 26, 0.3)
	else:
		_trail = Effects.trail(self, Color(stats.color.lightened(0.3), 0.9), Color(stats.color, 0.0), 12, 0.13, 0.25, 0.0)
	var light := OmniLight3D.new()
	light.light_color = stats.color
	light.light_energy = 3.0
	light.omni_range = 5.0
	add_child(light)


func _physics_process(delta: float) -> void:
	if stats.homing > 0.0:
		_steer(delta)
	var step: Vector3 = way * Tuning.fireball_speed * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + step, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		# Stay just outside the wall, so the blast is not blocked by it.
		global_position = wall.position - way * 0.1
		_explode()
		_finish()
		return
	global_position += step
	_flown += step.length()
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if _flat_distance(enemy) < stats.catch + enemy.body_radius() - 0.45 and not _burned.has(enemy):
			_explode()
			if _pierce_left <= 0:
				_finish()
				return
			_pierce_left -= 1
			break
	if _flown > Tuning.fireball_range:
		_explode()
		_finish()


## Turns towards a monster in front. Balls from the same cast prefer different monsters.
func _steer(delta: float) -> void:
	if not is_instance_valid(_target) or not _target.is_in_group("enemies") or _burned.has(_target):
		_target = _pick_target()
	if _target == null:
		return
	var gap := _target.global_position - global_position
	gap.y = 0.0
	var most := deg_to_rad(stats.homing) * delta
	way = way.rotated(Vector3.UP, clampf(way.signed_angle_to(gap, Vector3.UP), -most, most))


func _pick_target() -> Node3D:
	var best: Node3D = null
	var best_score := INF
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap := enemy.global_position - global_position
		gap.y = 0.0
		var angle := way.angle_to(gap)
		if gap.length() > 9.0 or angle > 1.2 or _burned.has(enemy):
			continue
		var score := gap.length() + angle * 6.0
		if stats.chased.has(enemy.get_instance_id()):
			score += 100.0
		if score < best_score:
			best_score = score
			best = enemy
	if best:
		stats.chased.append(best.get_instance_id())
	return best


func _explode() -> void:
	if stats.blast > 1.0:
		Sound.play("explosion")
	var hit_something := false
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if _burned.has(enemy) or _flat_distance(enemy) > stats.blast + enemy.body_radius():
			continue
		var target := enemy.global_position
		target.y = global_position.y
		var query := PhysicsRayQueryParameters3D.create(global_position, target, 1)
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		var push := target - global_position
		push = (push.normalized() + way).normalized()
		_burned.append(enemy)
		if not mine:
			continue
		enemy.take_hit(stats.damage, push * stats.knockback, false, stats.element, stats.power)
		if stats.burn > 0.0 and enemy.is_in_group("enemies"):
			var fire := Burning.new()
			fire.enemy = enemy
			fire.damage = stats.damage * stats.burn
			get_parent().add_child(fire)
		hit_something = true
	if hit_something:
		get_viewport().get_camera_3d().shake()

	_show_sparks()
	var blast := _ball(1.0, stats.color, 0.6)
	blast.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	blast.scale = Vector3.ONE * 0.4
	get_parent().add_child(blast)
	blast.global_position = global_position
	var tween := blast.create_tween().set_parallel()
	tween.tween_property(blast, "scale", Vector3.ONE * stats.blast, 0.22) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(blast.material_override, "albedo_color:a", 0.0, 0.25)
	tween.chain().tween_callback(blast.queue_free)


func _show_sparks() -> void:
	var world := get_parent()
	if stats.blast <= 1.0:
		Effects.burst(world, global_position, stats.color.lightened(0.4), Color(stats.color, 0.0), 7, 4.0, 0.1, 0.3)
		return
	Effects.burst(world, global_position, Color(1.0, 0.9, 0.35), Color(1.0, 0.25, 0.05, 0.2), 16, 5.0 + stats.blast * 1.5, 0.22, 0.45)
	Effects.burst(world, global_position, Color(0.3, 0.26, 0.26, 0.6), Color(0.2, 0.2, 0.2, 0.0), 7, 2.2, 0.6, 0.8, -2.0)
	Effects.wave(world, global_position, stats.blast, Color(1.0, 0.7, 0.25, 0.9))
	Effects.mark(world, global_position, stats.blast * 0.55, Color(0.1, 0.06, 0.05, 0.45), 2.5)
	Effects.flash(world, global_position, stats.color, stats.blast * 3.0)


## Gone, but the last flames of its trail stay for a moment.
func _finish() -> void:
	Effects.let_go(_trail, get_parent())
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
