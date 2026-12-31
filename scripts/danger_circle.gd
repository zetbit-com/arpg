extends Node3D
## A red circle on the ground that fills up, then hurts the hero if he is still inside.

var hero: Node3D
var radius := 3.0
var time := 1.0
var damage := 10.0
var _left := 0.0
var _fill: MeshInstance3D


func _ready() -> void:
	add_to_group("circles")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_left = time
	_disc(Color(1.0, 0.15, 0.08, 0.22), radius, 0.03)
	_fill = _disc(Color(1.0, 0.25, 0.08, 0.45), radius, 0.05)
	_fill.scale = Vector3(0.01, 1, 0.01)


func _physics_process(delta: float) -> void:
	_left -= delta
	var done := clampf(1.0 - _left / time, 0.01, 1.0)
	_fill.scale = Vector3(done, 1, done)
	if _left > 0.0:
		return
	set_physics_process(false)
	Sound.play("explosion")
	var gap := hero.global_position - global_position
	gap.y = 0.0
	if gap.length() < radius + 0.2:
		hero.take_hit(damage)
	var blast := _disc(Color(1.0, 0.6, 0.2, 0.9), radius, 0.1)
	var tween := create_tween()
	tween.tween_property(blast.material_override, "albedo_color:a", 0.0, 0.25)
	tween.tween_callback(queue_free)


func _disc(color: Color, size: float, height: float) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = size
	mesh.bottom_radius = size
	mesh.height = 0.01
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	var disc := MeshInstance3D.new()
	disc.mesh = mesh
	disc.material_override = material
	disc.position.y = height
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	return disc
