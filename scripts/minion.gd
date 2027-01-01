extends Node3D
## A helper of a hero: a skeleton that throws fire bombs, or (from the skill tree) one that runs and hits.
## The player who made it counts its hits. For the others it only looks real.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")
const MonsterLooks := preload("res://scripts/monster_looks.gd")
const Walk := preload("res://scripts/walk.gd")

var stats := {}
var mine := true
var owner_hero: Node3D
var kind := "skeleton"
var health := 1.0
var _left := 1.0              # time it stays
var _wait := 0.5
var _look_left := 0.0
var _target: Node3D
var _model := Node3D.new()
var _arm: Node3D
var _side := randf() * TAU    # its place around the hero


func _ready() -> void:
	add_to_group("minions")
	kind = stats.look
	_left = stats.life
	health = stats.health
	add_child(_model)
	if kind == "beast":
		_build_beast()
	else:
		_build_skeleton()
	_model.position.y = -1.7
	create_tween().tween_property(_model, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Effects.burst.call_deferred(get_parent(), position + Vector3.UP * 0.2, Color(0.8, 0.9, 0.7), Color(0.4, 0.3, 0.6, 0.0), 12, 4.0, 0.16, 0.5)
	Effects.dust.call_deferred(get_parent(), position, 5)


func is_dead() -> bool:
	return health <= 0.0


## Monsters can hit it.
func take_hit(damage: float) -> void:
	health -= damage * stats.taken * (1.0 - Gear.total("minion_guard") / 100.0)
	Effects.burst(get_parent(), global_position + Vector3.UP, Color(1, 1, 0.9), Color(0.6, 0.6, 0.5, 0.0), 4, 3.0, 0.1, 0.3)
	if health <= 0.0:
		if stats.lingers > 0.0:    # Last Gasp
			health = 1.0e9
			_left = minf(_left, stats.lingers)
			return
		go()


## Falls apart.
func go() -> void:
	if not is_in_group("minions"):
		return
	remove_from_group("minions")
	Sound.play("bones")
	set_physics_process(false)
	health = 0.0
	Effects.burst(get_parent(), global_position + Vector3.UP * 0.6, Color(0.95, 0.93, 0.85),
			Color(0.5, 0.5, 0.45, 0.2), 12, 5.0, 0.16, 0.6, 14.0, "stone")
	var boom: float = stats.bursts_low * 10.0 + (1.5 if kind == "arsonist" else 0.0)
	if mine and boom > 0.0:
		Triggers._later(stats, "boom", "fire", stats.damage * boom, 2.6, global_position)
	if mine:
		Triggers.fire("expire", global_position, null, stats)
	queue_free()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(owner_hero):
		queue_free()
		return
	_left -= delta
	if _left <= 0.0:
		go()
		return
	var pace: float = 1.0 + (Gear.total("minion_speed") / 100.0 if mine else 0.0)
	pace *= stats.pace
	_wait -= delta * pace
	_look_left -= delta
	if _look_left <= 0.0 or not is_instance_valid(_target) or not _target.is_in_group("enemies"):
		_look_left = 0.3
		_target = _find_target()
	_run(delta, pace)


func _find_target() -> Node3D:
	var best: Node3D = null
	var most: float = Tuning.minion_see
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap := enemy.global_position.distance_to(global_position)
		# Skeletons stay close to their master and do not wake sleeping groups.
		if (enemy.global_position.distance_to(owner_hero.global_position) > Tuning.minion_see + 2.0 or not enemy.is_chasing()):
			continue
		if gap < most and _clear(enemy.global_position):
			most = gap
			best = enemy
	return best


func _clear(spot: Vector3) -> bool:
	var up := Vector3.UP * 0.9
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + up, spot + up, 1)).is_empty()


func _run(delta: float, pace: float) -> void:
	var goal := owner_hero.global_position + Vector3.FORWARD.rotated(Vector3.UP, _side) * 2.2
	var stop := 0.4
	if _target:
		goal = _target.global_position
		stop = 0.9 + _target.body_radius() if kind != "arsonist" else stats.range
	elif global_position.distance_to(owner_hero.global_position) > 16.0:
		global_position = owner_hero.global_position
	var gap := goal - global_position
	gap.y = 0.0
	if gap.length() > stop:
		var way := gap
		if not _clear(goal):
			way = get_parent().get_map().next_step(global_position, goal) - global_position
		way.y = 0.0
		way = way.normalized()
		for other: Node3D in get_tree().get_nodes_in_group("minions"):
			var off := global_position - other.global_position
			if other != self and off.length() < 0.9:
				way += off.normalized() * 0.6 if off.length() > 0.01 else Vector3(randf() - 0.5, 0, randf() - 0.5)
		global_position += way.limit_length(1.0) * minf(8.0 * pace * delta, gap.length())
		global_position.y = 0.0
		_turn(way, delta)
	elif _target:
		_turn(gap, delta)
		if _wait <= 0.0 and kind == "arsonist":
			_lob(gap)
		elif _wait <= 0.0:
			_wait = stats.every
			var tween := create_tween()
			if kind == "beast":
				tween.tween_property(_model, "rotation:x", -0.4, 0.08)
				tween.tween_property(_model, "rotation:x", 0.0, 0.12)
			else:
				tween.tween_property(_arm, "rotation:x", 2.6, 0.08)
				tween.tween_property(_arm, "rotation:x", 0.2, 0.09)
			if mine:
				Triggers.strike(_target, stats, gap.normalized() * 2.0)


