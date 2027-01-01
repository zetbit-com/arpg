extends Node3D
## Everything that flies: balls of fire, arrows, bolts, knives, spears. Hits the first monster or wall.
## With a big blast it explodes. Depending on its numbers it flies through monsters, jumps to others, splits or comes back.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")

var way := Vector3.FORWARD
var mine := true              # false: thrown by another player, it only looks real
var stats := {}               # damage, blast size, supports: see gems.gd
var _flown := 0.0
var _trail: CPUParticles3D
var _pierce_left := 0
var _target: Node3D           # the monster a homing ball follows
var owner_hero: Node3D       # where it comes back to
var ignore: Node3D           # it starts at this monster and does not hit it
var _jumps_left := 0
var _coming_back := false
var _bounces := 0
var _turn := 0.0             # Spark: where it drifts to
var _again_in := 0.45
var _hot := false             # it flew through a wall of fire
var _split := false
var _copied := false
var _look: Node3D
var _burned: Array[Node3D] = []   # each ball hurts a monster only once


func _ready() -> void:
	_pierce_left = stats.pierce
	_jumps_left = stats.ricochet
	_bounces = stats.bounce
	if ignore:
		_burned.append(ignore)
	if stats.look == "ball":
		var size := 1.0 if stats.blast > 1.0 else 0.6
		add_child(_ball(0.28 * size, stats.color, 1.0))
		add_child(_ball(0.42 * size, stats.color.darkened(0.2), 0.35))
		if stats.blast > 1.0:
			add_child(_ball(0.17, Color(2.2, 1.8, 0.9), 1.0))
			_trail = Effects.trail(self, Color(1.0, 0.75, 0.2, 0.95), Color(0.8, 0.15, 0.05, 0.0), 26, 0.3)
		else:
			_trail = Effects.trail(self, Color(stats.color.lightened(0.3), 0.9), Color(stats.color, 0.0), 12, 0.13, 0.25, 0.0)
	else:
		_look = _build_look()
		_look.scale = Vector3.ONE * stats.big
		add_child(_look)
		_trail = Effects.trail(self, Color(stats.color.lightened(0.4), 0.7), Color(stats.color, 0.0), 12, 0.09 * stats.big, 0.2, 0.0)
		_point()
	if stats.id == "frostbolt":
		add_to_group("frostbolts")     # Snap looks for them
	if stats.look in ["ball", "wisp"] or stats.element != "":
		var light := OmniLight3D.new()
		light.light_color = stats.color
		light.light_energy = 3.0 if stats.look == "ball" else 1.6
		light.omni_range = 5.0 if stats.look == "ball" else 3.5
		add_child(light)


