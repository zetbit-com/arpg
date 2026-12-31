extends RefCounted
## Small particle effects: sparks, smoke, trails, shards and marks on the ground.

const Shapes := preload("res://scripts/shapes.gd")
const Themes := preload("res://scripts/themes.gd")


static func particles(color: Color, end: Color, count: int, size: float, life: float, shape := "ball") -> CPUParticles3D:
	var dust := CPUParticles3D.new()
	dust.amount = count
	dust.lifetime = life
	dust.mesh = Shapes.mesh(shape)
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(1.25, 1.25, 1.25)   # brighter than white makes it glow
	dust.material_override = paint
	dust.scale_amount_min = size * 0.6
	dust.scale_amount_max = size
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0.1))
	dust.scale_amount_curve = shrink
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, end)
	dust.color_ramp = ramp
	return dust


## Everything flies out at once.
static func burst(world: Node, spot: Vector3, color: Color, end: Color, count: int, speed: float, size: float,
		life := 0.45, fall := 9.0, shape := "ball") -> void:
	var dust := particles(color, end, count, size, life, shape)
	dust.one_shot = true
	dust.explosiveness = 1.0
	dust.direction = Vector3.UP
	dust.spread = 80.0
	dust.initial_velocity_min = speed * 0.4
	dust.initial_velocity_max = speed
	dust.gravity = Vector3.DOWN * fall
	dust.angle_max = 180.0
	dust.position = spot
	dust.finished.connect(dust.queue_free)
	world.add_child(dust)
	dust.emitting = true


## Follows its parent and leaves pieces behind.
static func trail(parent: Node3D, color: Color, end: Color, count: int, size: float, life := 0.35, rise := 1.5) -> CPUParticles3D:
	var dust := particles(color, end, count, size, life)
	dust.local_coords = false
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = size * 0.8
	dust.spread = 180.0
	dust.initial_velocity_max = 0.8
	dust.gravity = Vector3.UP * rise
	parent.add_child(dust)
	return dust


## Lets the last pieces of a trail fade when the thing it follows is gone.
static func let_go(dust: CPUParticles3D, world: Node) -> void:
	if not is_instance_valid(dust) or not dust.is_inside_tree():
		return
	dust.reparent(world)
	dust.emitting = false
	dust.get_tree().create_timer(dust.lifetime + 0.1, false).timeout.connect(dust.queue_free)


