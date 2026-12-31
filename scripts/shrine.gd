extends Node3D
## A shrine at the side of the path. Walking to it gives a random gift for a while, like in Diablo.
## Every player has his own shrines, like chests.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")
const Legendaries := preload("res://scripts/legendaries.gd")

var hero: Node3D
var number := 0
var gift := 0
var _stone: Node3D
var _light: OmniLight3D
var _time := randf() * TAU
var _used := false


func _ready() -> void:
	add_to_group("shrines")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var color: Color = Legendaries.GIFTS[gift][3]
	var rock := Shapes.paint(Color(0.45, 0.44, 0.52))
	Shapes.part(self, "stick", Vector3(0, 0.12, 0), Vector3(0.95, 0.12, 0.95), rock)
	Shapes.part(self, "stick", Vector3(0, 0.45, 0), Vector3(0.42, 0.32, 0.42), rock)
	Shapes.part(self, "stick", Vector3(0, 0.82, 0), Vector3(0.62, 0.08, 0.62), rock)
	_stone = Node3D.new()
	_stone.position.y = 1.6
	add_child(_stone)
	Shapes.part(_stone, "cone", Vector3(0, 0.22, 0), Vector3(0.26, 0.24, 0.26), Shapes.paint(Color(color * 1.5, 1.0), true))
	var below := Shapes.part(_stone, "cone", Vector3(0, -0.22, 0), Vector3(0.26, 0.24, 0.26), Shapes.paint(Color(color * 1.5, 1.0), true))
	below.rotation.x = PI
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.light_energy = 3.0
	_light.omni_range = 6.0
	_light.position.y = 2.0
	add_child(_light)
	Effects.trail(self, Color(color.lightened(0.4), 0.9), Color(color, 0.0), 8, 0.09, 1.1, 1.3).emission_sphere_radius = 0.8


func _process(delta: float) -> void:
	_time += delta
	_stone.rotation.y = _time * 1.4
	_stone.position.y = 1.6 + sin(_time * 2.0) * 0.1
	if not _used and is_instance_valid(hero) and not hero.is_dead() and hero.global_position.distance_to(global_position) < Tuning.shrine_reach:
		_use()


func _use() -> void:
	_used = true
	Net.opened_chests["shrine%d" % number] = true
	remove_from_group("shrines")
	Triggers.give_gift(gift, Tuning.shrine_time)
	Sound.play("level_up")
	var color: Color = Legendaries.GIFTS[gift][3]
	Effects.burst(get_parent(), global_position + Vector3.UP * 1.6, color.lightened(0.5), Color(color, 0.0), 30, 6.0, 0.16, 0.9, 2.0)
	var tween := create_tween().set_parallel()
	tween.tween_property(_stone, "scale", Vector3.ONE * 0.01, 0.3)
	tween.tween_property(_light, "light_energy", 0.0, 0.5)
	tween.chain().tween_callback(_stone.hide)
