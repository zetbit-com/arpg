extends Node3D
## The map device in the hideout. F opens the window where the host picks the next map (map_window.gd).

const Shapes := preload("res://scripts/shapes.gd")
const Effects := preload("res://scripts/effects.gd")

var _stone: MeshInstance3D
var _ring := Node3D.new()
var _label := Label3D.new()
var _time := 0.0


func _ready() -> void:
	add_to_group("devices")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var rock := Shapes.paint(Color(0.44, 0.42, 0.50))
	var dark := Shapes.paint(Color(0.28, 0.26, 0.34))
	var gold := Shapes.paint(Color(0.93, 0.74, 0.32))
	Shapes.part(self, "stick", Vector3(0, 0.1, 0), Vector3(1.7, 0.1, 1.7), dark)
	Shapes.part(self, "stick", Vector3(0, 0.42, 0), Vector3(0.75, 0.3, 0.75), rock)
	Shapes.part(self, "stick", Vector3(0, 0.82, 0), Vector3(1.15, 0.12, 1.15), rock)
	Shapes.part(self, "stick", Vector3(0, 0.96, 0), Vector3(0.98, 0.03, 0.98), Shapes.paint(Color(0.45, 0.30, 0.95), true))
	Shapes.part(self, "stick", Vector3(0, 0.98, 0), Vector3(0.80, 0.03, 0.80), dark)
	for i in 6:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 6.0)
		Shapes.part(self, "cone", way * 1.45 + Vector3.UP * 0.5, Vector3(0.13, 0.45, 0.13), gold, Vector3(way.z, 0, -way.x) * -12.0)
	add_child(_ring)
	_ring.position.y = 1.9
	for i in 8:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
		Shapes.part(_ring, "box", way * 0.75, Vector3(0.07, 0.07, 0.07), Shapes.paint(Color(1.3, 1.0, 0.45), true), Vector3(45, 45.0 * i, 45))
	_stone = Shapes.part(self, "stone", Vector3(0, 1.9, 0), Vector3(0.32, 0.46, 0.32), Shapes.paint(Color(0.95, 0.65, 1.9), true))
	Effects.trail(self, Color(0.8, 0.65, 1.0, 0.9), Color(0.5, 0.3, 1.0, 0.0), 12, 0.08, 1.4, 1.0).position.y = 1.4
	var light := OmniLight3D.new()
	light.light_color = Color(0.68, 0.50, 1.0)
	light.light_energy = 3.0
	light.omni_range = 7.0
	light.position.y = 2.2
	add_child(light)
	_label.text = "Map Device\n[F]  Choose a map"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 48
	_label.outline_size = 14
	_label.pixel_size = 0.007
	_label.modulate = Color(0.88, 0.80, 1.0)
	_label.position.y = 3.2
	add_child(_label)


func _process(delta: float) -> void:
	_time += delta
	_ring.rotation.y = _time * 0.8
	_stone.rotation.y = -_time * 1.2
	_stone.position.y = 1.9 + sin(_time * 1.8) * 0.08


func use() -> bool:
	if Net.is_client():
		Gems.message.emit("The host opens the maps")
	else:
		Gems.open_window.emit("maps")
	return true
