extends Node3D
## Lightning Rod: an arrow falls from the sky and stays in the ground. Each time other lightning hits a monster
## close to it (see Triggers.strike), it bursts too. Only the rods of the own hero do damage.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")

var stats := {}
var mine := true
var owner_hero: Node3D
var _fall := 0.4
var _left := 8.0
var _rest := 0.0
var _bursts := 0
var _arrow: Node3D
var _glow: MeshInstance3D
var _ring: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	position.y = 0.0
	add_to_group("rods")
	_fall = maxf(stats.delay, 0.05)
	_left = stats.life
	_arrow = Node3D.new()
	add_child(_arrow)
	Shapes.part(_arrow, "stick", Vector3(0, 0.75, 0), Vector3(0.06, 0.75, 0.06), Shapes.paint(Color(0.45, 0.42, 0.55)))
	for i in 3:
		Shapes.part(_arrow, "box", Vector3(0, 0.95 + i * 0.16, 0), Vector3(0.26 - i * 0.05, 0.03, 0.26 - i * 0.05), Shapes.paint(Color(0.80, 0.68, 0.35)))
	_glow = Shapes.part(_arrow, "ball", Vector3(0, 1.58, 0), Vector3.ONE * 0.14, Shapes.paint(Color(1.3, 1.3, 2.2), true))
	_arrow.rotation = Vector3(-0.10, 0, 0.06)
	_arrow.position.y = 9.0
	var torus := TorusMesh.new()
	torus.inner_radius = 0.96
	torus.outer_radius = 1.0
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.material_override = Effects._see_through(Color(stats.color, 0.38))
	_ring.scale = Vector3(stats.blast, 1.0, stats.blast)
	_ring.position.y = 0.05
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


func _physics_process(delta: float) -> void:
	_rest -= delta
	if _fall > 0.0:
		_fall -= delta
		_arrow.position.y = maxf(_fall / maxf(stats.delay, 0.05), 0.0) * 9.0
		if _fall <= 0.0:
			_land()
		return
	_left -= delta
	_glow.scale = Vector3.ONE * (0.14 + 0.03 * sin(_left * 11.0))
	_ring.visible = _left > 1.5 or fmod(_left, 0.3) > 0.12
	if _left <= 0.0:
		go()


func _land() -> void:
	Sound.play("arrow")
	Effects.burst(get_parent(), global_position + Vector3.UP * 0.2, Color(0.9, 0.9, 1.0), Color(0.5, 0.5, 1.0, 0.0), 8, 4.0, 0.12, 0.4)
	_burst(1.0)


## Other lightning is close. All rods of a cast answer, each with its own short pause.
func pulse() -> void:
	if _rest <= 0.0 and _fall <= 0.0 and mine:
		_burst(stats.pulse)
		_bursts += 1
		if _bursts >= stats.bursts:   # used up
			_left = minf(_left, 0.15)


func _burst(part: float) -> void:
	_rest = stats.pulse_wait
	if not mine or not is_instance_valid(owner_hero):
		return
	var made := stats.duplicate()
	made.form = "area"
	made.look = "shock"
	made.damage *= part
	made.delay = 0.0
	made.projectiles = 1
	made.depth = 1
	# A moment later, because this is called while the monsters are counted.
	get_tree().create_timer(0.05, false).timeout.connect(Triggers._cast_now.bind(made, global_position, Vector3.FORWARD, 0, Net.map_seed))


func go() -> void:
	remove_from_group("rods")
	Effects.burst(get_parent(), global_position + Vector3.UP * 0.8, Color(0.8, 0.8, 1.0), Color(0.5, 0.5, 1.0, 0.0), 6, 2.5, 0.12, 0.4)
	queue_free()
