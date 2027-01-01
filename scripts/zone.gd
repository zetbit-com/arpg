extends Node3D
## Something that stays on the ground and hurts monsters that touch it: a wall of fire, vines, burning oil, a storm.
## `points` are spots relative to the node. Each monster is hit once in every tick.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")

var stats := {}
var mine := true
var owner_hero: Node3D
var points: Array[Vector3] = [Vector3.ZERO]
var thick := 0.9            # how close to a point
var _left := 5.0
var _wait := 0.05
var _flames: Array[CPUParticles3D] = []
var _grown := 0.0
var _lit := false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	position.y = 0.0
	_left = stats.life
	add_to_group("zones")
	if stats.look == "flamewall":
		add_to_group("flame_walls")
		Sound.play("fire_cast")
	elif stats.look == "vines":
		Sound.play("slam")
	elif stats.look == "oil":
		add_to_group("gas")     # fire sets it off
	for i in points.size():
		_show_point(i)


func _show_point(i: int) -> void:
	var world := get_parent()
	match stats.look:
		"flamewall", "fire":
			var flame := Effects.trail(self, Color(1.0, 0.8, 0.3, 0.9), Color(0.95, 0.15, 0.02, 0.0), 12, 0.36, 0.55, 5.0)
			flame.position = points[i] + Vector3.UP * 0.35
			flame.emission_sphere_radius = thick * 0.75
			_flames.append(flame)
			Effects.scorch.call_deferred(world, position + points[i], thick)
		"vines":
			Effects.spikes.call_deferred(world, position + points[i], thick * 0.6, 3, 0.7, Color(0.28, 0.52, 0.20))
			Effects.mark.call_deferred(world, position + points[i], thick, Color(0.16, 0.34, 0.10, 0.6), stats.life)
		"oil":
			Effects.mark.call_deferred(world, position + points[i], thick, Color(0.07, 0.05, 0.09, 0.85), stats.life)


func _physics_process(delta: float) -> void:
	_left -= delta
	_wait -= delta
	if _left <= 0.0:
		for flame in _flames:
			Effects.let_go(flame, get_parent())
		queue_free()
		return
	if _wait > 0.0:
		return
	_wait = stats.every
	if stats.look == "vines":
		for i in points.size():
			if randf() < 0.3:
				Effects.spikes(get_parent(), global_position + points[i], thick * 0.6, 2, 0.8, Color(0.35, 0.60, 0.24))
	if stats.look == "storm":
		_storm()
		return
	if mine and stats.damage > 0.0:
		for enemy in _inside():
			Triggers.strike(enemy, stats, Vector3.ZERO)


func _inside() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(enemy: Node3D) -> bool: return touches(enemy.global_position, enemy.body_radius()))


func touches(spot: Vector3, more := 0.0) -> bool:
	for point in points:
		var gap := global_position + point - spot
		gap.y = 0.0
		if gap.length() < thick + more:
			return true
	return false


## Thunderstorm: a bolt on a monster inside, or just somewhere.
func _storm() -> void:
	var inside := _inside()
	var spot := global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * thick
	if not inside.is_empty() and mine:
		var enemy: Node3D = inside.pick_random()
		spot = enemy.global_position
		for other in inside:
			other.slow(0.6)
			if other.global_position.distance_to(spot) < 1.3 + other.body_radius():
				Triggers.strike(other, stats, Vector3.ZERO)
	Sound.play("lightning")
	Effects.spark(get_parent(), spot + Vector3(0.6, 7.0, -0.6), spot + Vector3.UP * 0.2)
	Effects.burst(get_parent(), spot + Vector3.UP * 0.2, Color(0.95, 0.95, 1.0), Color(0.5, 0.5, 1.0, 0.0), 7, 5.0, 0.12, 0.3)


## Fire touches the oil: it burns from now on.
func light_up() -> void:
	if _lit or stats.look != "oil":
		return
	_lit = true
	remove_from_group("gas")
	var burning := stats.duplicate()
	burning.merge({"form": "zone", "look": "fire", "element": "fire", "damage": stats.damage / stats.base * stats.boom, "every": 0.5, "depth": 1, "life": maxf(_left, 2.0), "power": 2.0}, true)
	Net.local_hero.spawn(burning, global_position, Vector3.FORWARD)
	_left = 0.05
