extends Node3D
## The home of heroes with the highest level: the map device, a camp fire, a tent and a training dummy.

const Shapes := preload("res://scripts/shapes.gd")
const Effects := preload("res://scripts/effects.gd")
const Torch := preload("res://scripts/torch.gd")
const MapDevice := preload("res://scripts/map_device.gd")
const StashChest := preload("res://scripts/stash_chest.gd")
const Dummy := preload("res://scripts/training_dummy.gd")

var hero: Node3D
var map: Node3D
var _fire := OmniLight3D.new()
var _time := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var device := MapDevice.new()
	device.position = Vector3(0, 0, -11)
	add_child(device)
	_block(device.position, 1.2)
	_camp_fire(Vector3(-6.5, 0, -4))
	_tent(Vector3(-10.5, 0, -10))
	_banner(Vector3(-3.6, 0, -15.5))
	_banner(Vector3(3.6, 0, -15.5))
	for spot: Vector3 in [Vector3(-4.5, 0, -13), Vector3(4.5, 0, -13), Vector3(10.5, 0, -3)]:
		_light_post(spot)
	_crates(Vector3(11.0, 0, -12.5))
	var chest := StashChest.new()
	chest.position = Vector3(-4.6, 0, 0.5)
	add_child(chest)
	_block(chest.position, 0.8)
	var dummy := Dummy.new()
	dummy.hero = hero
	dummy.map = map
	dummy.position = Vector3(6.0, 0, -5.5)
	get_parent().add_child(dummy)


func _process(delta: float) -> void:
	_time += delta
	_fire.light_energy = 3.4 + sin(_time * 9.0) * 0.4 + sin(_time * 15.7) * 0.3


## Nobody walks through it.
func _block(spot: Vector3, wide: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var round := CylinderShape3D.new()
	round.radius = wide
	round.height = 3.0
	shape.shape = round
	shape.position.y = 1.5
	body.add_child(shape)
	body.position = spot
	add_child(body)


func _camp_fire(spot: Vector3) -> void:
	var place := Node3D.new()
	place.position = spot
	add_child(place)
	for i in 9:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 9.0)
		Shapes.part(place, "stone", way * 0.85 + Vector3.UP * 0.1, Vector3(0.2, 0.17, 0.2), Shapes.paint(Color(0.5, 0.48, 0.5)))
	for i in 3:
		Shapes.part(place, "stick", Vector3(0, 0.18, 0), Vector3(0.08, 0.6, 0.08), Shapes.paint(Color(0.38, 0.24, 0.15)), Vector3(78, i * 60.0, 0))
	var flames := Effects.trail(place, Color(1.0, 0.8, 0.25), Color(0.95, 0.2, 0.03, 0.0), 26, 0.36, 0.7, 4.0)
	flames.position.y = 0.4
	flames.emission_sphere_radius = 0.32
	var sparks := Effects.trail(place, Color(1.0, 0.7, 0.3), Color(1.0, 0.3, 0.1, 0.0), 6, 0.06, 1.8, 1.6)
	sparks.position.y = 0.9
	_fire.light_color = Color(1.0, 0.62, 0.28)
	_fire.omni_range = 12.0
	_fire.position.y = 1.6
	place.add_child(_fire)
	_block(spot, 0.8)
	# Logs to sit on.
	for turn: float in [0.5, 2.3, 4.4]:
		var way := Vector3.FORWARD.rotated(Vector3.UP, turn) * 2.1
		Shapes.part(place, "stick", way + Vector3.UP * 0.22, Vector3(0.22, 0.75, 0.22), Shapes.paint(Color(0.46, 0.31, 0.20)), Vector3(0, rad_to_deg(turn), 90))


func _tent(spot: Vector3) -> void:
	var tent := Node3D.new()
	tent.position = spot
	tent.rotation_degrees.y = 35.0
	add_child(tent)
	var cloth := Shapes.paint(Color(0.72, 0.30, 0.24))
	var pale := Shapes.paint(Color(0.90, 0.82, 0.66))
	for side: float in [-1.0, 1.0]:
		Shapes.part(tent, "box", Vector3(0.95 * side, 1.15, 0), Vector3(0.07, 1.6, 1.9), cloth, Vector3(0, 0, 38.0 * side))
		Shapes.part(tent, "box", Vector3(0.97 * side, 1.18, 0), Vector3(0.075, 1.58, 0.28), pale, Vector3(0, 0, 38.0 * side))
	Shapes.part(tent, "stick", Vector3(0, 2.42, 0), Vector3(0.07, 2.1, 0.07), Shapes.paint(Color(0.42, 0.28, 0.18)), Vector3(90, 0, 0))
	Shapes.part(tent, "box", Vector3(0, 1.0, -1.7), Vector3(1.1, 1.0, 0.05), Shapes.paint(Color(0.30, 0.13, 0.12)))
	Shapes.part(tent, "ball", Vector3(0, 0.15, 0.7), Vector3(0.55, 0.14, 0.95), Shapes.paint(Color(0.35, 0.45, 0.62)))
	_block(spot, 1.7)


func _banner(spot: Vector3) -> void:
	var pole := Shapes.paint(Color(0.40, 0.27, 0.18))
	Shapes.part(self, "stick", spot + Vector3.UP * 1.7, Vector3(0.06, 1.7, 0.06), pole)
	Shapes.part(self, "stick", spot + Vector3(0, 3.2, 0.05), Vector3(0.05, 0.6, 0.05), pole, Vector3(0, 0, 90))
	Shapes.part(self, "box", spot + Vector3(0, 2.35, 0.08), Vector3(0.5, 0.8, 0.03), Shapes.paint(Color(0.36, 0.20, 0.55)))
	Shapes.part(self, "ball", spot + Vector3(0, 2.5, 0.13), Vector3(0.2, 0.2, 0.03), Shapes.paint(Color(0.96, 0.78, 0.32)))


func _light_post(spot: Vector3) -> void:
	Shapes.part(self, "stick", spot + Vector3.UP * 0.9, Vector3(0.07, 0.9, 0.07), Shapes.paint(Color(0.40, 0.27, 0.18)))
	var torch := Torch.new()
	torch.position = spot + Vector3(0, 1.9, -0.1)
	add_child(torch)


func _crates(spot: Vector3) -> void:
	var wood := Shapes.paint(Color(0.58, 0.41, 0.25))
	for part: Array in [[Vector3(0, 0.45, 0), 0.45, 8.0], [Vector3(1.05, 0.38, 0.25), 0.38, -20.0], [Vector3(0.35, 1.2, 0.05), 0.32, 30.0]]:
		Shapes.part(self, "box", spot + part[0], Vector3.ONE * part[1], wood, Vector3(0, part[2], 0))
	_block(spot + Vector3(0.4, 0, 0), 0.9)
