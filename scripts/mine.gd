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
	if stats.piece == "trap":
		var iron := Shapes.paint(Color(0.34, 0.35, 0.42))
		Shapes.part(_look, "stick", Vector3(0, 0.07, 0), Vector3(0.36, 0.07, 0.36), iron)
		for k in 6:
			Shapes.part(_look, "cone", Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 6.0) * 0.32 + Vector3.UP * 0.2, Vector3(0.05, 0.13, 0.05), Shapes.paint(Color(0.75, 0.77, 0.84)))
		_glow = Shapes.part(_look, "ball", Vector3(0, 0.18, 0), Vector3.ONE * 0.15, Shapes.paint(Color(Color(stats.color) * 1.8, 1.0), true))
	elif stats.trigger == "spark":    # a charged bolt
		Shapes.part(_look, "stick", Vector3(0, 0.35, 0), Vector3(0.045, 0.36, 0.045), Shapes.paint(Color(0.45, 0.34, 0.24)), Vector3(12, 0, 8))
		_glow = Shapes.part(_look, "ball", Vector3(0.05, 0.74, 0.06), Vector3.ONE * 0.1, Shapes.paint(Color(1.3, 1.2, 2.3), true))
	elif stats.piece == "pustule":
		_glow = Shapes.part(_look, "ball", Vector3(0, 0.22, 0), Vector3(0.3, 0.3, 0.3), Shapes.paint(Color(0.55, 0.78, 0.22)))
		Shapes.part(_look, "ball", Vector3(0.1, 0.44, -0.08), Vector3.ONE * 0.1, Shapes.paint(Color(1.3, 1.7, 0.4), true))
		Shapes.part(_look, "ball", Vector3(-0.2, 0.12, 0.14), Vector3.ONE * 0.15, Shapes.paint(Color(0.48, 0.66, 0.20)))
	elif stats.piece == "spear":
		var lean := Vector3(randf_range(-16, 16), 0, randf_range(-16, 16))
		_glow = Shapes.part(_look, "stick", Vector3(0, 0.42, 0), Vector3(0.035, 0.42, 0.035), Shapes.paint(Color(0.50, 0.36, 0.24)), lean)
		Shapes.part(_look, "cone", Vector3(0, 0.42, 0) + Basis.from_euler(lean * PI / 180.0) * Vector3(0, 0.55, 0), Vector3(0.08, 0.18, 0.05), Shapes.paint(Color(0.82, 0.86, 0.92)), lean)
	elif stats.piece == "caltrop":
		var steel := Shapes.paint(Color(0.66, 0.68, 0.74))
		_glow = Shapes.part(_look, "cone", Vector3(0, 0.2, 0), Vector3(0.06, 0.2, 0.06), steel)
		for k in 3:
			Shapes.part(_look, "stick", Vector3(0, 0.1, 0) + Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 3.0) * 0.12, Vector3(0.03, 0.16, 0.03), steel, Vector3(-65, rad_to_deg(TAU * k / 3.0), 0))
	else:
		_glow = Shapes.part(_look, "cone", Vector3(0, 0.3, 0), Vector3(0.14, 0.34, 0.14), Shapes.paint(Color(0.62, 0.90, 1.0)), Vector3(6, randf() * 90, -6))
		Shapes.part(_look, "cone", Vector3(0.12, 0.18, 0.06), Vector3(0.09, 0.2, 0.09), Shapes.paint(Color(0.80, 0.96, 1.0)), Vector3(0, 0, -25))
	_look.scale = Vector3(1, 0.1, 1)
	create_tween().tween_property(_look, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > stats.life:
		if stats.ends:
			go_off()
		queue_free()
		return
	if not stats.trigger in ["step", "trap"] or _age < 0.5:
		return
	if stats.runs:    # Skitterbots
		var goal: Node3D = null
		var far := 8.0
		for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
			if enemy.global_position.distance_to(global_position) < far:
				far = enemy.global_position.distance_to(global_position)
				goal = enemy
		if goal:
			var way := goal.global_position - global_position
			way.y = 0.0
			global_position += way.normalized() * minf(6.0 * delta, way.length())
			_look.position.y = 0.08 * absf(sin(_age * 22.0))
	if stats.trigger == "step":
		_look.scale = Vector3.ONE * (1.0 + 0.45 * minf((_age - 0.5) / 2.0, 1.0))
	if not mine:
		return
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if enemy.global_position.distance_to(global_position) < (0.7 if stats.trigger == "step" else 1.5) + enemy.body_radius():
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
		if stats.trigger == "trap":
			part *= owner_hero.duel.trap_went_off(stats, global_position)
		made.merge({"form": "area", "look": stats.burst_look if stats.burst_look != "" else ("cold" if stats.trigger == "step" else "shock"), "ends": false, "damage": stats.damage * part, "delay": 0.0, "depth": 1}, true)
		owner_hero.spawn(made, global_position, Vector3.FORWARD)
	queue_free()
