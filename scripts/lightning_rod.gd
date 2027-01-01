extends Node3D
## Things that stay and answer: Lightning Rod (other lightning), the pillar of Earthshatter (slams and cries), Tempest Bell (melee hits).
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
var _ringing := 0.0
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
	if stats.look == "blade":
		_build_blade()
		return
	if stats.wakes == "slam":
		_build_pillar()
		return
	if stats.wakes == "strike":
		_build_bell()
		return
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


func _build_pillar() -> void:
	var rock := Shapes.paint(Color(0.55, 0.45, 0.36))
	Shapes.part(_arrow, "stone", Vector3(0, 0.7, 0), Vector3(0.5, 0.9, 0.5), rock, Vector3(8, 20, -6))
	Shapes.part(_arrow, "stone", Vector3(0.25, 0.4, 0.2), Vector3(0.35, 0.5, 0.35), rock, Vector3(-10, 50, 14))
	_glow = Shapes.part(_arrow, "stone", Vector3(0, 1.35, 0), Vector3(0.28, 0.45, 0.28), Shapes.paint(Color(0.72, 0.60, 0.46)), Vector3(4, 70, 8))
	_fall = 0.0
	_arrow.scale = Vector3(1, 0.05, 1)
	create_tween().tween_property(_arrow, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Effects.dust.call_deferred(get_parent(), position, 7, 3.0)


## A buried blade breaks out of the ground.
func _build_blade() -> void:
	var steel := Shapes.paint(Color(0.80, 0.84, 0.94))
	Shapes.part(_arrow, "cone", Vector3(0, 0.75, 0), Vector3(0.16, 0.85, 0.05), steel)
	Shapes.part(_arrow, "box", Vector3(0, 0.12, 0), Vector3(0.3, 0.06, 0.08), Shapes.paint(Color(0.82, 0.62, 0.28)))
	_glow = Shapes.part(_arrow, "ball", Vector3(0, 0.12, 0), Vector3.ONE * 0.12, Shapes.paint(Color(1.2, 1.2, 2.2), true))
	_arrow.rotation = Vector3(randf_range(-0.25, 0.25), randf() * TAU, randf_range(-0.25, 0.25))
	_fall = 0.0
	_arrow.scale = Vector3(1, 0.05, 1)
	create_tween().tween_property(_arrow, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_anvil() -> void:
	var iron := Shapes.paint(Color(0.30, 0.31, 0.37))
	Shapes.part(_arrow, "box", Vector3(0, 0.18, 0), Vector3(0.42, 0.18, 0.3), iron)
	Shapes.part(_arrow, "box", Vector3(0, 0.5, 0), Vector3(0.22, 0.2, 0.18), iron)
	Shapes.part(_arrow, "box", Vector3(0, 0.84, 0), Vector3(0.62, 0.17, 0.32), iron)
	Shapes.part(_arrow, "cone", Vector3(-0.85, 0.87, 0), Vector3(0.15, 0.3, 0.2), iron, Vector3(0, 0, 90))
	_glow = Shapes.part(_arrow, "box", Vector3(0, 1.03, 0), Vector3(0.5, 0.04, 0.24), Shapes.paint(Color(2.4, 0.9, 0.2), true))
	_arrow.position.y = 9.0


func _build_bell() -> void:
	if stats.look == "anvil":
		_build_anvil()
		return
	var bronze := Shapes.paint(Color(0.82, 0.58, 0.24))
	Shapes.part(_arrow, "cone", Vector3(0, 0.95, 0), Vector3(0.85, 0.95, 0.85), bronze)
	Shapes.part(_arrow, "ball", Vector3(0, 1.35, 0), Vector3(0.55, 0.5, 0.55), bronze)
	Shapes.part(_arrow, "stick", Vector3(0, 0.12, 0), Vector3(0.92, 0.1, 0.92), Shapes.paint(Color(0.95, 0.74, 0.28)))
	_glow = Shapes.part(_arrow, "ball", Vector3(0, 1.92, 0), Vector3.ONE * 0.16, Shapes.paint(Color(0.95, 0.74, 0.28)))
	_arrow.position.y = 9.0


func _physics_process(delta: float) -> void:
	_rest -= delta
	if _fall > 0.0:
		_fall -= delta
		_arrow.position.y = maxf(_fall / maxf(stats.delay, 0.05), 0.0) * 9.0
		if _fall <= 0.0:
			_land()
		return
	_left -= delta
	if stats.wakes == "shock":
		_glow.scale = Vector3.ONE * (0.14 + 0.03 * sin(_left * 11.0))
	else:
		_arrow.rotation.z = sin(_left * 26.0) * _ringing * 0.16
		_ringing = move_toward(_ringing, 0.0, delta * 2.0)
	if _ring:
		_ring.visible = _left > 1.5 or fmod(_left, 0.3) > 0.12
	if _left <= 0.0:
		go()


func _land() -> void:
	Sound.play("arrow" if stats.wakes == "shock" else "slam")
	Effects.burst(get_parent(), global_position + Vector3.UP * 0.2, Color(0.9, 0.9, 1.0), Color(0.5, 0.5, 1.0, 0.0), 8, 4.0, 0.12, 0.4)
	_burst(1.0)


## Other lightning is close. All rods of a cast answer, each with its own short pause.
func pulse() -> void:
	if _rest <= 0.0 and _fall <= 0.0 and mine:
		_ringing = 1.0
		var part: float = stats.pulse
		if stats.wakes == "strike":
			Sound.play("socket")
			if stats.look == "anvil":
				owner_hero.warrior.add_forged()
			if stats.ruthless > 0.0 and _bursts % 3 == 2:
				part *= 1.0 + stats.ruthless
			if stats.pulse_rage > 0.0:
				Skills.add_rage(stats.pulse_rage)
		_burst(part)
		_bursts += 1
		if _bursts >= stats.bursts:   # used up
			_left = minf(_left, 0.15)


func _burst(part: float) -> void:
	_rest = stats.pulse_wait
	if not mine or not is_instance_valid(owner_hero):
		return
	var made := stats.duplicate()
	made.form = "area"
	made.look = {"shock": "shock", "slam": "quake", "strike": "boom" if stats.look == "anvil" else "ring"}[stats.wakes]
	made.blast = stats.blast * (1.9 if stats.wakes == "slam" else 1.0)
	made.here = false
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
