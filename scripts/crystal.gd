extends Node3D
## One ice crystal of Glacial Bolt. It stands in the way of monsters, and bursts when it is hit often enough or after a while.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")

var stats := {}
var mine := true
var owner_hero: Node3D
var _hits := 3
var _left := 6.0
var _rest := 0.0
var _ice: Node3D
var _age := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	position.y = 0.0
	_hits = stats.hard
	_left = stats.life + randf() * 0.3
	add_to_group("crystals")
	_ice = Node3D.new()
	add_child(_ice)
	var ice := Shapes.paint(Color(0.66, 0.90, 1.0) if stats.look != "earth" else Color(0.55, 0.44, 0.33))
	Shapes.part(_ice, "cone" if stats.look != "earth" else "stone", Vector3(0, 0.95, 0), Vector3(0.42, 1.0, 0.42) * (1.0 if stats.look != "earth" else 1.15), ice, Vector3(4, randf() * 90, -5))
	for side: float in [-1.0, 1.0]:
		Shapes.part(_ice, "cone", Vector3(0.28 * side, 0.45, 0.12 * side), Vector3(0.24, 0.55, 0.24), ice, Vector3(10 * side, 0, -24 * side))
	_ice.scale = Vector3(1, 0.05, 1)
	create_tween().tween_property(_ice, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var body := StaticBody3D.new()   # only monsters walk into it
	body.collision_layer = 8
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var round := CylinderShape3D.new()
	round.radius = 0.5
	round.height = 2.0
	shape.shape = round
	shape.position.y = 1.0
	body.add_child(shape)
	add_child(body)
	Effects.burst.call_deferred(get_parent(), position + Vector3.UP * 0.3, Color(0.85, 0.97, 1.0), Color(0.5, 0.8, 1.0, 0.0), 5, 3.5, 0.14, 0.4)


func _physics_process(delta: float) -> void:
	_rest -= delta
	_age += delta
	_left -= delta
	if _left <= 0.0:
		shatter()


## A hit of the hero close to it.
func crack() -> void:
	if not mine or _rest > 0.0:
		return
	_rest = 0.12
	_hits -= 1
	_ice.rotation.z = randf_range(-0.12, 0.12)
	if _hits <= 0:
		shatter()


func shatter() -> void:
	if not is_in_group("crystals"):
		return
	remove_from_group("crystals")
	if mine and is_instance_valid(owner_hero):
		var made := stats.duplicate()
		made.merge({"form": "area", "look": "cold" if stats.look != "earth" else "quake", "delay": 0.0, "projectiles": 1, "depth": 1}, true)
		get_tree().create_timer(0.04, false).timeout.connect(Triggers._cast_now.bind(made, global_position, Vector3.FORWARD, 0, Net.map_seed))
	queue_free()
