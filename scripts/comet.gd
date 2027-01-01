extends Node3D
## A big ball of ice that falls on a spot after a moment, hurts everything there and slows it.
## Its position is the spot on the ground.

const Effects := preload("res://scripts/effects.gd")
const HEIGHT := 15.0

var stats := {}
var mine := true   # false: cast by another player, it only looks real
var _ball: MeshInstance3D
var _ring: MeshInstance3D
var _fallen := 0.0
var _trail: CPUParticles3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Sound.play("comet")
	var sphere := SphereMesh.new()
	sphere.radius = 0.85
	sphere.height = 1.7
	var hot: bool = stats.element == "fire"
	sphere.radius *= 0.6 if hot else 1.0
	sphere.height *= 0.6 if hot else 1.0
	_ball = _part(sphere, Color(0.65, 0.88, 1.0, 1.0) if not hot else Color(0.45, 0.20, 0.12, 1.0))
	var glow := SphereMesh.new()
	glow.radius = 1.2
	glow.height = 2.4
	glow.radius *= 0.6 if hot else 1.0
	glow.height *= 0.6 if hot else 1.0
	var halo := _part(glow, Color(0.4, 0.7, 1.0, 0.3) if not hot else Color(1.0, 0.45, 0.1, 0.4))
	halo.reparent(_ball, false)
	var light := OmniLight3D.new()
	light.light_color = Color(0.5, 0.8, 1.0) if not hot else Color(1.0, 0.55, 0.2)
	light.light_energy = 4.0
	light.omni_range = 8.0
	_ball.add_child(light)
	_trail = Effects.trail(_ball, Color(0.9, 0.98, 1.0, 0.9) if not hot else Color(1.0, 0.75, 0.25, 0.9), Color(0.4, 0.7, 1.0, 0.0) if not hot else Color(0.9, 0.15, 0.0, 0.0), 40, 0.6, 0.4, 0.0)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.93
	torus.outer_radius = 1.0
	_ring = _part(torus, Color(0.5, 0.85, 1.0, 0.7) if not hot else Color(1.0, 0.55, 0.2, 0.7))
	_ring.scale = Vector3(stats.blast, 1.0, stats.blast)
	_ring.position.y = 0.06
	_move_ball()


func _physics_process(delta: float) -> void:
	_fallen += delta / (Tuning.comet_fall_time * stats.fall)
	_move_ball()
	if _fallen >= 1.0:
		set_physics_process(false)
		_land()


func _move_ball() -> void:
	var left := 1.0 - minf(_fallen * _fallen, 1.0)
	_ball.position = Vector3(3.0, HEIGHT, -4.0) * left


func _land() -> void:
	var hot: bool = stats.element == "fire"
	Sound.play("explosion")
	if not hot:
		Sound.play("frost")
	var hit_something := false
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies") if mine else []:
		var gap := enemy.global_position - global_position
		gap.y = 0.0
		if gap.length() > stats.blast + enemy.body_radius():
			continue
		# Not through walls.
		var middle := global_position + Vector3.UP
		var query := PhysicsRayQueryParameters3D.create(middle, middle + gap, 1)
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		Triggers.strike(enemy, stats, gap.normalized() * stats.knockback)
		hit_something = true
	if hit_something:
		get_viewport().get_camera_3d().shake()
	var world := get_parent()
	Effects.let_go(_trail, world)
	if hot:
		_burn_up(world)
		return
	Effects.burst(world, global_position + Vector3.UP * 0.3, Color(0.85, 0.97, 1.0), Color(0.5, 0.8, 1.0, 0.5), 22, 6.0 + stats.blast * 1.5, 0.24, 0.7, 14.0, "cone")
	Effects.burst(world, global_position + Vector3.UP * 0.2, Color(0.9, 0.96, 1.0, 0.6), Color(0.8, 0.9, 1.0, 0.0), 10, 3.5, 0.7, 0.7, 0.0)
	Effects.wave(world, global_position, stats.blast * 1.05, Color(0.8, 0.95, 1.0, 0.95), 0.35)
	Effects.frost(world, global_position, stats.blast, 4.0)
	Effects.spikes(world, global_position, stats.blast * 0.55, 8, 0.6)
	Effects.flash(world, global_position + Vector3.UP, Color(0.5, 0.8, 1.0), stats.blast * 3.0, 5.0)
	_ball.visible = false
	_ring.visible = false
	var sphere := SphereMesh.new()
	var blast := _part(sphere, Color(0.6, 0.88, 1.0, 0.7))
	blast.scale = Vector3.ONE * stats.blast
	var tween := create_tween().set_parallel()
	tween.tween_property(blast, "scale", Vector3(2.0, 0.9, 2.0) * stats.blast, 0.2) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(blast.material_override, "albedo_color:a", 0.0, 0.35)
	tween.chain().tween_callback(queue_free)


## A burning rock leaves fire and a black spot.
func _burn_up(world: Node) -> void:
	Effects.burst(world, global_position + Vector3.UP * 0.4, Color(1.0, 0.8, 0.3), Color(0.9, 0.15, 0.0, 0.0), int(10 + stats.blast * 5), 5.0 + stats.blast, 0.34, 0.6)
	Effects.wave(world, global_position, stats.blast, Color(1.9, 0.9, 0.3, 0.95), 0.3)
	Effects.scorch(world, global_position, stats.blast)
	Effects.flash(world, global_position + Vector3.UP, Color(1.0, 0.6, 0.2), stats.blast * 2.5, 4.0)
	queue_free()


func _part(mesh: Mesh, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part
