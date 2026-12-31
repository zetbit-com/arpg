extends Node3D
## Builds the arena, then adds the hero, camera, screen info and monsters.

const Hero := preload("res://scripts/hero.gd")
const Monster := preload("res://scripts/monster.gd")
const Hud := preload("res://scripts/hud.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")

const FLOOR_SHADER := """
shader_type spatial;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 cell = world.xz / 2.0;
	vec2 edge = abs(fract(cell - 0.5) - 0.5) / fwidth(cell);
	float line = 1.0 - clamp(min(edge.x, edge.y), 0.0, 1.0);
	ALBEDO = mix(vec3(0.13, 0.14, 0.17), vec3(0.23, 0.25, 0.30), line);
	ROUGHNESS = 0.95;
}
"""

var _hero: Node3D
var _respawn_left := 0.0


func _ready() -> void:
	_build_light()
	_build_arena()

	_hero = Hero.new()
	add_child(_hero)

	var camera := CameraRig.new()
	camera.hero = _hero
	add_child(camera)

	var hud := Hud.new()
	hud.hero = _hero
	add_child(hud)


func _physics_process(delta: float) -> void:
	_respawn_left -= delta
	if _respawn_left > 0.0 or _hero.is_dead():
		return
	if get_tree().get_nodes_in_group("enemies").size() < Tuning.monster_count:
		_respawn_left = Tuning.monster_respawn_time
		_spawn_monster()


func _spawn_monster() -> void:
	var edge: float = Tuning.arena_size / 2.0 - 1.5
	for attempt in 20:
		var spot := Vector3(randf_range(-edge, edge), 0, randf_range(-edge, edge))
		if spot.distance_to(_hero.global_position) < 9.0 or not _spot_free(spot):
			continue
		var monster := Monster.new()
		monster.hero = _hero
		monster.position = spot
		add_child(monster)
		return


func _spot_free(spot: Vector3) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = 0.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = spot + Vector3.UP
	query.collision_mask = 1 | 4
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _build_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.04, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.8)
	env.ambient_light_energy = 0.6
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)


func _build_arena() -> void:
	var size: float = Tuning.arena_size
	var shader := Shader.new()
	shader.code = FLOOR_SHADER
	var floor_material := ShaderMaterial.new()
	floor_material.shader = shader
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.material_override = floor_material
	add_child(ground)

	var half := size / 2.0
	_add_wall(Vector3(0, 0, -half), Vector3(size + 1, 2.0, 1))
	_add_wall(Vector3(0, 0, half), Vector3(size + 1, 0.6, 1))
	_add_wall(Vector3(-half, 0, 0), Vector3(1, 2.0, size))
	_add_wall(Vector3(half, 0, 0), Vector3(1, 2.0, size))
	_add_wall(Vector3(-8, 0, -8), Vector3(6, 1.6, 1))
	_add_wall(Vector3(9, 0, -6), Vector3(1, 1.6, 6))
	_add_wall(Vector3(-9, 0, 7), Vector3(2, 1.6, 2))
	_add_wall(Vector3(7, 0, 9), Vector3(5, 1.6, 1))


func _add_wall(spot: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.position = spot + Vector3(0, size.y / 2.0, 0)
	# The blocking shape is always tall, even when the wall looks low.
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 4.0, size.z)
	var shape := CollisionShape3D.new()
	shape.shape = box
	wall.add_child(shape)
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.36, 0.34, 0.38)
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	wall.add_child(visual)
	add_child(wall)