## Arsonist: throws bombs from a distance.
func _lob(gap: Vector3) -> void:
	_wait = stats.every
	var tween := create_tween()
	tween.tween_property(_arm, "rotation:x", 3.0, 0.1)
	tween.tween_property(_arm, "rotation:x", 0.2, 0.15)
	Sound.play("throw")
	for i: int in stats.projectiles:
		var bomb := stats.duplicate()
		bomb.merge({"form": "area", "look": "grenade", "delay": 0.4, "fuse": 0.0, "projectiles": 1}, true)
		var area := preload("res://scripts/area_hit.gd").new()
		area.stats = bomb
		area.mine = mine
		area.from = global_position + Vector3.UP * 1.3
		area.position = global_position + gap + (Vector3.ZERO if i == 0 else Vector3.FORWARD.rotated(Vector3.UP, TAU * i / stats.projectiles + randf()) * 1.5)
		get_parent().add_child(area)


func _turn(way: Vector3, delta: float) -> void:
	_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-14.0 * delta))


## The looks of the monster that was tamed.
func _build_beast() -> void:
	var it: Dictionary = stats.beast
	var paint := Shapes.new_paint(it.color)
	_model.add_child(MonsterLooks.build(it.look, paint, it.size))
	_arm = Node3D.new()
	_model.add_child(_arm)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.72
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.position.y = 0.06
	ring.material_override = Effects._see_through(Color(0.4, 1.0, 0.5, 0.8))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(ring)


func _build_skeleton() -> void:
	var bone := Shapes.paint(Color(0.93, 0.91, 0.82))
	var body := Node3D.new()
	_model.add_child(body)
	var walk := Walk.new()
	walk.body = body
	_model.add_child(walk)
	for side: float in [-1.0, 1.0]:
		MonsterLooks._limb(body, walk, Vector3(0.13 * side, 0.48, 0), 0.4, 0.065, bone, 0.0 if side > 0 else PI, null, 1.5)
	Shapes.part(body, "stick", Vector3(0, 0.75, 0), Vector3(0.05, 0.28, 0.05), bone)
	for i in 3:
		Shapes.part(body, "ball", Vector3(0, 0.75 + i * 0.13, 0), Vector3(0.17 + i * 0.03, 0.04, 0.13), bone)
	Shapes.part(body, "ball", Vector3(0, 1.28, 0), Vector3(0.23, 0.22, 0.23), bone)
	Shapes.part(body, "box", Vector3(0, 1.12, -0.08), Vector3(0.12, 0.06, 0.1), bone)
	for side: float in [-1.0, 1.0]:
		Shapes.part(body, "ball", Vector3(0.09 * side, 1.3, -0.19), Vector3(0.055, 0.06, 0.04), Shapes.paint(Color(1.3, 0.5, 2.0), true))
	MonsterLooks._limb(body, walk, Vector3(-0.26, 1.02, 0), 0.4, 0.055, bone, 0.0, null, 1.4)
	_arm = MonsterLooks._limb(body, walk, Vector3(0.26, 1.02, 0), 0.4, 0.055, bone, PI, null, 1.4)
	if kind == "arsonist":   # a burning bomb in the hand and a red scarf
		Shapes.part(_arm, "ball", Vector3(0, -0.5, -0.1), Vector3.ONE * 0.13, Shapes.paint(Color(0.25, 0.25, 0.28)))
		Shapes.part(_arm, "ball", Vector3(0, -0.38, -0.1), Vector3.ONE * 0.06, Shapes.paint(Color(2.0, 0.9, 0.2), true))
		Shapes.part(body, "ball", Vector3(0, 1.07, 0), Vector3(0.2, 0.07, 0.19), Shapes.paint(Color(0.85, 0.25, 0.12)))
		return
	Shapes.part(_arm, "box", Vector3(0, -0.45, -0.38), Vector3(0.045, 0.02, 0.34), Shapes.paint(Color(0.62, 0.64, 0.68)))
