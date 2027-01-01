extends Node3D
## A slow glowing ball thrown by a boss or a spitter. Rolling goes through it.

const Effects := preload("res://scripts/effects.gd")

var hero: Node3D
var way := Vector3.FORWARD
var damage := 10.0
var element := ""      # "" = physical
var color := Color(1.0, 0.3, 0.45)
var _flown := 0.0


func _ready() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.32
	mesh.height = 0.64
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	mesh.material = material
	var ball := MeshInstance3D.new()
	ball.mesh = mesh
	add_child(ball)
	Effects.trail(self, Color(color, 0.8), Color(color, 0.0), 10, 0.22, 0.3, 0.0)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.5
	light.omni_range = 3.0
	add_child(light)


func _physics_process(delta: float) -> void:
	var step: Vector3 = way * Tuning.boss_orb_speed * delta
	var wall := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(global_position, global_position + step, 1))
	global_position += step
	_flown += step.length()
	if not wall.is_empty() or _flown > 24.0:
		queue_free()
		return
	var gap := hero.global_position - global_position
	gap.y = 0.0
	if gap.length() < 0.72 and not hero.is_dead() and not hero.is_rolling():
		hero.take_hit(damage, element)
		queue_free()
