extends Node3D
## A gem or a piece of gear lying on the ground. F pulls it to the hero from a distance.

var item := {}
var _hero: Node3D
var _speed := 6.0
var _time := randf() * TAU
var _gem: MeshInstance3D


func _ready() -> void:
	add_to_group("loot")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var color := Gems.item_color(item)
	var mesh := SphereMesh.new()   # very few sides, so it looks like a cut gem
	mesh.radius = 0.24
	mesh.height = 0.62
	mesh.radial_segments = 6
	mesh.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.6
	mesh.material = material
	_gem = MeshInstance3D.new()
	_gem.mesh = mesh
	if item.kind == "gear":
		var box := BoxMesh.new()
		box.size = Vector3(0.5, 0.28, 0.36)
		box.material = material
		_gem.mesh = box
	add_child(_gem)

	var label := Label3D.new()
	label.text = Gems.item_name(item)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 48
	label.outline_size = 14
	label.pixel_size = 0.007
	label.modulate = color.lightened(0.3)
	label.position.y = 1.25
	add_child(label)


func _process(delta: float) -> void:
	_time += delta
	_gem.position.y = 0.55 + sin(_time * 3.0) * 0.08
	_gem.rotation.y = _time * 1.5
	if _hero == null:
		return
	_speed += 60.0 * delta
	var goal := _hero.get_global_transform_interpolated().origin
	global_position = global_position.move_toward(goal, _speed * delta)
	if global_position.distance_to(goal) < 0.4:
		if Gems.add_item(item):
			Gems.message.emit("Picked up: " + Gems.item_name(item))
			Sound.play("pickup")
			queue_free()
		else:
			_hero = null


func fly_to(hero: Node3D) -> void:
	if _hero:
		return
	if not Gems.has_room(item):
		Gems.message.emit("Your bag is full")
		return
	_speed = 6.0
	_hero = hero
