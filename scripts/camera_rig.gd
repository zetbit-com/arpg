extends Camera3D
## Fixed-angle camera that follows the hero smoothly.

var hero: Node3D
var _focus := Vector3.ZERO
var _shake_left := 0.0


func _ready() -> void:
	# This camera moves every drawn frame, so it does its own smoothing.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_focus = hero.global_position
	_place()
	make_current()


func _process(delta: float) -> void:
	var goal := hero.get_global_transform_interpolated().origin
	_focus = _focus.lerp(goal, 1.0 - exp(-Tuning.camera_follow_speed * delta))
	_place()
	if _shake_left > 0.0:
		_shake_left -= delta
		var power: float = Tuning.shake_strength * maxf(_shake_left / Tuning.shake_time, 0.0)
		position += basis.x * randf_range(-power, power) + basis.y * randf_range(-power, power)


func shake() -> void:
	if Settings.shake:
		_shake_left = Tuning.shake_time


func _place() -> void:
	fov = Tuning.camera_fov
	var offset := Vector3(0, Tuning.camera_height, Tuning.camera_distance)
	var target := _focus + Vector3(0, 0, -Tuning.camera_look_ahead)
	look_at_from_position(target + offset, target, Vector3.UP)
