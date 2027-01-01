extends Node3D
## Hits everything around a spot on the ground: once, a few times in a row, or again a moment later.
## `look` decides only what it looks like.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")

const THROWN := ["grenade", "cloud", "gas", "flash", "splat", "voltaic"]
var stats := {}
var mine := true
var from := Vector3.ZERO     # where a grenade or a flask is thrown from
var ignore: Node3D
var _wait := 0.0
var _left := 1
var _all := 0.01             # the whole delay
var _second := false
var _first_size := 0.0
var _thrown: Node3D
var _ring: MeshInstance3D
var _cloud: CPUParticles3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	position.y = 0.0
	_wait = stats.delay + stats.fuse
	_all = maxf(stats.delay, 0.01)      # the flight, after it the fuse burns
	if stats.look in ["grenade", "voltaic", "flash"] and mine:
		add_to_group("grenades")
	if randf() < stats.chance_again:    # Payload
		stats = stats.duplicate()
		stats.again = 1.0
		stats.again_wait = 0.35
	_left = stats.ticks
	if stats.look == "godhammer":
		_drop_hammer()
	if stats.delay + stats.fuse >= 0.3 or stats.curse != "":
		_show_ring()
	if stats.look in THROWN and from != Vector3.ZERO:
		_thrown = Node3D.new()
		add_child(_thrown)
		if stats.look in ["flash", "splat", "voltaic"]:
			Shapes.part(_thrown, "ball", Vector3.ZERO, Vector3.ONE * 0.19, Shapes.paint(Color(stats.color).darkened(0.35)))
			Shapes.part(_thrown, "ball", Vector3(0, 0.19, 0), Vector3.ONE * 0.08, Shapes.paint(Color(Color(stats.color) * 2.0, 1.0), true))
		elif stats.look == "grenade":
			Shapes.part(_thrown, "ball", Vector3.ZERO, Vector3.ONE * 0.2, Shapes.paint(Color(0.25, 0.25, 0.28)))
			Shapes.part(_thrown, "ball", Vector3(0, 0.2, 0), Vector3.ONE * 0.08, Shapes.paint(Color(2.0, 0.9, 0.2), true))
		elif stats.look == "gas" and stats.id != "gasgrenade":   # an arrow with a green head
			Shapes.part(_thrown, "stick", Vector3.ZERO, Vector3(0.04, 0.5, 0.04), Shapes.paint(Color(0.55, 0.4, 0.25)), Vector3(90, 0, 0))
			Shapes.part(_thrown, "ball", Vector3(0, 0, -0.5), Vector3.ONE * 0.16, Shapes.paint(Color(0.9, 1.6, 0.3), true))
		else:
			Shapes.part(_thrown, "ball", Vector3.ZERO, Vector3.ONE * 0.2, Shapes.paint(Color(0.45, 0.9, 0.25)))
			Shapes.part(_thrown, "stick", Vector3(0, 0.2, 0), Vector3(0.07, 0.1, 0.07), Shapes.paint(Color(0.8, 0.85, 0.8)))
		_fly()


