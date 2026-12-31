extends Node
## Burns or poisons one monster for a few seconds, a little damage at a time. Sits on the monster.

const Effects := preload("res://scripts/effects.gd")
const TICKS := 6

var enemy: Node3D
var damage := 0.0      # all of it together
var poison := false
var shown := true      # only the first one on a monster has a look
var _done := 0
var _left := 0.5
var _look: CPUParticles3D


func _ready() -> void:
	if not shown:
		return
	if poison:
		_look = Effects.trail(enemy, Color(0.65, 1.0, 0.25, 0.85), Color(0.2, 0.55, 0.1, 0.0), 8, 0.15, 0.7, 2.0)
	else:
		_look = Effects.trail(enemy, Color(1.0, 0.8, 0.25, 0.9), Color(0.9, 0.2, 0.05, 0.0), 10, 0.22, 0.5, 5.0)
	_look.position.y = 0.9
	_look.emission_sphere_radius = enemy.body_radius()


func _exit_tree() -> void:
	if is_instance_valid(_look):
		_look.queue_free()


func _physics_process(delta: float) -> void:
	if not enemy.is_in_group("enemies"):
		queue_free()
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = Tuning.poison_time / TICKS
	_done += 1
	if poison:
		Triggers.number_color = Color(0.6, 1.0, 0.35)
	enemy.take_hit(damage / TICKS, Vector3.ZERO)
	Triggers.number_color = Triggers.PLAIN
	if _done >= TICKS:
		queue_free()