## Its point is at -Z.
func _build_look() -> Node3D:
	var look := Node3D.new()
	var steel := Shapes.paint(Color(0.82, 0.86, 0.92))
	var tint := Shapes.paint(stats.color)
	match stats.look:
		"arrow":
			Shapes.part(look, "stick", Vector3.ZERO, Vector3(0.03, 0.45, 0.03), Shapes.paint(Color(0.55, 0.4, 0.25)), Vector3(90, 0, 0))
			Shapes.part(look, "cone", Vector3(0, 0, -0.52), Vector3(0.08, 0.13, 0.08), steel if stats.element == "" else Shapes.paint(Color(stats.color * 1.6), true), Vector3(-90, 0, 0))
			Shapes.part(look, "box", Vector3(0, 0, 0.36), Vector3(0.09, 0.015, 0.1), tint)
		"quarrel":
			Shapes.part(look, "stick", Vector3.ZERO, Vector3(0.05, 0.28, 0.05), Shapes.paint(Color(0.45, 0.32, 0.2)), Vector3(90, 0, 0))
			Shapes.part(look, "cone", Vector3(0, 0, -0.38), Vector3(0.11, 0.15, 0.11), steel, Vector3(-90, 0, 0))
			Shapes.part(look, "box", Vector3(0, 0, 0.22), Vector3(0.11, 0.02, 0.08), tint)
		"spear":
			Shapes.part(look, "stick", Vector3(0, 0, 0.25), Vector3(0.045, 0.85, 0.045), Shapes.paint(Color(0.52, 0.36, 0.22)), Vector3(90, 0, 0))
			Shapes.part(look, "cone", Vector3(0, 0, -0.82), Vector3(0.12, 0.32, 0.06), Shapes.paint(Color(Color(stats.color) * 1.7), true), Vector3(-90, 0, 0))
		"plasma":
			Shapes.part(look, "ball", Vector3.ZERO, Vector3.ONE * 0.3, Shapes.paint(Color(0.9, 1.3, 2.4), true))
			Shapes.part(look, "ball", Vector3.ZERO, Vector3.ONE * 0.44, Effects._see_through(Color(0.4, 0.6, 1.0, 0.4)))
			for i in 4:
				Shapes.part(look, "cone", Vector3.ZERO, Vector3(0.06, 0.6, 0.06), Effects._see_through(Color(0.8, 0.9, 1.0, 0.6)), Vector3(i * 47, i * 80, i * 33))
		"hammer":
			Shapes.part(look, "stick", Vector3(0, 0, 0.3), Vector3(0.05, 0.5, 0.05), Shapes.paint(Color(0.45, 0.30, 0.20)), Vector3(90, 0, 0))
			Shapes.part(look, "box", Vector3(0, 0, -0.25), Vector3(0.34, 0.24, 0.22), Shapes.paint(Color(0.42, 0.40, 0.44)))
			Shapes.part(look, "box", Vector3(0, 0, -0.25), Vector3(0.36, 0.08, 0.24), Shapes.paint(Color(2.2, 0.8, 0.2), true))
		"flame":
			for i in 3:
				var puff := Shapes.part(look, "ball", Vector3(randf_range(-0.2, 0.2), randf_range(-0.15, 0.2), i * 0.2), Vector3.ONE * randf_range(0.16, 0.28), Effects._see_through([Color(1.0, 0.85, 0.35, 0.75), Color(1.0, 0.5, 0.12, 0.65), Color(0.95, 0.25, 0.05, 0.5)][i]))
				puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			look.create_tween().tween_property(look, "scale", Vector3.ONE * 2.6 * stats.big, maxf(stats.range / stats.speed, 0.1)).from(Vector3.ONE * 0.5)
		"ballbolt":
			Shapes.part(look, "ball", Vector3.ZERO, Vector3.ONE * 0.26, Shapes.paint(Color(1.2, 1.3, 2.6), true))
			Shapes.part(look, "ball", Vector3.ZERO, Vector3.ONE * 0.42, Effects._see_through(Color(0.5, 0.55, 1.0, 0.4)))
			for i in 5:
				Shapes.part(look, "box", Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 5.0) * 0.38 + Vector3.UP * (0.15 * (i % 3) - 0.15), Vector3(0.03, 0.22, 0.03), Shapes.paint(Color(1.8, 1.8, 2.6), true), Vector3(i * 50, i * 70, 30))
		"frostorb":
			Shapes.part(look, "ball", Vector3.ZERO, Vector3.ONE * 0.2, Shapes.paint(Color(0.9, 1.4, 2.0), true))
			Shapes.part(look, "ball", Vector3.ZERO, Vector3.ONE * 0.34, Effects._see_through(Color(0.55, 0.85, 1.0, 0.4)))
			for i in 4:
				Shapes.part(look, "cone", Vector3(sin(i * 1.57) * 0.16, cos(i * 1.57) * 0.16, 0.15), Vector3(0.07, 0.26, 0.07), Shapes.paint(Color(0.78, 0.95, 1.0)), Vector3(100, 0, i * 90))
		"eye":
			Shapes.part(look, "ball", Vector3.ZERO, Vector3.ONE * 0.3, Shapes.paint(Color(0.85, 0.96, 1.0)))
			Shapes.part(look, "ball", Vector3(0, 0.06, -0.2), Vector3.ONE * 0.16, Shapes.paint(Color(0.3, 0.9, 2.2), true))
			for i in 8:
				Shapes.part(look, "cone", Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8.0) * 0.36, Vector3(0.06, 0.2, 0.06), Shapes.paint(Color(0.65, 0.90, 1.0)), Vector3(-90, rad_to_deg(i * TAU / 8.0), 0))
		"twister":
			for i in 5:
				Shapes.part(look, "stick", Vector3(sin(i * 1.7) * 0.12, i * 0.34 - 0.75, cos(i * 1.7) * 0.12), Vector3(0.22 + i * 0.13, 0.05, 0.22 + i * 0.13), Effects._see_through(Color(0.78, 1.0, 0.92, 0.55)), Vector3(7 * sin(i * 2.0), i * 40, 6))
		"oil":
			Shapes.part(look, "ball", Vector3.ZERO, Vector3(0.24, 0.2, 0.3), Shapes.paint(Color(0.14, 0.11, 0.18)))
			Shapes.part(look, "ball", Vector3(0.08, 0.1, -0.1), Vector3.ONE * 0.07, Shapes.paint(Color(0.55, 0.5, 0.75), true))
		"spark":
			for i in 3:
				Shapes.part(look, "box", Vector3(randf_range(-0.1, 0.1), 0, (i - 1) * 0.17), Vector3(0.045, 0.045, 0.13), Shapes.paint(Color(1.3, 1.3, 2.4), true), Vector3(0, 35 - 70 * (i % 2), 0))
			Shapes.part(look, "ball", Vector3.ZERO, Vector3.ONE * 0.09, Shapes.paint(Color(2.0, 2.0, 2.6), true))
		"crescent":   # a wide bow of light
			var light_paint := Shapes.paint(Color(Color(stats.color).lightened(0.3) * 1.7), true)
			for i in 9:
				var turn := (i - 4) * 0.27
				Shapes.part(look, "box", Vector3(sin(turn) * 2.1, 0, 1.1 - cos(turn) * 1.3), Vector3(0.34, 0.05, 0.16 - absf(i - 4) * 0.025), light_paint, Vector3(0, -rad_to_deg(turn) * 0.8, 0))
		"knife":
			Shapes.part(look, "cone", Vector3(0, 0, -0.2), Vector3(0.09, 0.26, 0.025), steel, Vector3(-90, 0, 0))
			Shapes.part(look, "stick", Vector3(0, 0, 0.14), Vector3(0.035, 0.11, 0.035), Shapes.paint(Color(0.3, 0.25, 0.3)), Vector3(90, 0, 0))
		"bone":
			var bone := Shapes.paint(Color(0.95, 0.92, 0.82))
			Shapes.part(look, "cone", Vector3(0, 0, -0.35), Vector3(0.13, 0.55, 0.13), bone, Vector3(-90, 0, 0))
			for side: float in [-1.0, 1.0]:
				Shapes.part(look, "ball", Vector3(0.09 * side, 0, 0.26), Vector3.ONE * 0.12, bone)
		"lance":
			Shapes.part(look, "cone", Vector3(0, 0, -0.45), Vector3(0.15, 0.62, 0.15), Shapes.paint(Color(0.7, 0.92, 1.0)), Vector3(-90, 0, 0))
			Shapes.part(look, "cone", Vector3(0, 0, 0.3), Vector3(0.15, 0.22, 0.15), Shapes.paint(Color(1.3, 1.7, 2.0), true), Vector3(90, 0, 0))
		"rock":
			Shapes.part(look, "stone", Vector3.ZERO, Vector3.ONE * 0.2, Shapes.paint(Color(1.6, 0.5, 0.12), true))
		"wisp":
			Shapes.part(look, "ball", Vector3.ZERO, Vector3(0.17, 0.17, 0.22), Shapes.paint(Color(stats.color.lightened(0.3) * 1.5), true))
			Shapes.part(look, "cone", Vector3(0, 0, 0.3), Vector3(0.13, 0.22, 0.13), Shapes.paint(stats.color, true), Vector3(90, 0, 0))
	return look


