extends CharacterBody3D
## A target that stands still, flashes and slides when hit. It cannot die.

const DamageNumber := preload("res://scripts/damage_number.gd")

var _material: StandardMaterial3D
var _flash_tween: Tween


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING

	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.7
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = 0.85
	add_child(shape)

	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.75, 0.25, 0.22)
	_material.emission_enabled = true
	_material.emission = Color.WHITE
	_material.emission_energy_multiplier = 0.0
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.45
	mesh.height = 1.7
	mesh.material = _material
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position.y = 0.85
	add_child(visual)


func _physics_process(delta: float) -> void:
	velocity = velocity.move_toward(Vector3.ZERO, Tuning.knockback_slowdown * delta)
	move_and_slide()
	global_position.y = 0.0


func take_hit(damage: float, push: Vector3) -> void:
	get_parent().add_child(DamageNumber.new().setup(damage, global_position + Vector3.UP * 2.0))
	velocity = push
	if _flash_tween:
		_flash_tween.kill()
	_material.emission_energy_multiplier = 2.0
	_flash_tween = create_tween()
	_flash_tween.tween_property(_material, "emission_energy_multiplier", 0.0, Tuning.hit_flash_time)
