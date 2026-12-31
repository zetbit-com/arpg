extends Node3D
## The end of the map. Press F close to it to travel to a new map.
## With friends, everybody has to press F and stay close.

const Effects := preload("res://scripts/effects.gd")

var hero: Node3D
var _time := 0.0
var _ring: MeshInstance3D
var _used := false
var _warned := false     # told that loot stays behind
var _label := Label3D.new()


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
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 48
	_label.outline_size = 14
	_label.pixel_size = 0.007
	_label.position.y = 2.3
	add_child(_label)


func _process(delta: float) -> void:
	_time += delta
	_ring.scale = Vector3.ONE * (1.0 + sin(_time * 3.0) * 0.06)
	if _used:
		return
	var all := Net.heroes()
	var mine := Net.local_hero
	if not is_instance_valid(mine) or all.is_empty():
		return
	var close := _is_close(mine)
	if not close:
		mine.wants_to_leave = false   # walking away cancels it
		_warned = false
	var ready_heroes := all.filter(func(one: Node3D) -> bool: return one.wants_to_leave and _is_close(one)).size()
	_label.modulate = Color(0.75, 1.0, 0.9) if close else Color(0.75, 1.0, 0.9, 0.55)
	if mine.wants_to_leave and all.size() > 1:
		_label.text = "Waiting for the others  %d/%d\n[F]  Cancel" % [ready_heroes, all.size()]
	elif ready_heroes > 0:
		_label.text = "[F]  Next zone\n%d/%d ready" % [ready_heroes, all.size()]
	else:
		_label.text = "[F]  Next zone"
	if ready_heroes < all.size() or Net.is_client():
		return
	_used = true
	Sound.play("cut")
	Gems.message.emit("A new map")
	Net.next_map()


func _is_close(one: Node3D) -> bool:
	return one.global_position.distance_to(global_position) < Tuning.portal_range and not one.is_dead()


## The own hero pressed F. loot_left: something is still lying here because the bag is full.
func use(loot_left: bool) -> void:
	var mine := Net.local_hero
	if _used or not _is_close(mine):
		return
	if loot_left and not _warned and not mine.wants_to_leave:
		_warned = true
		Gems.message.emit("Your bag is full. Press F again to leave the loot behind")
		return
	mine.wants_to_leave = not mine.wants_to_leave
	Sound.play("socket")


func _glow(color: Color, alpha: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color, alpha)
	return material