func _point() -> void:
	if _look:
		_look.rotation.y = atan2(-way.x, -way.z)


func _physics_process(delta: float) -> void:
	if _coming_back:
		if not is_instance_valid(owner_hero) or _flat_distance(owner_hero) < 1.2:
			_finish()
			return
		way = owner_hero.global_position - global_position
		way.y = 0.0
		way = way.normalized()
	elif stats.homing > 0.0:
		_steer(delta)
	elif stats.wander > 0.0:
		_turn = clampf(_turn + randf_range(-1.0, 1.0) * stats.wander * 12.0 * delta, -stats.wander, stats.wander)
		way = way.rotated(Vector3.UP, _turn * delta)
	if stats.rehit <= 0.0:
		_point()
	var step: Vector3 = way * stats.speed * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + step, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		if _bounces > 0:
			_bounces -= 1
			global_position = wall.position - way * 0.15
			way = way.bounce(Vector3(wall.normal.x, 0, wall.normal.z).normalized()).normalized()
			return
		# Stay just outside the wall, so the blast is not blocked by it.
		global_position = wall.position - way * 0.1
		_explode()
		_end()
		return
	global_position += step
	_flown += step.length()
	if stats.rehit > 0.0:    # Twister cuts again and again
		_again_in -= delta
		if _again_in <= 0.0:
			_again_in = stats.rehit
			_burned.clear()
		_look.rotation.y += delta * 14.0
	if stats.emits > 0.0:    # Eye of Winter: splinters in a spiral. The eye itself does not hit
		_emit(delta)
		if _flown > stats.range:
			_end()
		return
	if not _hot and (mine or not _flame_walls().is_empty()):
		_through_fire()
	if mine and not _copied and stats.depth == 0:
		_through_tornado()
	if mine:
		for crystal: Node3D in get_tree().get_nodes_in_group("crystals"):
			if _flat_distance(crystal) < stats.catch + 0.3:
				crystal.crack()
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if _flat_distance(enemy) < stats.catch + enemy.body_radius() - 0.45 and not _burned.has(enemy):
			if stats.catch > 1.5 and mine:   # wide waves hit everything they touch
				_burned.append(enemy)
				Triggers.strike(enemy, stats, way * stats.knockback)
				if stats.look == "ballbolt":
					Effects.spark(get_parent(), global_position, enemy.global_position + Vector3.UP * 0.9)
				Effects.burst(get_parent(), enemy.global_position + Vector3.UP, stats.color.lightened(0.4), Color(stats.color, 0.0), 6, 4.0, 0.1, 0.3)
			else:
				_explode()
			_after_hit(enemy)
			if _pierce_left > 0:
				_pierce_left -= 1
			elif not _jump_on():
				_end()
				return
			break
	if _flown > stats.range:
		if stats.blast > 1.0:
			_explode()
		_end()


