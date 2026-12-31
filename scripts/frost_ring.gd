extends Node3D
## A ring of ice around the hero. Hurts and freezes monsters close by, then slows them.

const Effects := preload("res://scripts/effects.gd")

var stats := {}
var mine := true   # false: made by another player, it only looks real


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Sound.play("frost")
	var hit_something := false
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies") if mine else []:
		var gap := enemy.global_position - global_position
		gap.y = 0.0
		if gap.length() > stats.blast + enemy.body_radius():
			continue
		var query := PhysicsRayQueryParameters3D.create(global_position, global_position + gap, 1)
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		enemy.chill(Tuning.frost_freeze_time, Tuning.frost_slow_time)
		enemy.take_hit(stats.damage, gap.normalized() * Tuning.frost_knockback)
		hit_something = true
	if hit_something:
		get_viewport().get_camera_3d().shake()
	_show_ring()
	var world := get_parent()
	Effects.spikes.call_deferred(world, global_position, stats.blast, 10 + int(stats.blast * 3.0), 0.55)
	Effects.burst.call_deferred(world, global_position + Vector3.DOWN * 0.4, Color(0.95, 1.0, 1.0), Color(0.6, 0.85, 1.0, 0.0), 22, 3.0 + stats.blast * 1.3, 0.13, 0.6, 5.0)
	Effects.mark.call_deferred(world, global_position, stats.blast * 0.95, Color(0.7, 0.92, 1.0, 0.35), 1.4)


func _show_ring() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.55, 0.85, 1.0, 0.8)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.82
	ring.outer_radius = 1.0
	ring.rings = 48
	var disc := CylinderMesh.new()
	disc.top_radius = 0.9
	disc.bottom_radius = 0.9
	disc.height = 0.01
	var disc_material := material.duplicate()
	disc_material.albedo_color.a = 0.25
	var tween := create_tween().set_parallel()
	for part: Array in [[ring, material], [disc, disc_material]]:
		var visual := MeshInstance3D.new()
		visual.mesh = part[0]
		visual.material_override = part[1]
		visual.position.y = -0.6
		visual.scale = Vector3(0.5, 1.0, 0.5)
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(visual)
		tween.tween_property(visual, "scale", Vector3(stats.blast, 1.0, stats.blast), 0.18) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(part[1], "albedo_color:a", 0.0, 0.3).set_delay(0.12)
	tween.chain().tween_callback(queue_free)
