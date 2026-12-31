extends Node3D
## The end of the map. Walk into it to start a new map.

const Effects := preload("res://scripts/effects.gd")

var hero: Node3D
var _time := 0.0
var _ring: MeshInstance3D
var _used := false
var _stepped_out := {}   # heroes who were outside since it opened
var _told := false


func _ready() -> void:
	add_to_group("portal")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var color := Color(0.35, 0.9, 0.75)
	var mesh := TorusMesh.new()
	mesh.inner_radius = 1.05
	mesh.outer_radius = 1.35
	_ring = MeshInstance3D.new()
	_ring.mesh = mesh
	_ring.material_override = _glow(color, 1.0)
	_ring.position.y = 0.15
	add_child(_ring)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	float turn = atan(p.y, p.x) + 5.0 * (1.0 - far) - TIME * 1.8;
	float arms = smoothstep(0.1, 0.8, sin(turn * 3.0) * 0.5 + 0.5);
	vec3 color = mix(vec3(0.05, 0.30, 0.34), vec3(0.35, 1.25, 1.0), arms * (0.4 + far * 0.6));
	color = mix(vec3(1.6, 1.9, 1.7), color, smoothstep(0.0, 0.28, far));
	ALBEDO = color;
	ALPHA = 1.0 - smoothstep(0.93, 1.0, far);
}
"""
	var paint := ShaderMaterial.new()
	paint.shader = shader
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.5
	var swirl := MeshInstance3D.new()
	swirl.mesh = plane
	swirl.material_override = paint
	swirl.position.y = 0.12
	swirl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(swirl)
	Effects.pillar(self, Color(color, 0.7), 4.5, 1.15)
	var rising := Effects.trail(self, Color(0.7, 1.0, 0.9), Color(0.3, 0.9, 0.75, 0.0), 22, 0.1, 1.6, 1.6)
	rising.emission_sphere_radius = 1.1
	Effects.wave(get_parent(), global_position, 4.0, Color(0.6, 1.6, 1.3, 0.9), 0.6)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 3.0
	light.omni_range = 9.0
	light.position.y = 1.5
	add_child(light)


func _process(delta: float) -> void:
	_time += delta
	_ring.scale = Vector3.ONE * (1.0 + sin(_time * 3.0) * 0.06)
	if _used:
		return
	# Everybody has to stand in it. A hero who was here when it opened has to step out first.
	var inside := 0
	var all := Net.heroes()
	for one in all:
		var distance := one.global_position.distance_to(global_position)
		if distance > 2.2:
			_stepped_out[one] = true
		elif distance < 1.5 and _stepped_out.has(one) and not one.is_dead():
			inside += 1
			if one == Net.local_hero and all.size() > 1 and not _told:
				_told = true
				Gems.message.emit("Waiting for everybody to enter the portal")
	if inside < all.size() or Net.is_client():
		return
	_used = true
	Sound.play("cut")
	Gems.message.emit("A new map")
	Net.next_map()


func _glow(color: Color, alpha: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color, alpha)
	return material
