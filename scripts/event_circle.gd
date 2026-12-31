extends "res://scripts/map_event.gd"
## An altar. F wakes it: a wall of blood closes around it, and monsters come in waves.
## Who is inside cannot leave until they are all dead.

const WALL := """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
uniform float shown = 0.0;
void fragment() {
	float up = 1.0 - UV.y * 2.0;     // the side of a cylinder uses the upper half of its picture
	float flame = sin(UV.x * 75.0 + TIME * 2.3) * 0.5 + sin(UV.x * 163.0 - TIME * 3.7) * 0.3 + sin(UV.x * 31.0 + TIME) * 0.4;
	float high = clamp(up * 1.25 + flame * 0.16, 0.0, 1.0);
	ALBEDO = mix(vec3(0.45, 0.0, 0.02), vec3(1.9, 0.22, 0.10), pow(high, 2.0));
	ALPHA = pow(high, 1.6) * 0.62 * shown;
}
"""
const FLOOR := """
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform float shown = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	float turn = atan(p.y, p.x);
	float lines = 0.0;
	lines += smoothstep(0.012, 0.004, abs(far - 0.97)) + smoothstep(0.010, 0.003, abs(far - 0.62)) + smoothstep(0.010, 0.003, abs(far - 0.24));
	// A star with five points between the rings.
	for (int i = 0; i < 5; i++) {
		float a = float(i) * 1.256637 + TIME * 0.12;
		vec2 from = vec2(cos(a), sin(a)) * 0.62;
		vec2 to = vec2(cos(a + 2.513274), sin(a + 2.513274)) * 0.62;
		vec2 along = to - from;
		float t = clamp(dot(p - from, along) / dot(along, along), 0.0, 1.0);
		lines += smoothstep(0.012, 0.004, distance(p, from + along * t));
	}
	float runes = step(0.78, far) * step(far, 0.90) * step(0.55, fract(turn * 5.0929)) * step(0.35, fract(sin(floor(turn * 5.0929) * 12.7) * 7.0 + far * 24.0));
	float light = clamp(lines + runes * 0.75, 0.0, 1.0);
	ALBEDO = mix(vec3(0.28, 0.0, 0.02), vec3(1.7, 0.20, 0.10), light);
	ALPHA = clamp(light * 0.55 + 0.08, 0.0, 1.0) * step(far, 1.0) * shown;
}
"""

var _wall := ShaderMaterial.new()
var _floor := ShaderMaterial.new()
var _altar := Node3D.new()
var _waves: Array[int] = []
var _wave_left := 0.0
var _caught := false        # the own hero is inside


func _init() -> void:
	title = "Blood Circle"
	color = Color(1.0, 0.16, 0.12)
	hint = "Wake the altar"