## Every player makes the splinters himself, only those of the owner do damage.
func _emit(delta: float) -> void:
	_again_in -= delta
	_look.rotation.y += delta * 9.0
	if _again_in > 0.0:
		return
	_again_in = stats.emits
	_turn += 0.62
	var shard := stats.duplicate()
	shard.merge({"emits": 0.0, "look": "lance", "big": 0.5, "speed": 19.0, "range": 6.5, "depth": 1, "pierce": 0, "catch": 0.9, "chased": []}, true)
	for side: float in [0.0, PI]:
		var ball: Node3D = get_script().new()
		ball.stats = shard
		ball.mine = mine
		ball.owner_hero = owner_hero
		ball.way = Vector3.FORWARD.rotated(Vector3.UP, _turn + side)
		ball.position = global_position
		get_parent().add_child(ball)


## Tornado Shot: three more come out of it.
func _through_tornado() -> void:
	for storm: Node3D in get_tree().get_nodes_in_group("tornadoes"):
		if storm.mine and storm.touches(global_position):
			_copied = true
			var small := stats.duplicate()
			small.merge({"damage": stats.damage * 0.4, "depth": 1, "projectiles": 3, "around": true, "chased": [], "homing": 0.0, "charge": false}, true)
			owner_hero.spawn.call_deferred(small, storm.global_position + Vector3.UP * global_position.y, Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU))
			return


