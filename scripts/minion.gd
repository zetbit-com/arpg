extends Node3D
## A helper of a hero: a skeleton that runs and hits, or a ballista that stands and shoots.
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
	if kind == "ballista":
		_build_ballista()
		Effects.dust.call_deferred(get_parent(), position, 6)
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
	health -= damage * (1.0 - Gear.total("minion_guard") / 100.0)
	Effects.burst(get_parent(), global_position + Vector3.UP, Color(1, 1, 0.9), Color(0.6, 0.6, 0.5, 0.0), 4, 3.0, 0.1, 0.3)
	if health <= 0.0:
		go()


## Falls apart.
func go() -> void:
	if not is_in_group("minions"):
		return
	remove_from_group("minions")
	Sound.play("bones" if kind == "skeleton" else "build")
	set_physics_process(false)
	health = 0.0
	Effects.burst(get_parent(), global_position + Vector3.UP * 0.6, Color(0.95, 0.93, 0.85) if kind == "skeleton" else Color(0.6, 0.42, 0.25),
			Color(0.5, 0.5, 0.45, 0.2), 12, 5.0, 0.16, 0.6, 14.0, "stone")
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
	_wait -= delta * pace
	_look_left -= delta
	if _look_left <= 0.0 or not is_instance_valid(_target) or not _target.is_in_group("enemies"):
		_look_left = 0.3
		_target = _find_target()
	if kind == "ballista":
		_shoot()
	else:
		_run(delta, pace)


func _find_target() -> Node3D:
	var best: Node3D = null
	var most: float = stats.range if kind == "ballista" else Tuning.minion_see
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap := enemy.global_position.distance_to(global_position)
		# Skeletons stay close to their master and do not wake sleeping groups.
		if kind != "ballista" and (enemy.global_position.distance_to(owner_hero.global_position) > Tuning.minion_see + 2.0 or not enemy.is_chasing()):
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
		stop = 0.9 + _target.body_radius()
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
		if _wait <= 0.0:
			_wait = stats.every
			var tween := create_tween()
			tween.tween_property(_arm, "rotation:x", 2.6, 0.08)
			tween.tween_property(_arm, "rotation:x", 0.2, 0.09)
			if mine:
				Triggers.strike(_target, stats, gap.normalized() * 2.0)


func _shoot() -> void:
	if _target == null:
		return
	var gap := _target.global_position - global_position
	_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-gap.x, -gap.z), 0.3)
	if _wait > 0.0:
		return
	_wait = stats.every
	Sound.play("crossbow")
	gap.y = 0.0
	owner_hero._throw(stats, global_position + Vector3.UP * 0.9 + gap.normalized() * 0.6, gap.normalized(), null, mine)


func _turn(way: Vector3, delta: float) -> void:
	_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-14.0 * delta))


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
	Shapes.part(_arm, "box", Vector3(0, -0.45, -0.38), Vector3(0.045, 0.02, 0.34), Shapes.paint(Color(0.62, 0.64, 0.68)))


func _build_ballista() -> void:
	var wood := Shapes.paint(Color(0.50, 0.34, 0.20))
	var iron := Shapes.paint(Color(0.55, 0.57, 0.62))
	for i in 3:
		var way := Vector3.BACK.rotated(Vector3.UP, TAU * i / 3.0)
		Shapes.part(_model, "stick", way * 0.3 + Vector3.UP * 0.33, Vector3(0.05, 0.4, 0.05), wood, Vector3(way.z, 0, -way.x) * -32.0)
	Shapes.part(_model, "box", Vector3(0, 0.78, -0.05), Vector3(0.1, 0.07, 0.6), wood)
	for side: float in [-1.0, 1.0]:
		Shapes.part(_model, "stick", Vector3(0.33 * side, 0.82, -0.42), Vector3(0.045, 0.36, 0.045), iron, Vector3(0, 22.0 * side, 90))
	Shapes.part(_model, "stick", Vector3(0, 0.88, -0.2), Vector3(0.035, 0.45, 0.035), Shapes.paint(Color(0.75, 0.6, 0.4)), Vector3(90, 0, 0))