func _build() -> void:
	process_physics_priority = 10   # after the heroes have moved
	add_child(_altar)
	var stone := Shapes.paint(Color(0.30, 0.27, 0.31))
	var dark := Shapes.paint(Color(0.20, 0.17, 0.21))
	Shapes.part(_altar, "stick", Vector3(0, 0.12, 0), Vector3(1.25, 0.12, 1.25), dark)
	Shapes.part(_altar, "stick", Vector3(0, 0.36, 0), Vector3(0.95, 0.14, 0.95), stone)
	Shapes.part(_altar, "stick", Vector3(0, 0.80, 0), Vector3(0.36, 0.34, 0.36), dark)
	Shapes.part(_altar, "stick", Vector3(0, 1.18, 0), Vector3(0.62, 0.11, 0.62), stone)
	Shapes.part(_altar, "ball", Vector3(0, 1.27, 0), Vector3(0.48, 0.07, 0.48), Shapes.paint(Color(1.3, 0.10, 0.08), true))
	for i in 5:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 5.0)
		var tall := 0.95 if i % 2 == 0 else 0.7
		var turn := Vector3(way.z, 0, -way.x) * -14.0
		Shapes.part(_altar, "cone", way * 1.15 + Vector3.UP * tall, Vector3(0.17, tall, 0.17), dark, turn)
		Shapes.part(_altar, "stick", way.rotated(Vector3.UP, 0.62) * 1.0 + Vector3.UP * 0.62, Vector3(0.06, 0.14, 0.06), Shapes.paint(Color(0.93, 0.9, 0.8)))
		Shapes.part(_altar, "ball", way.rotated(Vector3.UP, 0.62) * 1.0 + Vector3.UP * 0.83, Vector3(0.05, 0.09, 0.05), Shapes.paint(Color(1.8, 0.9, 0.3), true))
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.6
	light.omni_range = 6.0
	light.position.y = 2.0
	_altar.add_child(light)
	Effects.trail(_altar, Color(1.0, 0.3, 0.2, 0.9), Color(0.6, 0.0, 0.0, 0.0), 9, 0.08, 1.1, 1.0).position.y = 1.4

	var radius: float = Tuning.circle_radius
	for part: Array in [[_wall, WALL], [_floor, FLOOR]]:
		var shader := Shader.new()
		shader.code = part[1]
		part[0].shader = shader
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = 2.4
	tube.radial_segments = 64
	tube.cap_top = false
	tube.cap_bottom = false
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	for part: Array in [[tube, _wall, 1.2], [plane, _floor, 0.05]]:
		var look := MeshInstance3D.new()
		look.mesh = part[0]
		look.material_override = part[1]
		look.position.y = part[2]
		look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		look.name = "Look%d" % (get_child_count())
		look.visible = false
		look.add_to_group("circle_look%d" % id)
		add_child(look)


func _begin() -> void:
	var all := _how_many()
	_waves = [int(all / 3.0), int(all / 3.0), all - 2 * int(all / 3.0)]
	_wave_left = 0.9


func _on_start() -> void:
	super()
	for look: MeshInstance3D in get_tree().get_nodes_in_group("circle_look%d" % id):
		look.visible = true
	create_tween().tween_method(_show, 0.0, 1.0, 0.7)
	Effects.wave(get_parent(), global_position, Tuning.circle_radius, Color(1.8, 0.25, 0.15, 0.95), 0.7)
	get_viewport().get_camera_3d().shake()
	var grass := get_tree().get_first_node_in_group("grass")
	if grass:
		grass.wither(global_position, Tuning.circle_radius)


func _show(part: float) -> void:
	_wall.set_shader_parameter("shown", part)
	_floor.set_shader_parameter("shown", part)


func _physics_process(delta: float) -> void:
	if state != "running":
		return
	_hold_hero()
	if Net.is_client():
		return
	_wave_left -= delta
	var left := monsters_left()
	if _waves.is_empty():
		if left == 0:
			finish()
	elif _wave_left <= 0.0 or (left <= 1 and _wave_left < Tuning.circle_wave_time - 1.5):
		var count: int = _waves.pop_front()
		_wave_left = Tuning.circle_wave_time
		for i in count:
			var elite := _waves.is_empty() and i == 0 and Net.map_level >= Tuning.event_elite_level
			_spawn(_free_place(global_position, 3.0, Tuning.circle_radius - 1.0), "rare" if elite else ("magic" if randf() < 0.12 else "normal"))


## Everybody can come in, nobody can go out.
func _hold_hero() -> void:
	var hero := Net.local_hero
	if not is_instance_valid(hero) or hero.is_dead():
		_caught = false
		return
	var gap := hero.global_position - global_position
	gap.y = 0.0
	var most: float = Tuning.circle_radius - 0.55
	if gap.length() < most - 0.3:
		_caught = true
	elif _caught and gap.length() > most:
		var place := global_position + gap.normalized() * most
		hero.global_position = Vector3(place.x, 0, place.z)


func _on_done() -> void:
	var tween := create_tween()
	tween.tween_method(_show, 1.0, 0.0, 0.8)
	tween.parallel().tween_property(_altar, "position:y", -2.4, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
	Effects.dust(get_parent(), global_position, 18, 4.0)


func _chest_spot() -> Vector3:
	return global_position + Vector3(0, 0, 1.9)


func status() -> String:
	var left := monsters_left()
	return "Blood Circle      %d monster%s" % [left, "" if left == 1 else "s"] + ("      more are coming" if not _waves.is_empty() else "")
