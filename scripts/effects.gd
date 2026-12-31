extends RefCounted
## Small particle effects: sparks, smoke, trails, shards and marks on the ground.

const Shapes := preload("res://scripts/shapes.gd")


static func _particles(color: Color, end: Color, count: int, size: float, life: float, shape := "ball") -> CPUParticles3D:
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
	var dust := _particles(color, end, count, size, life, shape)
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
	var dust := _particles(color, end, count, size, life)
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


## A flat round mark on the ground that fades.
static func mark(world: Node, spot: Vector3, radius: float, color: Color, time: float) -> void:
	var paint := _see_through(color)
	var disc := Shapes.part(world as Node3D, "stick", Vector3(spot.x, randf_range(0.012, 0.03), spot.z), Vector3(radius, 0.004, radius), paint)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tween := disc.create_tween()
	tween.tween_property(paint, "albedo_color:a", 0.0, time * 0.6).set_delay(time * 0.4)
	tween.tween_callback(disc.queue_free)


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


## Ice spikes that shoot out of the ground in a circle and sink again.
static func spikes(world: Node, spot: Vector3, radius: float, count: int, height: float) -> void:
	for i in count:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + randf_range(-0.3, 0.3)) / count)
		var tall := height * randf_range(0.6, 1.1)
		var spike := MeshInstance3D.new()
		spike.mesh = Shapes.mesh("cone")
		spike.material_override = Shapes.paint(Color(0.62, 0.88, 1.0) if i % 2 == 0 else Color(0.82, 0.95, 1.0))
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