func _flame_walls() -> Array:
	return get_tree().get_nodes_in_group("flame_walls")


## Flame Wall: what flies through it carries fire from now on.
func _through_fire() -> void:
	for wall: Node3D in _flame_walls():
		if wall.stats.adds_fire > 0.0 and wall.touches(global_position):
			_hot = true
			Effects.trail(self, Color(1.0, 0.8, 0.25, 0.9), Color(0.95, 0.2, 0.02, 0.0), 14, 0.2, 0.3, 1.0)
			if not mine:
				return
			stats = stats.duplicate()
			stats.extra = stats.extra.duplicate(true)
			var old: Array = stats.extra.get("fire", [0.0, 1.0, 1.0])
			stats.extra["fire"] = [old[0] + wall.stats.adds_fire / maxf(1.0, stats.projectiles / 4.0), old[1], old[2]]
			return


## Lightning Arrow, Ice Shot, and splitting in two.
func _after_hit(enemy: Node3D) -> void:
	if stats.cone > 0.0:
		_ice_cone(enemy)
	if stats.strikes > 0:
		var near := get_tree().get_nodes_in_group("enemies").filter(func(other: Node3D) -> bool:
			return other != enemy and other.global_position.distance_to(enemy.global_position) < Tuning.arrow_strike_range)
		near.sort_custom(func(a: Node3D, b: Node3D) -> bool:
			return a.global_position.distance_to(enemy.global_position) < b.global_position.distance_to(enemy.global_position))
		if not near.is_empty():
			Sound.play("lightning")
		for other: Node3D in near.slice(0, stats.strikes):
			Effects.spark(get_parent(), enemy.global_position + Vector3.UP * 0.9, other.global_position + Vector3.UP * 0.9)
			if mine:
				var small := stats.duplicate()
				small.depth = 1
				Triggers.strike(other, small, Vector3.ZERO, Tuning.arrow_strike_damage)
		# Beams that find nobody else strike the same monster, weaker. So it is good against a boss alone too.
		var left: int = stats.strikes - mini(near.size(), stats.strikes)
		if left > 0 and mine and enemy.is_in_group("enemies"):
			var rest := stats.duplicate()
			rest.depth = 1
			Effects.spark(get_parent(), enemy.global_position + Vector3.UP * 3.5, enemy.global_position + Vector3.UP * 0.9)
			Triggers.strike(enemy, rest, Vector3.ZERO, Tuning.arrow_strike_damage * 0.5 * left)
	if stats.fork and not _split:
		_split = true
		var half := stats.duplicate()
		half.fork = false
		half.damage *= 0.6
		half.range *= 0.6
		half.depth = 1
		for turn: float in [-0.5, 0.5]:
			var ball: Node3D = get_script().new()
			ball.stats = half
			ball.mine = mine
			ball.owner_hero = owner_hero
			ball.ignore = enemy
			ball.way = way.rotated(Vector3.UP, turn)
			ball.position = global_position
			get_parent().add_child(ball)


