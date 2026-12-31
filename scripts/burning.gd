extends Node
## Burns one monster for a few seconds, a little damage at a time.

const TICKS := 6
const EVERY := 0.5

var enemy: Node3D
var damage := 0.0      # all of it together
var _done := 0
var _left := EVERY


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