## Hammer of the Gods: it can be seen falling.
func _drop_hammer() -> void:
	var tool := Node3D.new()
	add_child(tool)
	var gold := Shapes.paint(Color(1.9, 1.4, 0.5), true)
	Shapes.part(tool, "box", Vector3(0, 1.0, 0), Vector3(1.7, 1.0, 1.1), Shapes.paint(Color(0.85, 0.66, 0.30)))
	Shapes.part(tool, "box", Vector3(0, 1.0, 0), Vector3(1.75, 0.25, 1.15), gold)
	Shapes.part(tool, "stick", Vector3(0, 4.2, 0), Vector3(0.22, 2.4, 0.22), Shapes.paint(Color(0.50, 0.34, 0.20)))
	tool.position.y = 16.0
	var tween := tool.create_tween()
	tween.tween_interval(maxf(stats.delay - 0.28, 0.0))
	tween.tween_property(tool, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _thrown:
		_fly()
	if _wait > 0.0:
		return
	if _thrown:
		_thrown.queue_free()
		_thrown = null
	if _ring and stats.ticks == 1:
		_ring.visible = false
	if stats.look == "gas" and _left <= 0:   # burned
		set_physics_process(false)
		if _cloud:
			Effects.let_go(_cloud, get_parent())
		queue_free()
		return
	_hit()
	if stats.grow > 0.0 and _cloud:   # the gas spreads, up to 80% wider
		if _first_size == 0.0:
			_first_size = stats.blast
			stats = stats.duplicate()
		stats.blast = minf(stats.blast + _first_size * stats.grow * stats.every, _first_size * 1.8)
		_cloud.emission_sphere_radius = stats.blast * 0.85
		if _ring:
			_ring.scale = Vector3(stats.blast, 1.0, stats.blast)
	_left -= 1
	if _left > 0:
		_wait = stats.every
	elif stats.again > 0.0 and not _second:
		_second = true
		_wait = stats.again_wait
		_left = 1
		stats = stats.duplicate()
		stats.damage *= stats.again
		stats.blast *= 1.2
		if stats.look in ["quake", "fissure"]:
			Effects.mark(get_parent(), global_position, stats.blast * 0.8, Color(1.0, 0.45, 0.12, 0.55), stats.again_wait * 1.2)
	else:
		set_physics_process(false)
		if _cloud:
			Effects.let_go(_cloud, get_parent())
		queue_free()


## In a high curve from the hand to the spot.
func _fly() -> void:
	var done := clampf(1.0 - (_wait - stats.fuse) / _all, 0.0, 1.0)
	_thrown.global_position = from.lerp(global_position, done) + Vector3.UP * sin(done * PI) * 3.2
	_thrown.rotation = Vector3(done * 9.0, done * 5.0, 0)
	if done >= 1.0:   # it lies there and glows
		_thrown.global_position.y = 0.2
		_thrown.scale = Vector3.ONE * (1.0 + 0.25 * absf(sin(_wait * 14.0)))
	if stats.look == "gas" and stats.id != "gasgrenade":   # the point of the arrow leads
		var way := global_position - from
		_thrown.rotation = Vector3(lerpf(0.8, -0.9, done), atan2(-way.x, -way.z), 0)


## Fire reached the gas: all of it explodes at once.
func light_up() -> void:
	if stats.look in ["grenade", "voltaic", "flash"]:
		_wait = minf(_wait, 0.06)
		return
	if not mine or stats.boom <= 0.0 or _cloud == null or _left <= 0:
		return
	_left = 0
	remove_from_group("gas")
	Triggers._later(stats, "boom", "fire", stats.damage / stats.base * stats.boom, stats.blast * 1.15, global_position)
	Net.local_hero.end_cloud(self)
	_wait = 0.1


func _hit() -> void:
	_show()
	if not mine:
		return
	for crystal: Node3D in get_tree().get_nodes_in_group("crystals"):
		if not stats.id in ["glacial", "frostwall"] and crystal.global_position.distance_to(global_position) < stats.blast + 0.5:
			crystal.crack()
	if stats.cluster > 0:
		for i: int in stats.cluster:
			var small := stats.duplicate()
			var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / stats.cluster + 0.3)
			small.merge({"cluster": 0, "depth": 1, "damage": stats.damage * 0.4, "blast": stats.blast * 0.7, "delay": 0.35, "fuse": 0.15 + 0.03 * i, "thrown_from": global_position + Vector3.UP * 0.3}, true)
			Net.local_hero.spawn.call_deferred(small, Net.local_hero._before_wall(global_position, way * randf_range(2.2, 3.4)), way)
	if not stats.pool.is_empty() and stats.look == "splat":
		Net.local_hero.make_pool.call_deferred(stats, global_position)
	var shake := false
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap := enemy.global_position - global_position
		gap.y = 0.0
		if enemy == ignore or gap.length() > stats.blast + enemy.body_radius():
			continue
		# Not through walls.
		var middle := global_position + Vector3.UP
		if gap.length() > 0.1 and not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(middle, middle + gap, 1)).is_empty():
			continue
		if stats.form == "line":   # many small areas in a row, but each monster is hit once
			if stats.chased.has(enemy.get_instance_id()):
				continue
			stats.chased.append(enemy.get_instance_id())
		if stats.curse != "":
			preload("res://scripts/occult.gd").curse(enemy, stats)
			continue
		if stats.boom > 0.0 and enemy.ailments.is_burning():
			light_up.call_deferred()
		Triggers.strike(enemy, stats, gap.normalized() * stats.knockback)
		shake = true
	if shake and stats.ticks == 1:
		get_viewport().get_camera_3d().shake()


func _show_ring() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.0
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.material_override = Effects._see_through(Color(stats.color, 0.55))
	_ring.scale = Vector3(stats.blast, 1.0, stats.blast)
	_ring.position.y = 0.06
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


