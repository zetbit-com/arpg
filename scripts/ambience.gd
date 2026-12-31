extends Node3D
## Small things in the air around the camera: petals, snow, dust. And darker corners of the screen.

const Effects := preload("res://scripts/effects.gd")

var theme := ""


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	match theme:
		"meadow":
			_air(Color(1.0, 0.95, 0.7, 0.8), 26, 0.05, 7.0, Vector3(0.7, -0.12, 0.25), 0.5)
			_air(Color(1.0, 0.72, 0.8, 0.95), 12, 0.09, 8.0, Vector3(1.0, -0.45, 0.35), 0.5)
		"beach":
			_air(Color(1.0, 0.97, 0.85, 0.7), 22, 0.045, 5.0, Vector3(1.5, 0.0, 0.3), 0.6)
		"snow":
			_air(Color(1.0, 1.0, 1.0, 0.95), 170, 0.075, 6.0, Vector3(0.5, -1.7, 0.25), 0.5)
			_air(Color(1.0, 1.0, 1.0, 0.9), 40, 0.12, 5.0, Vector3(0.8, -2.2, 0.3), 0.4)
		"autumn":
			_air(Color(0.95, 0.50, 0.12, 0.95), 26, 0.1, 7.0, Vector3(1.0, -0.75, 0.35), 0.8)
			_air(Color(0.85, 0.24, 0.10, 0.95), 14, 0.1, 7.0, Vector3(1.1, -0.7, 0.3), 0.8)
		"desert":
			_air(Color(1.0, 0.84, 0.58, 0.55), 60, 0.045, 3.0, Vector3(5.0, -0.1, 0.8), 0.5)
		"swamp":
			_air(Color(1.3, 2.0, 0.6, 0.95), 26, 0.06, 6.0, Vector3(0.1, 0.12, 0.05), 0.9)
		"lava":
			_air(Color(2.4, 0.9, 0.2, 0.95), 55, 0.06, 4.5, Vector3(0.4, 1.3, 0.1), 0.8)
			_air(Color(0.5, 0.46, 0.46, 0.6), 40, 0.06, 7.0, Vector3(0.5, -0.5, 0.2), 0.5)
		"cave":
			_air(Color(0.75, 0.7, 0.65, 0.4), 30, 0.04, 8.0, Vector3(0.1, 0.05, 0.05), 0.2)
			_air(Color(0.5, 2.0, 1.9, 0.95), 14, 0.06, 7.0, Vector3(0.05, 0.12, 0.0), 0.7)
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	var corners := ColorRect.new()
	corners.set_anchors_preset(Control.PRESET_FULL_RECT)
	corners.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment() {
	float far = length((UV - 0.5) * vec2(1.15, 1.0)) * 1.45;
	COLOR = vec4(0.03, 0.02, 0.07, smoothstep(0.62, 1.15, far) * 0.42);
}
"""
	var paint := ShaderMaterial.new()
	paint.shader = shader
	corners.material = paint
	layer.add_child(corners)


func _air(color: Color, count: int, size: float, life: float, wind: Vector3, wild: float) -> void:
	var dust := Effects.particles(Color(color, 0.0), Color(color, 0.0), count, size, life)
	dust.color_ramp.add_point(0.15, color)
	dust.color_ramp.add_point(0.8, color)
	dust.scale_amount_curve = null
	dust.local_coords = false
	dust.preprocess = life
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(17, 3.5, 11)
	dust.direction = wind.normalized()
	dust.spread = 25.0 * wild
	dust.initial_velocity_min = wind.length() * 0.7
	dust.initial_velocity_max = wind.length() * 1.3
	dust.tangential_accel_min = -wild
	dust.tangential_accel_max = wild
	dust.gravity = Vector3.ZERO
	dust.position.y = 4.5
	add_child(dust)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		# The middle of what the camera sees on the ground.
		global_position = camera.global_position + Vector3(0, -Tuning.camera_height, -Tuning.camera_distance)
