extends Node3D
## Something that lies on the ground and waits: a shard of ice that bursts when a monster steps on it, or a charged bolt that waits for lightning or an explosion.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")

var stats := {}
var mine := true
var owner_hero: Node3D
var _age := 0.0
var _look := Node3D.new()
var _glow: MeshInstance3D


func _ready() -> void:
	position.y = 0.0
	add_to_group("mines")
	add_child(_look)
	if stats.trigger == "spark":    # a charged bolt
		Shapes.part(_look, "stick", Vector3(0, 0.35, 0), Vector3(0.045, 0.36, 0.045), Shapes.paint(Color(0.45, 0.34, 0.24)), Vector3(12, 0, 8))
		_glow = Shapes.part(_look, "ball", Vector3(0.05, 0.74, 0.06), Vector3.ONE * 0.1, Shapes.paint(Color(1.3, 1.2, 2.3), true))
	else:
		_glow = Shapes.part(_look, "cone", Vector3(0, 0.3, 0), Vector3(0.14, 0.34, 0.14), Shapes.paint(Color(0.62, 0.90, 1.0)), Vector3(6, randf() * 90, -6))
		Shapes.part(_look, "cone", Vector3(0.12, 0.18, 0.06), Vector3(0.09, 0.2, 0.09), Shapes.paint(Color(0.80, 0.96, 1.0)), Vector3(0, 0, -25))
	_look.scale = Vector3(1, 0.1, 1)
	create_tween().tween_property(_look, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > stats.life:
		queue_free()
		return
	if stats.trigger != "step" or _age < 0.5:
		return
	_look.scale = Vector3.ONE * (1.0 + 0.45 * minf((_age - 0.5) / 2.0, 1.0))
	if not mine:
		return
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if enemy.global_position.distance_to(global_position) < 0.7 + enemy.body_radius():
			go_off()
			return


## Shards get up to three times as strong while they wait.
func go_off(part := 1.0) -> void:
	if not is_in_group("mines") or _age < 0.15:
		return
	remove_from_group("mines")
	if mine:
		var made := stats.duplicate()
		if stats.trigger == "step":
			part *= 1.0 + 2.0 * clampf((_age - 0.5) / 2.0, 0.0, 1.0)
		made.merge({"form": "area", "look": "cold" if stats.trigger == "step" else "shock", "damage": stats.damage * part, "delay": 0.0, "depth": 1}, true)
		owner_hero.spawn(made, global_position, Vector3.FORWARD)
	queue_free()
