extends Node3D
## A glowing piece of an element, or of mana. It waits a moment and flies to the hero. Only he sees it.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")

var what := "fire"
var hero: Node3D
var _age := 0.0
var _speed := 2.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var color: Color = hero.magic.COLORS[what]
	Shapes.part(self, "ball", Vector3.ZERO, Vector3.ONE * 0.17, Shapes.paint(Color(color * 2.0, 1.0), true))
	Shapes.part(self, "ball", Vector3.ZERO, Vector3.ONE * 0.3, Effects._see_through(Color(color, 0.35)))
	Effects.trail(self, Color(color.lightened(0.4), 0.9), Color(color, 0.0), 12, 0.12, 0.5, 0.0)
	scale = Vector3.ONE * 0.1
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	_age += delta
	if not is_instance_valid(hero) or hero.is_dead():
		queue_free()
		return
	if _age < 0.6:
		return
	var gap := hero.global_position + Vector3.UP * 0.9 - global_position
	_speed += 40.0 * delta
	if gap.length() < 0.6 or gap.length() < _speed * delta:
		hero.magic.collected(what)
		queue_free()
		return
	global_position += gap.normalized() * _speed * delta
