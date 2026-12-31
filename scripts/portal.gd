extends Node3D
## The end of the map. Walk into it to start a new map.

var hero: Node3D
var _time := 0.0
var _ring: MeshInstance3D
var _used := false
var _stepped_out := {}   # heroes who were outside since it opened
var _told := false


func _ready() -> void:
	add_to_group("portal")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var color := Color(0.35, 0.9, 0.75)
	var mesh := TorusMesh.new()
	mesh.inner_radius = 1.05
	mesh.outer_radius = 1.35
	_ring = MeshInstance3D.new()
	_ring.mesh = mesh
	_ring.material_override = _glow(color, 1.0)
	_ring.position.y = 0.15
	add_child(_ring)
	var column := CylinderMesh.new()
	column.top_radius = 1.05
	column.bottom_radius = 1.05
	column.height = 2.6
	var beam := MeshInstance3D.new()
	beam.mesh = column
	beam.material_override = _glow(color, 0.22)
	beam.position.y = 1.3
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 3.0
	light.omni_range = 9.0
	light.position.y = 1.5
	add_child(light)


func _process(delta: float) -> void:
	_time += delta
	_ring.scale = Vector3.ONE * (1.0 + sin(_time * 3.0) * 0.06)
	if _used:
		return
	# Everybody has to stand in it. A hero who was here when it opened has to step out first.
	var inside := 0
	var all := Net.heroes()
	for one in all:
		var distance := one.global_position.distance_to(global_position)
		if distance > 2.2:
			_stepped_out[one] = true
		elif distance < 1.5 and _stepped_out.has(one) and not one.is_dead():
			inside += 1
			if one == Net.local_hero and all.size() > 1 and not _told:
				_told = true
				Gems.message.emit("Waiting for everybody to enter the portal")
	if inside < all.size() or Net.is_client():
		return
	_used = true
	Sound.play("cut")
	Gems.message.emit("A new map")
	Net.next_map()


func _glow(color: Color, alpha: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color, alpha)
	return material