## A cone of ice shards behind the monster that was hit.
func _ice_cone(enemy: Node3D) -> void:
	var world := get_parent()
	var from := enemy.global_position
	from.y = 0.0
	Sound.play("frost")
	for i in 3:
		for side: int in range(-i, i + 1):
			var spot: Vector3 = from + way.rotated(Vector3.UP, side * 0.28) * stats.cone * (0.25 + i * 0.3)
			if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP, spot + Vector3.UP, 1)).is_empty():
				Effects.spikes(world, spot, 0.55 + i * 0.12, 3, 0.45 + i * 0.1)
	Effects.frost(world, from + way * stats.cone * 0.55, stats.cone * 0.45)
	Effects.burst(world, from + way * 0.8 + Vector3.UP * 0.7, Color(0.85, 0.97, 1.0), Color(0.5, 0.8, 1.0, 0.2), 10, 9.0, 0.14, 0.4, 8.0, "cone")
	if not mine:
		return
	var small := stats.duplicate()
	small.depth = 1
	for other: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap := other.global_position - from
		gap.y = 0.0
		if other == enemy or gap.length() > stats.cone + other.body_radius() or way.angle_to(gap) > 0.72:
			continue
		if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP, from + Vector3.UP + gap, 1)).is_empty():
			Triggers.strike(other, small, gap.normalized() * 2.0, stats.cone_part)


## Flies on to another monster close by.
func _jump_on() -> bool:
	if _jumps_left <= 0:
		return false
	var best: Node3D = null
	var gap := 7.5
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var far := _flat_distance(enemy)
		if far < gap and not _burned.has(enemy) and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
				global_position, Vector3(enemy.global_position.x, global_position.y, enemy.global_position.z), 1)).is_empty():
			gap = far
			best = enemy
	if best == null:
		return false
	_jumps_left -= 1
	_flown = 0.0
	if stats.depth == 0 and Gems.SKILLS.has(stats.id):
		stats = stats.duplicate()
		stats.damage *= 1.0 - Tuning.support_chain_less
	way = best.global_position - global_position
	way.y = 0.0
	way = way.normalized()
	return true


## The end of the way out: turn around, or gone.
func _end() -> void:
	if stats.back and not _coming_back:
		_coming_back = true
		_burned.clear()
		_pierce_left = 99
	else:
		_finish()


## Turns towards a monster in front. Balls from the same cast prefer different monsters.
func _steer(delta: float) -> void:
	if not is_instance_valid(_target) or not _target.is_in_group("enemies") or _burned.has(_target):
		_target = _pick_target()
	if _target == null:
		return
	var gap := _target.global_position - global_position
	gap.y = 0.0
	var most := deg_to_rad(stats.homing) * delta
	way = way.rotated(Vector3.UP, clampf(way.signed_angle_to(gap, Vector3.UP), -most, most))


func _pick_target() -> Node3D:
	var best: Node3D = null
	var best_score := INF
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap := enemy.global_position - global_position
		gap.y = 0.0
		var angle := way.angle_to(gap)
		if gap.length() > 9.0 or angle > 1.2 or _burned.has(enemy):
			continue
		var score := gap.length() + angle * 6.0
		if stats.chased.has(enemy.get_instance_id()):
			score += 100.0
		if score < best_score:
			best_score = score
			best = enemy
	if best:
		stats.chased.append(best.get_instance_id())
	return best


