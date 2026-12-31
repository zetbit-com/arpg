extends Camera3D
## Fixed-angle camera that follows the hero smoothly and looks ahead:
## towards monsters that attack, otherwise towards where the hero walks.

var hero: Node3D
var _focus := Vector3.ZERO
var _shake_left := 0.0
var _ahead := Vector3.ZERO
var _way := Vector3.FORWARD
var _look_left := 0.0


func _ready() -> void:
	# This camera moves every drawn frame, so it does its own smoothing.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_focus = hero.global_position
	_ahead = _offset_for(_way)
	_place()
	make_current()


func _process(delta: float) -> void:
	var goal := hero.get_global_transform_interpolated().origin
	_focus = _focus.lerp(goal, 1.0 - exp(-Tuning.camera_follow_speed * delta))
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = 0.1
		_choose_way()
	_ahead = _ahead.lerp(_offset_for(_way), 1.0 - exp(-Tuning.camera_ahead_speed * delta))
	_place()
	if _shake_left > 0.0:
		_shake_left -= delta
		var power: float = Tuning.shake_strength * maxf(_shake_left / Tuning.shake_time, 0.0)
		position += basis.x * randf_range(-power, power) + basis.y * randf_range(-power, power)


func _choose_way() -> void:
	var sum := Vector3.ZERO
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap := enemy.global_position - hero.global_position
		if enemy.is_chasing() and gap.length() < Tuning.camera_fight_range:
			sum += gap.normalized()
	# When they stand all around, no side is better, so the camera stays where it is.
	if sum.length() > 0.8:
		_way = sum.normalized()
	elif sum == Vector3.ZERO and hero.velocity.length() > 2.0:
		_way = hero.velocity.normalized()


func _offset_for(way: Vector3) -> Vector3:
	var up_down: float = Tuning.camera_ahead_up if way.z < 0.0 else Tuning.camera_ahead_down
	return Vector3(way.x * Tuning.camera_ahead_side, 0, way.z * up_down)


func shake() -> void:
	if Settings.shake:
		_shake_left = Tuning.shake_time


func _place() -> void:
	fov = Tuning.camera_fov
	var offset := Vector3(0, Tuning.camera_height, Tuning.camera_distance)
	var target := _focus + _ahead
	look_at_from_position(target + offset, target, Vector3.UP)
