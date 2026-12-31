extends Node
## Burns one monster for a few seconds, a little damage at a time.

const Effects := preload("res://scripts/effects.gd")
const TICKS := 6
const EVERY := 0.5

var enemy: Node3D
var damage := 0.0      # all of it together
var _done := 0
var _left := EVERY
var _flames: CPUParticles3D


func _ready() -> void:
	_flames = Effects.trail(enemy, Color(1.0, 0.8, 0.25, 0.9), Color(0.9, 0.2, 0.05, 0.0), 10, 0.22, 0.5, 5.0)
	_flames.position.y = 0.9
	_flames.emission_sphere_radius = enemy.body_radius()


func _exit_tree() -> void:
	if is_instance_valid(_flames):
		_flames.queue_free()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(enemy) or not enemy.is_in_group("enemies"):
		queue_free()
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = EVERY
	_done += 1
	enemy.take_hit(damage / TICKS, Vector3.ZERO)
	if _done >= TICKS:
		queue_free()
