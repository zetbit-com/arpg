extends Label3D
## A number that pops up, floats and fades away. Use: DamageNumber.new().setup(...)

var _start := Vector3.ZERO
var _color := Color(1.0, 0.92, 0.55)


func setup(amount: float, spot: Vector3, color := Color(1.0, 0.92, 0.55)) -> Label3D:
	text = Tuning.short(amount)
	_start = spot + Vector3(randf_range(-0.35, 0.35), 0, 0)
	_color = color
	return self


func _ready() -> void:
	if not Settings.damage_numbers:
		queue_free()
		return
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	render_priority = 10
	outline_render_priority = 9
	font_size = 96
	outline_size = 24
	pixel_size = 0.007 * Tuning.number_size
	modulate = _color
	global_position = _start
	scale = Vector3.ONE * 1.5

	var time: float = Tuning.number_time
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "scale", Vector3.ONE, 0.12)
	tween.tween_property(self, "global_position", _start + Vector3(0, 1.1, 0), time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, time * 0.4).set_delay(time * 0.6)
	tween.tween_property(self, "outline_modulate:a", 0.0, time * 0.4).set_delay(time * 0.6)
	tween.chain().tween_callback(queue_free)