const MARK_SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform vec4 color : source_color;
uniform float odd;
// Whole numbers only: with sin() some graphics cards round differently in every square, and the pattern breaks.
float dice(vec2 p) {
	uvec2 n = uvec2(ivec2(round(p))) * uvec2(1597334673u, 3812015801u);
	uint h = (n.x ^ n.y) * 1597334673u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h >> 8u) / 16777216.0;
}
float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p) + (soft(p * 3.5 + odd) - 0.5) * 0.5 + (soft(p * 9.0 + odd) - 0.5) * 0.18;
	ALBEDO = color.rgb;
	ALPHA = color.a * (1.0 - smoothstep(0.55, 0.88, far));
}
"""
static var _mark_shader: Shader


## A mark on the ground with a rough edge, that fades.
static func mark(world: Node, spot: Vector3, radius: float, color: Color, time: float) -> void:
	if _mark_shader == null:
		_mark_shader = Shader.new()
		_mark_shader.code = MARK_SHADER
	var paint := ShaderMaterial.new()
	paint.shader = _mark_shader
	paint.set_shader_parameter("color", color)
	paint.set_shader_parameter("odd", randf() * 50.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.4
	var disc := MeshInstance3D.new()
	disc.mesh = plane
	disc.material_override = paint
	disc.position = Vector3(spot.x, randf_range(0.012, 0.028), spot.z)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(disc)
	var tween := disc.create_tween()
	tween.tween_property(paint, "shader_parameter/color", Color(color, 0.0), time * 0.5).set_delay(time * 0.5)
	tween.tween_callback(disc.queue_free)


## Flames that stand on the ground for a moment, with smoke and a flickering light.
static func ground_fire(world: Node, spot: Vector3, radius: float, time: float) -> void:
	var place := Vector3(spot.x, 0.15, spot.z)
	var fire := particles(Color(1.0, 0.72, 0.18, 0.95), Color(0.95, 0.12, 0.02, 0.0), int(18 + radius * 16), 0.3, 0.6)
	var smoke := particles(Color(0.2, 0.18, 0.18, 0.0), Color(0.3, 0.3, 0.3, 0.0), int(6 + radius * 4), 0.55, 1.6)
	smoke.color_ramp.add_point(0.3, Color(0.22, 0.2, 0.2, 0.32))
	for dust: CPUParticles3D in [fire, smoke]:
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		dust.emission_sphere_radius = radius * 0.8
		dust.direction = Vector3.UP
		dust.spread = 15.0
		dust.initial_velocity_min = 0.6
		dust.initial_velocity_max = 1.6
		dust.gravity = Vector3(0.6, 2.2, 0)
		# Flat on the ground instead of a ball.
		dust.scale.y = 0.12
		dust.local_coords = false
		dust.position = place
		world.add_child(dust)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.15)
	light.omni_range = radius * 2.0 + 3.0
	light.position = place + Vector3.UP
	light.light_energy = 0.0
	world.add_child(light)
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 2.2, 0.3)
	for i in int(time / 0.2):
		tween.tween_property(light, "light_energy", randf_range(1.3, 2.4), 0.2)
	tween.tween_callback(func() -> void:
		fire.emitting = false
		smoke.emitting = false)
	tween.tween_property(light, "light_energy", 0.0, 0.5)
	tween.tween_interval(1.6)
	tween.tween_callback(func() -> void:
		fire.queue_free()
		smoke.queue_free()
		light.queue_free())


## What heat does to the ground: burns grass, melts snow, blackens the rest.
static func scorch(world: Node, spot: Vector3, radius: float) -> void:
	match world.get_map().theme:
		"snow":
			mark(world, spot, radius * 0.9, Color(0.36, 0.38, 0.42, 0.8), 14.0)
			burst(world, spot, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0), 9, 1.8, 0.7, 1.1, -2.5)
		"cave", "lava":
			mark(world, spot, radius * 0.8, Color(0.03, 0.02, 0.02, 0.7), 8.0)
			mark(world, spot, radius * 0.5, Color(1.0, 0.35, 0.05, 0.75), 1.6)
		_:
			mark(world, spot, radius * 0.7, Color(0.09, 0.06, 0.05, 0.6), 8.0)
	var grass := world.get_tree().get_first_node_in_group("grass")
	if grass:
		grass.burn(spot, radius)


## What cold does to the ground: a sheet of ice, and frost on the grass.
static func frost(world: Node, spot: Vector3, radius: float, time := 3.0) -> void:
	mark(world, spot, radius, Color(0.68, 0.90, 1.0, 0.5), time)
	var grass := world.get_tree().get_first_node_in_group("grass")
	if grass:
		grass.freeze(spot, radius)


## A ring that runs over the ground.
static func wave(world: Node, spot: Vector3, radius: float, color: Color, time := 0.3) -> void:
	var paint := _see_through(color)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.86
	torus.outer_radius = 1.0
	torus.ring_segments = 6
	ring.mesh = torus
	ring.material_override = paint
	ring.position = Vector3(spot.x, 0.12, spot.z)
	ring.scale = Vector3.ONE * radius * 0.3
	ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(ring)
	var tween := ring.create_tween().set_parallel()
	tween.tween_property(ring, "scale", Vector3(radius, 1.0, radius), time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(paint, "albedo_color:a", 0.0, time * 1.2)
	tween.chain().tween_callback(ring.queue_free)


## A small zigzag of lightning between two points.
static func spark(world: Node, from: Vector3, to: Vector3) -> void:
	var points := PackedVector3Array([from])
	for i in range(1, 6):
		points.append(from.lerp(to, i / 6.0) + Vector3(randf_range(-0.25, 0.25), randf_range(-0.1, 0.1), randf_range(-0.25, 0.25)))
	points.append(to)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size() - 1:
		var side := (points[i + 1] - points[i]).cross(Vector3.UP).normalized() * 0.06
		for corner: Vector3 in [points[i] - side, points[i] + side, points[i + 1] + side, points[i] - side, points[i + 1] + side, points[i + 1] - side]:
			tool.add_vertex(corner)
	var paint := _see_through(Color(1.6, 1.6, 2.4, 1.0))
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var line := MeshInstance3D.new()
	line.mesh = tool.commit()
	line.material_override = paint
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(line)
	var tween := line.create_tween()
	tween.tween_property(paint, "albedo_color:a", 0.0, 0.22)
	tween.tween_callback(line.queue_free)
	burst(world, to, Color(0.95, 0.97, 1.0), Color(0.5, 0.5, 1.0, 0.1), 6, 5.0, 0.09, 0.25)


## Ice spikes that shoot out of the ground in a circle and sink again.
static func spikes(world: Node, spot: Vector3, radius: float, count: int, height: float, color := Color(0.62, 0.88, 1.0)) -> void:
	for i in count:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + randf_range(-0.3, 0.3)) / count)
		var tall := height * randf_range(0.6, 1.1)
		var spike := MeshInstance3D.new()
		spike.mesh = Shapes.mesh("cone")
		spike.material_override = Shapes.paint(color if i % 2 == 0 else color.lightened(0.3))
		spike.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		spike.position = Vector3(spot.x, -tall, spot.z) + way * radius * randf_range(0.82, 0.98)
		spike.scale = Vector3(tall * 0.32, tall, tall * 0.32)
		# Lean to the outside.
		spike.basis = Basis(Vector3.UP.cross(way).normalized(), 0.35) * spike.basis
		world.add_child(spike)
		var tween := spike.create_tween()
		tween.tween_interval(randf() * 0.06)
		tween.tween_property(spike, "position:y", tall * 0.75, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_interval(0.35)
		tween.tween_property(spike, "position:y", -tall, 0.3)
		tween.tween_callback(spike.queue_free)


## A thin pillar of light, for valuable loot.
static func pillar(parent: Node3D, color: Color, high: float, wide: float) -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 color : source_color;
void fragment() {
	float across = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float up = 1.0 - UV.y * 2.0;
	ALBEDO = color.rgb * 1.6;
	ALPHA = color.a * pow(across, 2.0) * pow(clamp(up, 0.0, 1.0), 1.0) * (0.85 + 0.15 * sin(TIME * 3.0));
}
"""
	# The side of a cylinder uses the upper half of its picture, from top to bottom.
	shader.code = shader.code.replace("1.0 - UV.y * 2.0", "UV.y * 2.0")
	var paint := ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter("color", color)
	var tube := CylinderMesh.new()
	tube.top_radius = wide * 0.75
	tube.bottom_radius = wide
	tube.height = high
	tube.cap_top = false
	tube.cap_bottom = false
	var made := MeshInstance3D.new()
	made.mesh = tube
	made.material_override = paint
	made.position.y = high / 2.0
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(made)


## A footprint or a small cloud of dust, depending on the map.
static func step(world: Node, spot: Vector3, left: bool, way: Vector3) -> void:
	var side := way.cross(Vector3.UP) * (0.16 if left else -0.16)
	var look: Dictionary = Themes.ALL[world.get_map().theme]
	if look.has("print"):
		mark(world, spot + side, 0.17, look.print, 8.0)


static func dust(world: Node, spot: Vector3, count := 8, speed := 2.6) -> void:
	var color: Color = Themes.ALL[world.get_map().theme].dust
	burst(world, Vector3(spot.x, 0.15, spot.z), Color(color, 0.6), Color(color, 0.0), count, speed, 0.34, 0.55, -0.6)


static func flash(world: Node, spot: Vector3, color: Color, far: float, power := 4.0) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = power
	light.omni_range = far
	light.position = spot
	world.add_child(light)
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.25)
	tween.tween_callback(light.queue_free)


static func _see_through(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = color
	return paint
