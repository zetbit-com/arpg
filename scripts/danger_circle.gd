extends Node3D
## A red circle on the ground that fills up, then hurts the hero if he is still inside.

const Effects := preload("res://scripts/effects.gd")
## A clear border, and a fill that grows from the middle.
const SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform float done = 0.0;
uniform vec3 dark = vec3(0.95, 0.10, 0.04);
uniform vec3 bright = vec3(1.7, 0.75, 0.2);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	float line = smoothstep(0.90, 0.93, far) * (1.0 - smoothstep(0.985, 1.0, far));
	float full = 1.0 - smoothstep(done - 0.02, done, far);
	float front = full * smoothstep(done - 0.16, done, far);
	float ticks = step(0.5, fract(atan(p.y, p.x) / 6.28318 * 16.0 + TIME * 0.4)) * smoothstep(0.80, 0.82, far) * (1.0 - smoothstep(0.86, 0.88, far));
	ALBEDO = mix(dark, bright, max(line, front * 0.7));
	ALPHA = (1.0 - smoothstep(0.985, 1.0, far)) * clamp(0.20 + full * 0.28 + line * 0.75 + front * 0.3 + ticks * 0.35, 0.0, 0.95);
}
"""
## Red for fire and physical. The others can be told apart, like in Path of Exile 2.
const COLORS := {"cold": [Color(0.05, 0.35, 0.95), Color(0.5, 1.2, 1.9)], "shock": [Color(0.40, 0.12, 0.95), Color(1.2, 0.9, 2.0)], "chaos": [Color(0.20, 0.55, 0.08), Color(0.8, 1.6, 0.4)]}

var hero: Node3D
var radius := 3.0
var time := 1.0
var damage := 10.0
var element := "fire"  # "" = physical
var _left := 0.0
var _paint := ShaderMaterial.new()


func _ready() -> void:
	add_to_group("circles")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_left = time
	var shader := Shader.new()
	shader.code = SHADER
	_paint.shader = shader
	if COLORS.has(element):
		_paint.set_shader_parameter("dark", COLORS[element][0])
		_paint.set_shader_parameter("bright", COLORS[element][1])
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.material_override = _paint
	ground.position.y = 0.05
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)


func _physics_process(delta: float) -> void:
	_left -= delta
	var done := clampf(1.0 - _left / time, 0.01, 1.0)
	_paint.set_shader_parameter("done", done)
	if _left > 0.0:
		return
	set_physics_process(false)
	Sound.play("explosion")
	var world := get_parent()
	Effects.burst(world, global_position + Vector3.UP * 0.3, Color(1.0, 0.8, 0.3), Color(1.0, 0.2, 0.05, 0.1), 18, 4.0 + radius * 1.6, 0.24, 0.5)
	Effects.wave(world, global_position, radius, Color(1.5, 0.8, 0.3, 0.9))
	Effects.scorch(world, global_position, radius * 0.8)
	var gap := hero.global_position - global_position
	gap.y = 0.0
	if gap.length() < radius + 0.2:
		hero.take_hit(damage, element)
	var blast := _disc(Color(1.3, 0.6, 0.2, 0.7), radius, 0.1)
	var tween := create_tween()
	tween.tween_property(blast.material_override, "albedo_color:a", 0.0, 0.25)
	tween.tween_callback(queue_free)


func _disc(color: Color, size: float, height: float) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = size
	mesh.bottom_radius = size
	mesh.height = 0.01
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	var disc := MeshInstance3D.new()
	disc.mesh = mesh
	disc.material_override = material
	disc.position.y = height
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	return disc
