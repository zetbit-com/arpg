extends Node3D
## A banner in the ground. Every hero close to it gets its gifts, friends too.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")

var stats := {}
var mine := true
var owner_hero: Node3D
var _left := 10.0
var _wait := 0.0
var _cloth: Node3D


func _ready() -> void:
	position.y = 0.0
	_left = stats.life
	add_to_group("banners")
	Shapes.part(self, "stick", Vector3(0, 1.3, 0), Vector3(0.05, 1.3, 0.05), Shapes.paint(Color(0.42, 0.28, 0.18)))
	Shapes.part(self, "stick", Vector3(0, 2.45, 0), Vector3(0.04, 0.5, 0.04), Shapes.paint(Color(0.42, 0.28, 0.18)), Vector3(0, 0, 90))
	Shapes.part(self, "cone", Vector3(0, 2.75, 0), Vector3(0.09, 0.18, 0.09), Shapes.paint(Color(0.92, 0.76, 0.35)))
	_cloth = Node3D.new()
	_cloth.position.y = 2.42
	add_child(_cloth)
	Shapes.part(_cloth, "box", Vector3(0, -0.55, 0.03), Vector3(0.44, 0.55, 0.025), Shapes.paint(stats.color))
	Shapes.part(_cloth, "ball", Vector3(0, -0.5, -0.01), Vector3(0.2, 0.2, 0.05), Shapes.paint(Color(0.95, 0.90, 0.75)))
	position.y = 6.0
	create_tween().tween_property(self, "position:y", 0.0, 0.18)
	Sound.play("slam")
	Effects.dust.call_deferred(get_parent(), Vector3(position.x, 0, position.z), 8)
	Effects.mark.call_deferred(get_parent(), Vector3(position.x, 0, position.z), stats.blast, Color(stats.color, 0.28), stats.life)


func _physics_process(delta: float) -> void:
	_left -= delta
	_wait -= delta
	_cloth.rotation.x = 0.12 * sin(_left * 3.0)
	if _left <= 0.0:
		queue_free()
		return
	var hero: Node3D = Net.local_hero
	if _wait <= 0.0 and is_instance_valid(hero) and not hero.is_dead():
		_wait = 0.3
		if hero.global_position.distance_to(global_position) < stats.blast:
			Skills.gain(stats.id, stats.gives, 0.8, Gems.SKILLS[stats.id].name)