func _show() -> void:
	var world := get_parent()
	var here := global_position
	var wide: float = stats.blast
	var color: Color = stats.color
	match stats.look:
		"quake", "fissure":
			var big: bool = stats.look == "quake"
			Sound.play("slam" if big else "hit")
			var rock := Color(0.95, 0.42, 0.12) if stats.element == "fire" else Color(0.52, 0.42, 0.34)
			Effects.spikes(world, here, wide * 0.75, 9 if big else 3, 0.75 if big else 0.65, rock)
			Effects.burst(world, here + Vector3.UP * 0.2, rock.lightened(0.3), rock, 14 if big else 5, 7.0, 0.2, 0.6, 16.0, "stone")
			if big:
				Effects.wave(world, here, wide, Color(1.3, 1.0, 0.7, 0.9), 0.3)
				Effects.dust(world, here, 14, 4.5)
			if stats.element == "fire":
				Effects.scorch(world, here, wide * 0.8)
			else:
				Effects.mark(world, here, wide * 0.8, Color(0.1, 0.07, 0.05, 0.5), 3.0)
		"boom", "grenade":
			Sound.play("explosion")
			Effects.burst(world, here + Vector3.UP * 0.4, Color(1.0, 0.9, 0.35), Color(1.0, 0.25, 0.05, 0.2), int(8 + wide * 5), 5.0 + wide * 1.5, 0.24, 0.45)
			Effects.burst(world, here + Vector3.UP * 0.4, Color(0.3, 0.26, 0.26, 0.6), Color(0.2, 0.2, 0.2, 0.0), 6, 2.2, 0.6, 0.8, -2.0)
			Effects.wave(world, here, wide, Color(1.6, 0.9, 0.3, 0.9))
			Effects.scorch(world, here, wide)
			Effects.flash(world, here + Vector3.UP, Color(1.0, 0.55, 0.15), wide * 3.0)
		"rain":
			Sound.play("arrow")
			for i in 6:
				var spot := here + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * wide
				_falling_arrow(world, spot)
		"spin":
			Effects.wave(world, here + Vector3.UP * 0.6, wide, Color(1.1, 1.2, 1.5, 0.55), 0.2)
			if randf() < 0.3:
				Effects.dust(world, here, 3, 3.0)
		"gore":
			Effects.burst(world, here + Vector3.UP * 0.6, Color(1.0, 0.15, 0.1), Color(0.5, 0.0, 0.0, 0.3), 16, 8.0, 0.2, 0.5, 14.0)
			Effects.wave(world, here, wide, Color(1.5, 0.2, 0.2, 0.9), 0.25)
			Effects.mark(world, here, wide * 0.7, Color(0.4, 0.02, 0.02, 0.5), 2.5)
		"moon":
			Sound.play("frost")
			for i in 2:
				Effects.spark(world, here + Vector3(0.2 * i, 8.0, -0.5), here + Vector3(0.2 * i, 0.1, 0))
			Effects.burst(world, here + Vector3.UP * 0.3, Color(0.92, 0.96, 1.0), Color(0.6, 0.75, 1.0, 0.0), 12, 5.0, 0.15, 0.5)
			Effects.wave(world, here, wide, Color(1.1, 1.3, 1.8, 0.95), 0.3)
			Effects.flash(world, here + Vector3.UP, Color(0.7, 0.8, 1.0), wide * 3.0)
		"ring":
			Effects.wave(world, here + Vector3.UP * 0.3, wide, Color(1.7, 1.3, 0.5, 0.95), 0.32)
			Effects.wave(world, here + Vector3.UP * 0.3, wide * 0.65, Color(1.6, 1.4, 0.8, 0.7), 0.28)
		"sick":
			Sound.play("poison")
			Effects.burst(world, here + Vector3.UP * 0.6, Color(0.6, 1.0, 0.65), Color(0.2, 0.5, 0.3, 0.0), 14, 4.0, 0.24, 0.7, 1.0)
			Effects.wave(world, here, wide, Color(0.6, 1.3, 0.7, 0.9), 0.3)
		"bones":
			Sound.play("bones")
			for i in 10:
				var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 10.0) * wide * 0.85
				Effects.spikes(world, here + way, 0.35, 2, 0.95, Color(0.95, 0.92, 0.80))
			Effects.spikes(world, here, wide * 0.4, 5, 0.6, Color(0.95, 0.92, 0.80))
			Effects.dust(world, here, 10, 4.0)
		"plague":
			Sound.play("poison")
			Effects.burst(world, here + Vector3.UP * 0.6, Color(0.75, 1.0, 0.3), Color(0.35, 0.6, 0.1, 0.0), 22, 8.0, 0.26, 0.6, 6.0)
			Effects.wave(world, here, wide, Color(0.8, 1.5, 0.35, 0.95), 0.3)
			Effects.mark(world, here, wide * 0.8, Color(0.3, 0.5, 0.1, 0.5), 2.0)
		"cloud", "gas":
			if _cloud == null:
				if stats.look == "gas":
					add_to_group("gas")
				Sound.play("glass")
				Sound.play("poison")
				_cloud = Effects.trail(self, Color(0.55, 0.95, 0.25, 0.32), Color(0.25, 0.5, 0.1, 0.0), int(14 * wide), 0.75, 1.3, 0.6)
				_cloud.emission_sphere_radius = wide * 0.85
				_cloud.scale.y = 0.25
				_cloud.position.y = 0.4
				Effects.mark(world, here, wide, Color(0.35, 0.65, 0.12, 0.4), stats.ticks * stats.every + 0.8)
		"burning":
			if _cloud == null:
				_cloud = Effects.trail(self, Color(1.0, 0.7, 0.2, 0.8), Color(0.9, 0.12, 0.02, 0.0), int(9 * wide), 0.32, 0.6, 3.0)
				_cloud.emission_sphere_radius = wide * 0.8
				_cloud.scale.y = 0.15
				_cloud.position.y = 0.2
				Effects.scorch(world, here, wide)
		"cold", "hail":
			Sound.play("frost")
			Effects.burst(world, here + Vector3.UP * 0.3, Color(0.85, 0.97, 1.0), Color(0.45, 0.75, 1.0, 0.0), 8, 6.0, 0.16, 0.4, 10.0)
			Effects.spikes(world, here, wide * 0.5, 3, 0.5)
			if stats.look == "hail":
				Effects.spark(world, here + Vector3(0.6, 5.0, -0.6), here)
			else:
				Effects.wave(world, here, wide, Color(0.8, 1.4, 1.8, 0.9), 0.25)
		"siege":
			Sound.play("slam")
			_falling_arrow(world, here)
			Effects.burst(world, here + Vector3.UP * 0.3, Color(1.0, 0.9, 0.6), Color(0.8, 0.5, 0.2, 0.0), 8, 6.0, 0.17, 0.4)
			Effects.wave(world, here, wide, Color(1.4, 1.1, 0.6, 0.9), 0.22)
		"gust":
			if randf() < 0.5:
				Sound.play("wind")
			Effects.wave(world, here + Vector3.UP * 0.5, wide, Color(color * 1.5, 0.9), 0.3)
			Effects.burst(world, here + Vector3.UP * 0.7, Color(0.9, 1.0, 0.95, 0.9), Color(0.5, 0.85, 0.7, 0.0), 12, 7.0, 0.24, 0.45, 1.0)
			Effects.dust(world, here, 5, 4.0)
		"claw":
			Sound.play("hit")
			Effects.spikes(world, here, wide * 0.35, 1, 0.6, Color(0.86, 0.90, 1.0))
			Effects.mark(world, here, wide * 0.6, Color(0.16, 0.11, 0.08, 0.8), 2.5)
			Effects.dust(world, here, 3, 3.0)
		"vine":
			Sound.play("slam")
			Effects.spikes(world, here, wide * 0.5, 3, 1.5, Color(0.30, 0.56, 0.22))
			Effects.burst(world, here + Vector3.UP * 0.4, Color(0.55, 0.85, 0.35), Color(0.2, 0.4, 0.1, 0.0), 8, 4.5, 0.18, 0.5)
			Effects.dust(world, here, 4, 3.5)
		"flower":
			Sound.play("poison")
			Effects.burst(world, here + Vector3.UP * 0.5, Color(1.0, 0.55, 0.85), Color(0.7, 0.2, 0.6, 0.0), 22, 6.0, 0.24, 0.7)
			Effects.burst(world, here + Vector3.UP * 0.4, Color(1.3, 1.6, 0.4), Color(0.4, 0.6, 0.1, 0.0), 8, 4.0, 0.14, 0.5)
			Effects.wave(world, here, wide, Color(1.5, 0.7, 1.2, 0.9), 0.3)
		"blades":
			Sound.play("hit")
			for i in 3:
				var at := here + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0 + here.x) * wide * 0.35
				Effects.spikes(world, at, 0.3, 1, 1.3, Color(0.80, 0.84, 0.94))
			Effects.wave(world, here, wide, Color(1.3, 1.35, 1.6, 0.8), 0.2)
		"dark":
			Sound.play("shade")
			Effects.burst(world, here + Vector3.UP * 0.6, Color(0.55, 0.28, 0.85, 0.9), Color(0.08, 0.02, 0.15, 0.0), int(10 + wide * 5), 5.5, 0.34, 0.7, -1.0)
			Effects.wave(world, here, wide, Color(0.8, 0.4, 1.5, 0.95), 0.3)
			Effects.mark(world, here, wide * 0.8, Color(0.12, 0.04, 0.22, 0.6), 1.6)
		"serpent":
			Sound.play("poison")
			for side: float in [-1.0, 1.0]:    # two rows of teeth snap shut
				for i in 4:
					Effects.spikes(world, here + Vector3(-0.9 + i * 0.6, 0, side * 0.8), 0.25, 1, 1.5, Color(0.55, 0.90, 0.35))
			Effects.burst(world, here + Vector3.UP * 0.8, Color(0.65, 1.0, 0.35), Color(0.2, 0.5, 0.1, 0.0), 20, 6.0, 0.26, 0.6)
			Effects.wave(world, here, wide, Color(0.7, 1.5, 0.4, 0.95), 0.28)
		"godhammer":
			Sound.play("explosion")
			Sound.play("slam")
			Effects.spikes(world, here, wide * 0.9, 14, 1.3, Color(0.62, 0.50, 0.38))
			Effects.burst(world, here + Vector3.UP * 0.4, Color(1.0, 0.95, 0.7), Color(1.0, 0.7, 0.2, 0.1), 34, 13.0, 0.3, 0.6)
			Effects.wave(world, here, wide * 1.3, Color(2.2, 1.7, 0.7, 0.95), 0.4)
			Effects.wave(world, here, wide * 0.8, Color(2.0, 1.6, 0.9, 0.9), 0.3)
			Effects.dust(world, here, 26, 8.0)
			Effects.flash(world, here + Vector3.UP * 2.0, Color(1.0, 0.85, 0.45), wide * 4.0, 9.0)
			Effects.mark(world, here, wide, Color(0.1, 0.07, 0.05, 0.6), 4.0)
		"siegering":
			Sound.play("slam")
			Effects.wave(world, here, wide, Color(1.3, 1.4, 1.7, 0.95), 0.25)
			Effects.burst(world, here + Vector3.UP * 0.6, Color(0.95, 0.97, 1.0), Color(0.6, 0.65, 0.8, 0.0), 14, 9.0, 0.16, 0.35)
			Effects.dust(world, here, 12, 5.0)
		"spikes":
			Sound.play("slam")
			for i in 14:
				Effects.spikes(world, here + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 14.0) * wide * 0.75, 0.4, 2, 1.1, Color(0.66, 0.68, 0.76))
			Effects.wave(world, here, wide, Color(1.3, 1.3, 1.6, 0.95), 0.3)
		"rainfire":
			if randf() < 0.4:
				Sound.play("fire_cast")
			for i in 2:
				Effects.burst(world, here + Vector3(0.5, 3.5, -0.5) * (1.0 - i), Color(1.0, 0.85, 0.35), Color(1.0, 0.25, 0.05, 0.1), 7 + 5 * i, 4.0 + 2.0 * i, 0.26, 0.4)
			Effects.wave(world, here, wide, Color(1.8, 0.8, 0.25, 0.9), 0.2)
			Effects.scorch(world, here, wide * 0.7)
		"sunspear":
			Sound.play("explosion")
			Sound.play("slam")
			for i in 3:
				_falling_arrow(world, here + Vector3(0.25 * (i - 1), 0, 0.15 * i))
			Effects.burst(world, here + Vector3.UP * 0.5, Color(1.0, 0.95, 0.5), Color(1.0, 0.35, 0.05, 0.2), 36, 12.0, 0.32, 0.6)
			Effects.wave(world, here, wide, Color(2.2, 1.6, 0.5, 0.95), 0.35)
			Effects.wave(world, here, wide * 0.6, Color(2.4, 2.0, 1.0, 0.95), 0.25)
			Effects.scorch(world, here, wide)
			Effects.flash(world, here + Vector3.UP * 2.0, Color(1.0, 0.8, 0.35), wide * 4.0, 9.0)
		"flash":
			Sound.play("explosion")
			Effects.burst(world, here + Vector3.UP * 0.6, Color(1.6, 1.6, 1.3), Color(1.0, 1.0, 0.8, 0.0), 24, 10.0, 0.22, 0.4)
			Effects.wave(world, here, wide, Color(2.0, 2.0, 1.6, 0.95), 0.3)
			Effects.flash(world, here + Vector3.UP * 1.5, Color(1.0, 1.0, 0.9), wide * 5.0, 9.0)
		"splat":
			Sound.play("poison")
			Effects.burst(world, here + Vector3.UP * 0.3, Color(0.22, 0.18, 0.28), Color(0.08, 0.06, 0.10, 0.3), 20, 7.0, 0.26, 0.5, 14.0)
		"voltaic":
			Sound.play("explosion")
			Sound.play("lightning")
			for i in 6:
				var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 6.0 + randf() * 0.5) * wide
				Effects.spark(world, here + Vector3.UP * 0.6, here + way + Vector3.UP * 0.3)
			Effects.wave(world, here, wide, Color(1.0, 1.0, 1.9, 0.95), 0.25)
			Effects.flash(world, here + Vector3.UP, Color(0.6, 0.65, 1.0), wide * 3.5)
		"curse":
			Sound.play("spirit")
			Effects.wave(world, here, wide, Color(color * 1.6, 0.95), 0.4)
			Effects.wave(world, here, wide * 0.6, Color(color * 1.4, 0.8), 0.32)
			Effects.mark(world, here, wide, Color(color.darkened(0.6), 0.5), 1.4)
		"souls":
			if randf() < 0.3:
				Sound.play("wisp")
			for i in 3:
				var spot := here + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf() * wide
				Effects.burst(world, spot + Vector3.UP * 0.8, Color(0.85, 0.65, 1.0, 0.9), Color(0.4, 0.15, 0.6, 0.0), 3, 2.5, 0.2, 0.5, -3.0)
		"spirit":
			Sound.play("spirit")
			Effects.burst(world, here + Vector3.UP * 0.3, Color(0.85, 0.7, 1.0), Color(0.45, 0.2, 0.9, 0.0), int(8 + wide * 4), 6.5, 0.26, 0.8, -3.0)
			Effects.wave(world, here, wide, Color(1.0, 0.7, 1.7, 0.95), 0.32)
			Effects.mark(world, here, wide * 0.85, Color(0.25, 0.08, 0.4, 0.5), 1.8)
			Effects.flash(world, here + Vector3.UP, color, wide * 2.5)
		"shock":
			Sound.play("lightning")
			for i in 4:
				var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 4.0 + randf()) * wide * 0.8
				Effects.spark(world, here + Vector3.UP * (4.0 if i == 0 else 0.6), here + Vector3.UP * 0.2 + (Vector3.ZERO if i == 0 else way))
			Effects.wave(world, here, wide, Color(1.0, 1.0, 1.9, 0.95), 0.25)
			Effects.flash(world, here + Vector3.UP, Color(0.6, 0.65, 1.0), wide * 3.0)
		"cold":
			Sound.play("frost")
			Effects.spikes(world, here, wide, int(6 + wide * 2), 0.5)
			Effects.frost(world, here, wide)
			Effects.wave(world, here, wide, Color(0.8, 1.2, 1.6, 0.95), 0.25)
		_:   # a shockwave
			Sound.play("swing")
			Effects.wave(world, here, wide, Color(color * 1.4, 0.95), 0.25)
			Effects.dust(world, here, 8, 3.5)


func _falling_arrow(world: Node, spot: Vector3) -> void:
	var arrow := Node3D.new()
	arrow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Shapes.part(arrow, "stick", Vector3(0, 0.45, 0), Vector3(0.03, 0.45, 0.03), Shapes.paint(Color(0.55, 0.4, 0.25)))
	Shapes.part(arrow, "ball", Vector3(0, 0.85, 0), Vector3(0.09, 0.14, 0.09), Shapes.paint(Color(stats.color.lightened(0.2))))
	arrow.position = spot + Vector3(1.2, 7.0, -1.2)
	arrow.rotation = Vector3(-0.16, 0, -0.16)
	world.add_child(arrow)
	var tween := arrow.create_tween()
	tween.tween_interval(randf() * 0.12)
	tween.tween_property(arrow, "position", spot, 0.13)
	tween.tween_interval(0.5)
	tween.tween_property(arrow, "scale", Vector3.ONE * 0.01, 0.2)
	tween.tween_callback(arrow.queue_free)