func _explode() -> void:
	if stats.look == "oil":
		Sound.play("poison")
	elif stats.blast > 1.0:
		Sound.play("explosion")
	if stats.sets_off > 0.0 and mine:    # Explosive Shot
		for grenade: Node3D in get_tree().get_nodes_in_group("grenades"):
			if grenade.global_position.distance_to(global_position) < stats.sets_off:
				grenade.light_up()
		for cloud: Node3D in get_tree().get_nodes_in_group("gas"):
			if cloud.global_position.distance_to(global_position) < stats.sets_off + 1.0:
				cloud.light_up()
		if is_instance_valid(owner_hero) and owner_hero.gunner:
			owner_hero.gunner.wake_bolts(global_position, stats)
			owner_hero.wild.wake_pustules(global_position, stats.sets_off)
	if not stats.pool.is_empty() and mine and is_instance_valid(owner_hero):    # Oil Barrage leaves a puddle
		owner_hero.make_pool.call_deferred(stats, global_position)
	var hit_something := false
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if _burned.has(enemy) or _flat_distance(enemy) > stats.blast + enemy.body_radius():
			continue
		var target := enemy.global_position
		target.y = global_position.y
		var query := PhysicsRayQueryParameters3D.create(global_position, target, 1)
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		var push := target - global_position
		push = (push.normalized() + way).normalized()
		_burned.append(enemy)
		if not mine:
			continue
		Triggers.strike(enemy, stats, push * stats.knockback)
		hit_something = true
	if hit_something:
		get_viewport().get_camera_3d().shake()

	if stats.small > 0 and stats.blast > 1.0:    # Fireball: small firebolts in all directions
		var bolt := stats.duplicate()
		bolt.merge({"small": 0, "blast": 0.5, "damage": stats.damage * 0.3, "projectiles": 1, "range": 4.5, "speed": 15.0, "depth": 1, "fork": false, "back": false, "homing": 0.0, "pierce": 0}, true)
		for i: int in stats.small:
			var ball: Node3D = get_script().new()
			ball.stats = bolt
			ball.mine = mine
			ball.owner_hero = owner_hero
			ball.way = Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + 0.5) / stats.small)
			ball.position = global_position
			get_parent().add_child.call_deferred(ball)
	_show_sparks()
	if stats.look in ["oil", "twister"]:
		return
	var blast := _ball(1.0, stats.color, 0.6)
	blast.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	blast.scale = Vector3.ONE * 0.4
	get_parent().add_child(blast)
	blast.global_position = global_position
	var tween := blast.create_tween().set_parallel()
	tween.tween_property(blast, "scale", Vector3.ONE * stats.blast, 0.22) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(blast.material_override, "albedo_color:a", 0.0, 0.25)
	tween.chain().tween_callback(blast.queue_free)


func _show_sparks() -> void:
	var world := get_parent()
	if stats.look == "oil":
		Effects.burst(world, global_position, Color(0.20, 0.17, 0.25), Color(0.08, 0.06, 0.10, 0.3), 14, 6.0, 0.24, 0.5, 14.0)
		return
	if stats.blast <= 1.0:
		Effects.burst(world, global_position, stats.color.lightened(0.4), Color(stats.color, 0.0), 7, 4.0, 0.1, 0.3)
		return
	Effects.burst(world, global_position, Color(1.0, 0.9, 0.35), Color(1.0, 0.25, 0.05, 0.2), 16, 5.0 + stats.blast * 1.5, 0.22, 0.45)
	Effects.burst(world, global_position, Color(0.3, 0.26, 0.26, 0.6), Color(0.2, 0.2, 0.2, 0.0), 7, 2.2, 0.6, 0.8, -2.0)
	Effects.wave(world, global_position, stats.blast, Color(1.0, 0.7, 0.25, 0.9))
	Effects.scorch(world, global_position, stats.blast)
	Effects.flash(world, global_position, stats.color, stats.blast * 3.0)


## Gone, but the last flames of its trail stay for a moment.
func _finish() -> void:
	if mine and not stats.leaves.is_empty() and is_instance_valid(owner_hero) and owner_hero.wild:
		owner_hero.wild.arrow_ended(global_position, stats)
	Effects.let_go(_trail, get_parent())
	queue_free()


func _flat_distance(enemy: Node3D) -> float:
	var gap := enemy.global_position - global_position
	gap.y = 0.0
	return gap.length()


func _ball(radius: float, color: Color, alpha: float) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color, alpha)
	var ball := MeshInstance3D.new()
	ball.mesh = mesh
	ball.material_override = material
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ball
