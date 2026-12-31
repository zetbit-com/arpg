extends Node3D
## A torch on the wall. The flame and its light flicker.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")

var _light := OmniLight3D.new()
var _time := randf() * 50.0


func _ready() -> void:
	Shapes.part(self, "stick", Vector3(0, -0.1, 0.12), Vector3(0.05, 0.3, 0.05), Shapes.paint(Color(0.4, 0.26, 0.16)), Vector3(18, 0, 0))
	Shapes.part(self, "stick", Vector3(0, 0.2, 0.22), Vector3(0.11, 0.07, 0.11), Shapes.paint(Color(0.35, 0.34, 0.4)), Vector3(18, 0, 0))
	var flame := Effects.trail(self, Color(1.0, 0.8, 0.25), Color(0.95, 0.2, 0.03, 0.0), 16, 0.17, 0.55, 3.5)
	flame.position = Vector3(0, 0.36, 0.25)
	_light.light_color = Color(1.0, 0.6, 0.25)
	_light.omni_range = 9.0
	_light.omni_attenuation = 1.2
	_light.position = Vector3(0, 0.8, 1.0)
	add_child(_light)


func _process(delta: float) -> void:
	_time += delta
	_light.light_energy = 2.4 + sin(_time * 11.0) * 0.25 + sin(_time * 17.3) * 0.2 + sin(_time * 5.1) * 0.2
