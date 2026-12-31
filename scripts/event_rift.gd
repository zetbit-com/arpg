extends "res://scripts/map_event.gd"
## A crack that tears open along the path when a hero comes close. Monsters climb out of it.
## You can walk over it. When all of them are dead it closes.

const SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
uniform float grown = 0.0;    // how far it is open
uniform float closed = 0.0;
uniform vec3 color : source_color;
void fragment() {
	float across = abs(UV.y * 2.0 - 1.0);
	float wide = clamp((grown - UV.x) * 9.0, 0.0, 1.0) * (1.0 - closed);
	if (across > wide || UV.x > grown) { discard; }
	float inside = across / max(wide, 0.001);
	float rim = smoothstep(0.62, 0.92, inside);
	float swirl = sin(UV.x * 90.0 + sin(TIME * 1.7 + UV.x * 40.0) * 2.0 - TIME * 2.5) * 0.5 + 0.5;
	vec3 deep = mix(vec3(0.015, 0.0, 0.03), color * 0.35, swirl * (1.0 - inside) * 0.8);
	ALBEDO = mix(deep, color * (1.7 + 0.5 * sin(TIME * 5.0 + UV.x * 60.0)), rim);
	ALPHA = 0.97;
}
"""

var _points := PackedVector3Array()
var _paint := ShaderMaterial.new()
var _grown := 0.04          # a small crack can be seen from the start
var _made := 0
var _count := 0
var _dust_left := 0.0


func _init() -> void:
	title = "The Rift"
	color = Color(0.62, 0.25, 1.0)


func _build() -> void:
	var line: PackedVector3Array = map.path
	var last := mini(index + int(Tuning.rift_length / 2.0), line.size() - 11)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(Net.map_seed) + id
	for i in range(index, last + 1):
		var way: Vector3 = (line[mini(i + 1, line.size() - 1)] - line[i - 1]).normalized().cross(Vector3.UP)
		_points.append(line[i] + way * (sin(i * 0.9) * 0.9 + dice.randf_range(-0.6, 0.6)))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ribbon(tool, _points, 0.95, 0.0, 1.0, dice)
	for i in range(1, _points.size() - 1):   # small cracks to the sides
		if dice.randf() < 0.7:
			var at := float(i) / (_points.size() - 1)
			var side := (_points[i + 1] - _points[i]).normalized().rotated(Vector3.UP, dice.randf_range(0.7, 1.3) * (1.0 if dice.randf() < 0.5 else -1.0))
			_ribbon(tool, PackedVector3Array([_points[i], _points[i] + side * dice.randf_range(0.8, 1.5), _points[i] + side.rotated(Vector3.UP, 0.4) * dice.randf_range(1.8, 2.8)]),
					0.35, at, at + 0.10, dice)
	var shader := Shader.new()
	shader.code = SHADER
	_paint.shader = shader
	_paint.set_shader_parameter("color", color)
	_paint.set_shader_parameter("grown", _grown)
	var crack := MeshInstance3D.new()
	crack.mesh = tool.commit()
	crack.material_override = _paint
	crack.top_level = true
	crack.position = Vector3(0, 0.045, 0)
	crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crack)
	var smoke := Effects.trail(self, Color(color.lightened(0.3), 0.8), Color(color, 0.0), 12, 0.13, 1.2, 1.0)
	smoke.emission_sphere_radius = 0.7
	smoke.name = "Smoke"


## A crooked band on the ground. from and to: which part of the whole crack it is.
func _ribbon(tool: SurfaceTool, points: PackedVector3Array, wide: float, from: float, to: float, dice: RandomNumberGenerator) -> void:
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	for i in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := along.cross(Vector3.UP)
		var half := wide * dice.randf_range(0.65, 1.15) * (0.25 if i == points.size() - 1 or i == 0 else 1.0)
		left.append(points[i] - side * half)
		right.append(points[i] + side * half * dice.randf_range(0.7, 1.2))
	for i in points.size() - 1:
		var a := lerpf(from, to, float(i) / (points.size() - 1))
		var b := lerpf(from, to, float(i + 1) / (points.size() - 1))
		for corner: Array in [[left[i], a, 0.0], [right[i], a, 1.0], [right[i + 1], b, 1.0], [left[i], a, 0.0], [right[i + 1], b, 1.0], [left[i + 1], b, 0.0]]:
			tool.set_uv(Vector2(corner[1], corner[2]))
			tool.add_vertex(corner[0])


func _begin() -> void:
	_count = _how_many()


func _process(delta: float) -> void:
	if state == "waiting":
		if not Net.is_client() and _alive_heroes().any(func(one: Node3D) -> bool: return one.global_position.distance_to(_points[1]) < Tuning.rift_wake):
			start()
		return
	if state != "running" or _grown >= 1.0:
		return
	_grown = minf(_grown + delta / Tuning.rift_time, 1.0)
	_paint.set_shader_parameter("grown", _grown)
	_dust_left -= delta
	if _dust_left <= 0.0:
		_dust_left = 0.22
		var front := _at(_grown)
		Effects.burst(get_parent(), front + Vector3.UP * 0.1, Color(color.lightened(0.4), 0.9), Color(color, 0.0), 7, 4.0, 0.15, 0.6, 5.0)
		Effects.dust(get_parent(), front, 4, 2.0)
		var grass := get_tree().get_first_node_in_group("grass")
		if grass:
			grass.wither(front, 1.3)
	if Net.is_client():
		return
	while _made < int(_count * _grown):
		_made += 1
		var last := _made == _count
		_spawn(_at(_grown) + Vector3(randf_range(-0.7, 0.7), 0, randf_range(-0.7, 0.7)), "rare" if last and Net.map_level >= Tuning.event_elite_level else ("magic" if randf() < 0.12 else "normal"))


func _physics_process(_delta: float) -> void:
	if state == "running" and _grown >= 1.0 and not Net.is_client() and monsters_left() == 0:
		finish()


func _at(part: float) -> Vector3:
	var place := clampf(part, 0.0, 1.0) * (_points.size() - 1)
	var i := mini(int(place), _points.size() - 2)
	return _points[i].lerp(_points[i + 1], place - i)


func _on_start() -> void:
	super()
	$Smoke.emitting = false
	get_viewport().get_camera_3d().shake()


func _on_done() -> void:
	_grown = 1.0
	_paint.set_shader_parameter("grown", 1.2)
	var tween := create_tween()
	tween.tween_method(func(part: float) -> void: _paint.set_shader_parameter("closed", part), 0.0, 1.0, 1.4)
	tween.tween_callback(queue_free)


func _chest_spot() -> Vector3:
	return _points[_points.size() - 1]


func _more_news() -> Array:
	return [_grown]


func _read_more(more: Array) -> void:
	_grown = maxf(_grown, more[0])
	_paint.set_shader_parameter("grown", _grown)
