extends Node3D
## A helper of a hero: skeletons of all kinds, zombies, ghosts, burning skulls, swarms, the tamed beast and the Dark Effigy.
## The player who made it counts its hits. For the others it only looks real.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")
const MonsterLooks := preload("res://scripts/monster_looks.gd")
const Walk := preload("res://scripts/walk.gd")

## How fast each kind runs, and those that stop far away from the monster.
const SPEED := {"skull": 1.7, "swarm": 1.25, "zombie": 0.75, "brute": 0.8, "construct": 1.15, "cleric": 0.95}
const FAR := ["arsonist", "sniper", "frostmage", "stormmage", "effigy", "siege", "artillery", "mortar", "mirage", "stormorb", "solerai", "slamtotem"]
const TOTEMS := ["effigy", "siege", "artillery", "mortar", "mirage", "stormorb", "slamtotem"]     # they stand where you put them

var _stood := 0.0

var fell := false             # killed by monsters, not replaced or out of time
var _hits := 0
var _ice := 0.0               # covered with ice by a Frost Mage
var _ice_look: Node3D
var _special := 3.0           # until a Frost Mage or a Cleric does its own thing
var _burn_in := 1.0
var stats := {}
var mine := true
var owner_hero: Node3D
var kind := "skeleton"
var health := 1.0
var _left := 1.0              # time it stays
var _wait := 0.5
var _look_left := 0.0
var _target: Node3D
var _model := Node3D.new()
var _arm: Node3D
var _side := randf() * TAU    # its place around the hero


func _ready() -> void:
	add_to_group("minions")
	kind = stats.look
	_left = stats.life
	health = stats.health
	add_child(_model)
	if kind in ["beast", "ghost"]:
		_build_beast()
	elif kind in ["zombie", "skull", "swarm", "solerai", "demon", "wolf"] + TOTEMS:
		_build_other()
	else:
		_build_skeleton()
	_model.scale = Vector3.ONE * stats.size * (1.55 if kind == "brute" else 1.0)
	_model.position.y = -1.7
	create_tween().tween_property(_model, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Effects.burst.call_deferred(get_parent(), position + Vector3.UP * 0.2, Color(0.8, 0.9, 0.7), Color(0.4, 0.3, 0.6, 0.0), 12, 4.0, 0.16, 0.5)
	Effects.dust.call_deferred(get_parent(), position, 5)


func is_dead() -> bool:
	return health <= 0.0


## Monsters can hit it.
func take_hit(damage: float) -> void:
	if kind in ["skull", "swarm"]:
		return
	if _ice > 0.0:
		damage *= 0.3
	health -= damage * stats.taken * (1.0 - Gear.total("minion_guard") / 100.0)
	Effects.burst(get_parent(), global_position + Vector3.UP, Color(1, 1, 0.9), Color(0.6, 0.6, 0.5, 0.0), 4, 3.0, 0.1, 0.3)
	if health <= 0.0:
		if stats.lingers > 0.0:    # Last Gasp
			health = 1.0e9
			_left = minf(_left, stats.lingers)
			return
		fell = true
		go()


## Falls apart.
func go() -> void:
	if not is_in_group("minions"):
		return
	remove_from_group("minions")
	Sound.play("bones")
	set_physics_process(false)
	health = 0.0
	Effects.burst(get_parent(), global_position + Vector3.UP * 0.6, Color(0.95, 0.93, 0.85),
			Color(0.5, 0.5, 0.45, 0.2), 12, 5.0, 0.16, 0.6, 14.0, "stone")
	var boom: float = stats.bursts_low * 10.0 + (1.5 if kind == "arsonist" else 0.0)
	if mine and boom > 0.0:
		Triggers._later(stats, "boom", "fire", stats.damage * boom, 2.6, global_position)
	if mine and fell and owner_hero.occult:
		owner_hero.occult.minion_died(stats)
	if mine and kind == "stormorb":
		owner_hero.magic.drop("shock", global_position, stats.abundant)
	if mine:
		Triggers.fire("expire", global_position, null, stats)
	queue_free()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(owner_hero):
		queue_free()
		return
	_left -= delta
	if _left <= 0.0:
		go()
		return
	_do_special(delta)
	_stood += delta
	var pace: float = 1.0 + (Gear.total("minion_speed") / 100.0 if mine and not kind in TOTEMS else 0.0)
	pace *= 1.0 + stats.speeds_up * minf(_stood / 5.0, 1.0)
	pace *= stats.pace
	_wait -= delta * pace
	_look_left -= delta
	if _look_left <= 0.0 or not is_instance_valid(_target) or not _target.is_in_group("enemies"):
		_look_left = 0.3
		_target = _find_target()
	_run(delta, pace)


func _find_target() -> Node3D:
	var best: Node3D = null
	var most: float = Tuning.minion_see
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap := enemy.global_position.distance_to(global_position)
		# Skeletons stay close to their master and do not wake sleeping groups.
		if (enemy.global_position.distance_to(owner_hero.global_position) > Tuning.minion_see + 2.0 or not enemy.is_chasing()):
			continue
		if gap < most and _clear(enemy.global_position):
			most = gap
			best = enemy
	return best


func _clear(spot: Vector3) -> bool:
	var up := Vector3.UP * 0.9
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + up, spot + up, 1)).is_empty()


func _run(delta: float, pace: float) -> void:
	var goal := owner_hero.global_position + Vector3.FORWARD.rotated(Vector3.UP, _side) * 2.2
	var stop := 0.4
	if _target:
		goal = _target.global_position
		stop = stats.range if _shoots() else 0.9 + _target.body_radius()
	if kind in TOTEMS:
		stop = 999.0
	elif global_position.distance_to(owner_hero.global_position) > 18.0:
		global_position = owner_hero.global_position
	var gap := goal - global_position
	gap.y = 0.0
	if gap.length() > stop:
		var way := gap
		if not _clear(goal):
			way = get_parent().get_map().next_step(global_position, goal) - global_position
		way.y = 0.0
		way = way.normalized()
		for other: Node3D in get_tree().get_nodes_in_group("minions"):
			var off := global_position - other.global_position
			if other != self and off.length() < 0.9:
				way += off.normalized() * 0.6 if off.length() > 0.01 else Vector3(randf() - 0.5, 0, randf() - 0.5)
		global_position += way.limit_length(1.0) * minf(8.0 * SPEED.get(kind, 1.0) * pace * delta, gap.length())
		global_position.y = 0.0
		_turn(way, delta)
	elif _target:
		_turn(gap, delta)
		if _wait <= 0.0 and kind == "arsonist":
			_lob(gap)
		elif _wait <= 0.0 and kind == "cleric":
			pass
		elif _wait <= 0.0 and _shoots():
			_shoot(gap)
		elif _wait <= 0.0:
			_wait = stats.every
			_hits += 1
			if kind == "reaver":    # every hit makes it angrier
				_wait /= 1.0 + 0.06 * minf(_hits, 12)
			var tween := create_tween()
			if kind in ["beast", "ghost", "skull", "swarm", "wolf"]:
				tween.tween_property(_model, "rotation:x", -0.4, 0.08)
				tween.tween_property(_model, "rotation:x", 0.0, 0.12)
			else:
				tween.tween_property(_arm, "rotation:x", 2.6, 0.08)
				tween.tween_property(_arm, "rotation:x", 0.2, 0.09)
			if mine:
				Triggers.strike(_target, stats, gap.normalized() * 2.0)
				var wide: float = 1.0 if kind == "brute" else stats.splashes
				if wide > 0.0:
					_splash(_target, wide, gap)


func _shoots() -> bool:
	return kind in FAR or (kind == "ghost" and stats.beast.kind in ["spitter", "caster"])


## A Brute and the support Minion Splash hit everything around the monster too.
func _splash(middle: Node3D, part: float, gap: Vector3) -> void:
	var spot := middle.global_position
	var wide := maxf(stats.blast, 1.7)
	if kind == "brute":
		Sound.play("slam")
		Effects.wave(get_parent(), spot, wide, Color(1.3, 1.1, 0.8, 0.9), 0.25)
		Effects.dust(get_parent(), spot, 6)
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if enemy != middle and enemy.global_position.distance_to(spot) < wide + enemy.body_radius():
			Triggers.strike(enemy, stats, gap.normalized() * 2.0, part)


func _shoot(gap: Vector3) -> void:
	_wait = stats.every
	var hand := global_position + Vector3.UP * 1.2
	if kind == "effigy":
		for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
			if enemy.global_position.distance_to(global_position) < stats.range:
				for i in Triggers.Occult.rots(enemy):
					_send({"look": "wisp", "speed": 15.0, "homing": 420.0, "blast": 0.5, "range": 20.0}, hand + Vector3.UP * 0.8, (enemy.global_position - global_position).normalized().rotated(Vector3.UP, (i - 1) * 0.35))
		return
	_hits += 1
	if _arm:
		var tween := create_tween()
		tween.tween_property(_arm, "rotation:x", 1.9, 0.1)
		tween.tween_property(_arm, "rotation:x", 0.2, 0.2)
	match kind:
		"siege":
			for i: int in stats.projectiles:
				_send({"form": "area", "look": "siege", "projectiles": 1, "delay": 0.45 + i * 0.12}, _target.global_position + Vector3(randf_range(-1.3, 1.3), 0, randf_range(-1.3, 1.3)) * (0.0 if i == 0 else 1.0), gap.normalized())
		"artillery": _send({"form": "area", "look": "rain", "projectiles": 1, "ticks": 4, "every": 0.18, "delay": 0.3}, _target.global_position, gap.normalized())
		"mirage":
			var shot: Dictionary = stats.load.duplicate()
			if shot.form == "shot":
				_send(shot, hand, gap.normalized())
			else:
				shot.thrown_from = hand
				_send(shot, _target.global_position, gap.normalized())
		"mortar":
			var bomb: Dictionary = stats.load.duplicate()
			bomb.thrown_from = hand
			_send(bomb, _target.global_position, gap.normalized())
		"slamtotem":
			_send({"form": "area", "look": "quake", "projectiles": 1, "delay": 0.05, "slam": false}, global_position, gap.normalized())
			if mine:
				owner_hero.warrior.slammed(global_position, 5.0)
			create_tween().tween_property(_model, "position:y", 0.0, 0.16).from(0.7)
		"stormorb": _send({"form": "chain", "range": stats.range + 2.0, "depth": 1}, global_position + Vector3.UP * 1.6, gap.normalized())
		"solerai": _send({"look": "ball", "blast": 1.1, "speed": 16.0, "homing": 120.0, "range": 12.0}, hand, gap.normalized())
		"stormmage": _send({"form": "chain", "range": stats.range + 2.0}, hand, gap.normalized())
		"frostmage": _send({"look": "lance", "speed": 21.0, "fan": 12.0, "big": 0.7}, hand, gap.normalized())
		"ghost": _send({"look": "wisp", "speed": 17.0, "homing": 120.0}, hand, gap.normalized())
		"sniper":
			_send({"look": "arrow", "speed": 26.0, "fan": 7.0}, hand, gap.normalized())
			if _hits % 5 == 0:
				_send({"form": "area", "look": "cloud", "element": "chaos", "projectiles": 1, "ticks": 8, "every": 0.4, "delay": 0.3, "blast": 2.0, "damage": stats.damage * 0.22, "poison": 0.5, "knockback": 0.0, "color": Color(0.5, 0.85, 0.25)},
						_target.global_position, gap.normalized())


## One shot with some other numbers. Goes through the hero, so copies for other players only look real.
func _send(change: Dictionary, spot: Vector3, way: Vector3) -> void:
	var shot := stats.duplicate()
	shot.form = "shot"
	shot.range = stats.range + 5.0
	shot.summoned = true
	shot.depth = 0
	shot.merge(change, true)
	shot.chased = []
	owner_hero._make(shot, spot, way)


func _do_special(delta: float) -> void:
	if _ice > 0.0:
		_ice -= delta
		if _ice <= 0.0 and is_instance_valid(_ice_look):
			_ice_look.queue_free()
	if stats.burns > 0.0:    # Infernal Legion
		_burn_in -= delta
		if _burn_in <= 0.0:
			_burn_in = 1.0
			health -= stats.health * 0.03
			Effects.burst(get_parent(), global_position + Vector3.UP * 0.6, Color(1.0, 0.7, 0.2), Color(0.9, 0.2, 0.05, 0.0), 7, 3.0, 0.24, 0.5, -2.0)
			if mine:
				Triggers._later({"id": stats.id}, "", "fire", stats.damage * stats.burns, 2.0, global_position)
			if health <= 0.0:
				fell = true
				go.call_deferred()
	if not kind in ["frostmage", "cleric"]:
		return
	_special -= delta
	if kind == "cleric" and _wait <= 0.0:
		_wait = stats.every
		for minion: Node3D in get_tree().get_nodes_in_group("minions"):
			if minion.owner_hero == owner_hero and minion.health < minion.stats.health and minion.health > 0.0:
				minion.health = minf(minion.health + minion.stats.health * 0.15, minion.stats.health)
				Effects.burst(get_parent(), minion.global_position + Vector3.UP, Color(1.0, 0.95, 0.5), Color(0.9, 0.8, 0.3, 0.0), 5, 2.0, 0.13, 0.6, -2.0)
	if _special > 0.0:
		return
	_special = 8.0 if kind == "frostmage" else 5.0
	if kind == "cleric":
		if mine and owner_hero.occult and owner_hero.occult.raise_fallen():
			Sound.play("spirit")
			Effects.wave(get_parent(), global_position, 2.0, Color(1.6, 1.4, 0.6, 0.9), 0.35)
	elif _target:
		for minion: Node3D in get_tree().get_nodes_in_group("minions"):
			if minion.owner_hero == owner_hero:
				minion.freeze_over(4.0)


## Ice armour: takes 70% less damage for a while.
func freeze_over(time: float) -> void:
	if kind in ["skull", "swarm"] + TOTEMS:
		return
	_ice = time
	if not is_instance_valid(_ice_look):
		_ice_look = Shapes.part(self, "ball", Vector3(0, 0.8 * stats.size, 0), Vector3(0.5, 0.9, 0.5) * stats.size, Effects._see_through(Color(0.6, 0.9, 1.0, 0.4)))


## Arsonist: throws bombs from a distance.
func _lob(gap: Vector3) -> void:
	_wait = stats.every
	var tween := create_tween()
	tween.tween_property(_arm, "rotation:x", 3.0, 0.1)
	tween.tween_property(_arm, "rotation:x", 0.2, 0.15)
	Sound.play("throw")
	for i: int in stats.projectiles:
		var bomb := stats.duplicate()
		bomb.merge({"form": "area", "summoned": true, "look": "grenade", "delay": 0.4, "fuse": 0.0, "projectiles": 1}, true)
		var area := preload("res://scripts/area_hit.gd").new()
		area.stats = bomb
		area.mine = mine
		area.from = global_position + Vector3.UP * 1.3
		area.position = global_position + gap + (Vector3.ZERO if i == 0 else Vector3.FORWARD.rotated(Vector3.UP, TAU * i / stats.projectiles + randf()) * 1.5)
		get_parent().add_child(area)


func _turn(way: Vector3, delta: float) -> void:
	_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-14.0 * delta))


## The looks of the monster that was tamed.
func _build_beast() -> void:
	var it: Dictionary = stats.beast
	var paint := Shapes.new_paint(it.color if kind == "beast" else it.color.lerp(Color(0.45, 0.9, 1.0), 0.65))
	_model.add_child(MonsterLooks.build(it.look, paint, it.size))
	_arm = Node3D.new()
	_model.add_child(_arm)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.72
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.position.y = 0.06
	ring.material_override = Effects._see_through(Color(0.4, 1.0, 0.5, 0.8) if kind == "beast" else Color(0.5, 0.95, 1.0, 0.8))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(ring)


func _build_skeleton() -> void:
	var bone := Shapes.paint(Color(0.93, 0.91, 0.82))
	var body := Node3D.new()
	_model.add_child(body)
	var walk := Walk.new()
	walk.body = body
	_model.add_child(walk)
	for side: float in [-1.0, 1.0]:
		MonsterLooks._limb(body, walk, Vector3(0.13 * side, 0.48, 0), 0.4, 0.065, bone, 0.0 if side > 0 else PI, null, 1.5)
	Shapes.part(body, "stick", Vector3(0, 0.75, 0), Vector3(0.05, 0.28, 0.05), bone)
	for i in 3:
		Shapes.part(body, "ball", Vector3(0, 0.75 + i * 0.13, 0), Vector3(0.17 + i * 0.03, 0.04, 0.13), bone)
	Shapes.part(body, "ball", Vector3(0, 1.28, 0), Vector3(0.23, 0.22, 0.23), bone)
	Shapes.part(body, "box", Vector3(0, 1.12, -0.08), Vector3(0.12, 0.06, 0.1), bone)
	for side: float in [-1.0, 1.0]:
		Shapes.part(body, "ball", Vector3(0.09 * side, 1.3, -0.19), Vector3(0.055, 0.06, 0.04), Shapes.paint(Color(1.3, 0.5, 2.0), true))
	MonsterLooks._limb(body, walk, Vector3(-0.26, 1.02, 0), 0.4, 0.055, bone, 0.0, null, 1.4)
	_arm = MonsterLooks._limb(body, walk, Vector3(0.26, 1.02, 0), 0.4, 0.055, bone, PI, null, 1.4)
	match kind:
		"arsonist":   # a burning bomb in the hand and a red scarf
			Shapes.part(_arm, "ball", Vector3(0, -0.5, -0.1), Vector3.ONE * 0.13, Shapes.paint(Color(0.25, 0.25, 0.28)))
			Shapes.part(_arm, "ball", Vector3(0, -0.38, -0.1), Vector3.ONE * 0.06, Shapes.paint(Color(2.0, 0.9, 0.2), true))
			Shapes.part(body, "ball", Vector3(0, 1.07, 0), Vector3(0.2, 0.07, 0.19), Shapes.paint(Color(0.85, 0.25, 0.12)))
		"sniper":   # a hood and a bow
			Shapes.part(body, "ball", Vector3(0, 1.33, 0.05), Vector3(0.27, 0.25, 0.25), Shapes.paint(Color(0.35, 0.45, 0.22)))
			Shapes.part(body, "ball", Vector3(0, 1.07, 0), Vector3(0.24, 0.09, 0.2), Shapes.paint(Color(0.35, 0.45, 0.22)))
			for side: float in [-1.0, 1.0]:
				Shapes.part(_arm, "stick", Vector3(0, -0.45 + side * 0.24, -0.08), Vector3(0.03, 0.27, 0.03), Shapes.paint(Color(0.55, 0.36, 0.18)), Vector3(18.0 * side, 0, 0))
		"frostmage", "stormmage", "cleric":   # a pointed hood, a cloak and a staff with a glowing end
			var cloth: Color = {"frostmage": Color(0.25, 0.45, 0.80), "stormmage": Color(0.40, 0.30, 0.72), "cleric": Color(0.92, 0.88, 0.72)}[kind]
			var glow: Color = {"frostmage": Color(0.8, 1.6, 2.2), "stormmage": Color(1.5, 1.3, 2.4), "cleric": Color(2.2, 1.9, 0.7)}[kind]
			Shapes.part(body, "cone", Vector3(0, 0.66, 0.02), Vector3(0.3, 0.42, 0.26), Shapes.paint(cloth))
			Shapes.part(body, "cone", Vector3(0, 1.55, 0.05), Vector3(0.24, 0.26, 0.24), Shapes.paint(cloth), Vector3(10, 0, 0))
			Shapes.part(_arm, "stick", Vector3(0, -0.4, -0.06), Vector3(0.03, 0.55, 0.03), Shapes.paint(Color(0.45, 0.32, 0.2)))
			Shapes.part(_arm, "ball", Vector3(0, 0.2, -0.06), Vector3.ONE * 0.1, Shapes.paint(glow, true))
		"brute":   # a helmet with horns and a big club
			var iron := Shapes.paint(Color(0.45, 0.46, 0.52))
			Shapes.part(body, "ball", Vector3(0, 1.38, 0.02), Vector3(0.25, 0.17, 0.25), iron)
			Shapes.part(body, "ball", Vector3(0, 0.98, 0), Vector3(0.33, 0.14, 0.2), iron)
			for side: float in [-1.0, 1.0]:
				Shapes.part(body, "cone", Vector3(0.24 * side, 1.52, 0), Vector3(0.05, 0.13, 0.05), bone, Vector3(0, 0, -35.0 * side))
			Shapes.part(_arm, "stick", Vector3(0, -0.45, -0.3), Vector3(0.05, 0.32, 0.05), Shapes.paint(Color(0.42, 0.28, 0.18)), Vector3(90, 0, 0))
			Shapes.part(_arm, "ball", Vector3(0, -0.45, -0.68), Vector3(0.15, 0.15, 0.22), Shapes.paint(Color(0.42, 0.28, 0.18)))
		"reaver":   # a red headband and an axe in each hand
			Shapes.part(body, "stick", Vector3(0, 1.36, 0), Vector3(0.235, 0.035, 0.235), Shapes.paint(Color(0.85, 0.15, 0.12)))
			for hand: Node3D in [_arm, body]:
				var at := Vector3(0, -0.45, -0.25) if hand == _arm else Vector3(-0.26, 0.58, -0.25)
				Shapes.part(hand, "stick", at, Vector3(0.025, 0.24, 0.025), Shapes.paint(Color(0.42, 0.28, 0.18)), Vector3(90, 0, 0))
				Shapes.part(hand, "box", at + Vector3(0, 0.08, -0.2), Vector3(0.02, 0.12, 0.09), Shapes.paint(Color(0.72, 0.74, 0.8)))
		"construct":   # only bones, with long claws
			for side: float in [-1.0, 1.0]:
				Shapes.part(body, "cone", Vector3(0.2 * side, 1.2, 0.12), Vector3(0.05, 0.22, 0.05), bone, Vector3(-40, 0, -20.0 * side))
			for i in 3:
				Shapes.part(_arm, "cone", Vector3(-0.06 + i * 0.06, -0.52, -0.12), Vector3(0.022, 0.16, 0.022), bone, Vector3(-90, 0, 0))
		_:
			Shapes.part(_arm, "box", Vector3(0, -0.45, -0.38), Vector3(0.045, 0.02, 0.34), Shapes.paint(Color(0.62, 0.64, 0.68)))


func _build_other() -> void:
	var body := Node3D.new()
	_model.add_child(body)
	match kind:
		"zombie":
			var skin := Shapes.paint(Color(0.50, 0.66, 0.38))
			var rags := Shapes.paint(Color(0.36, 0.28, 0.24))
			var walk := Walk.new()
			walk.body = body
			_model.add_child(walk)
			for side: float in [-1.0, 1.0]:
				MonsterLooks._limb(body, walk, Vector3(0.14 * side, 0.5, 0), 0.42, 0.1, rags, 0.0 if side > 0 else PI, skin, 1.2)
				Shapes.part(body, "ball", Vector3(0.1 * side, 1.38, -0.2), Vector3(0.05, 0.05, 0.03), Shapes.paint(Color(1.8, 1.6, 0.4), true))
			Shapes.part(body, "ball", Vector3(0, 0.82, 0), Vector3(0.28, 0.36, 0.22), rags)
			Shapes.part(body, "ball", Vector3(0, 1.33, -0.03), Vector3(0.24, 0.24, 0.23), skin)
			Shapes.part(body, "stick", Vector3(-0.28, 1.02, -0.26), Vector3(0.07, 0.24, 0.07), skin, Vector3(84, 0, 0))
			_arm = Node3D.new()
			_arm.position = Vector3(0.28, 1.02, 0)
			body.add_child(_arm)
			Shapes.part(_arm, "stick", Vector3(0, -0.04, -0.26), Vector3(0.07, 0.24, 0.07), skin, Vector3(84, 0, 0))
		"skull":
			var bone := Shapes.paint(Color(0.96, 0.90, 0.72))
			Shapes.part(body, "ball", Vector3(0, 1.0, 0), Vector3(0.22, 0.21, 0.23), bone)
			Shapes.part(body, "box", Vector3(0, 0.84, -0.08), Vector3(0.12, 0.06, 0.1), bone)
			for side: float in [-1.0, 1.0]:
				Shapes.part(body, "ball", Vector3(0.085 * side, 1.01, -0.19), Vector3(0.055, 0.06, 0.04), Shapes.paint(Color(2.4, 1.0, 0.2), true))
			var flame := Effects.trail(self, Color(1.0, 0.75, 0.25, 0.9), Color(0.95, 0.15, 0.02, 0.0), 16, 0.24, 0.4, 3.0)
			flame.position.y = 1.05
			flame.emission_sphere_radius = 0.2
		"swarm":
			for i in 7:
				Shapes.part(body, "ball", Vector3(sin(i * 2.4) * 0.35, 0.55 + 0.1 * (i % 4), cos(i * 2.4) * 0.35), Vector3(0.05, 0.04, 0.07), Shapes.paint(Color(0.22, 0.24, 0.10)))
			var bugs := Effects.trail(self, Color(0.25, 0.28, 0.08, 1.0), Color(0.45, 0.60, 0.15, 0.3), 18, 0.07, 0.5, 0.5)
			bugs.position.y = 0.6
			bugs.emission_sphere_radius = 0.5
			bugs.tangential_accel_min = 20.0
			bugs.tangential_accel_max = 30.0
		"siege", "artillery", "mortar":
			var wood := Shapes.paint(Color(0.48, 0.34, 0.20))
			var iron := Shapes.paint(Color(0.42, 0.43, 0.50))
			for i in 3:
				Shapes.part(body, "stick", Vector3(0, 0.38, 0) + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0) * 0.24, Vector3(0.05, 0.42, 0.05), wood, Vector3(-28, 0, 0).rotated(Vector3.UP, TAU * i / 3.0))
			if kind == "mortar":
				Shapes.part(body, "stick", Vector3(0, 0.95, -0.08), Vector3(0.24, 0.42, 0.24), iron, Vector3(-38, 0, 0))
				Shapes.part(body, "stick", Vector3(0, 1.2, -0.28), Vector3(0.28, 0.07, 0.28), Shapes.paint(Color(0.80, 0.62, 0.30)), Vector3(-38, 0, 0))
			else:
				Shapes.part(body, "box", Vector3(0, 0.88, -0.1), Vector3(0.09, 0.07, 0.55), wood, Vector3(-18, 0, 0))
				for side: float in [-1.0, 1.0]:
					Shapes.part(body, "stick", Vector3(0.34 * side, 1.02, -0.42), Vector3(0.05, 0.38, 0.05), iron, Vector3(0, -24.0 * side, 90))
				Shapes.part(body, "cone", Vector3(0, 1.08, -0.72), Vector3(0.09, 0.2, 0.09), Shapes.paint(Color(2.0, 0.9, 0.3), true) if kind == "siege" else iron, Vector3(-108, 0, 0))
		"wolf":
			_arm = Node3D.new()
			body.add_child(_arm)
			body.add_child(load("res://scripts/hero_looks.gd").beast("wolf"))
		"demon":
			var dark := Shapes.paint(Color(0.20, 0.10, 0.28))
			_arm = Node3D.new()
			_arm.position = Vector3(0.35, 1.15, 0)
			Shapes.part(body, "cone", Vector3(0, 0.75, 0), Vector3(0.4, 0.8, 0.34), dark)
			Shapes.part(body, "ball", Vector3(0, 1.3, 0), Vector3(0.38, 0.26, 0.28), dark)
			Shapes.part(body, "ball", Vector3(0, 1.62, -0.08), Vector3(0.22, 0.25, 0.25), dark)
			body.add_child(_arm)
			for side: float in [-1.0, 1.0]:
				Shapes.part(body, "cone", Vector3(0.17 * side, 1.95, -0.05), Vector3(0.06, 0.22, 0.06), Shapes.paint(Color(0.75, 0.68, 0.60)), Vector3(0, 0, -20 * side))
				Shapes.part(body, "ball", Vector3(0.09 * side, 1.66, -0.3), Vector3(0.05, 0.04, 0.03), Shapes.paint(Color(2.4, 0.3, 0.6), true))
				Shapes.part(body if side < 0 else _arm, "cone", Vector3(-0.38, 0.95, -0.35) if side < 0 else Vector3(0, -0.2, -0.35), Vector3(0.1, 0.42, 0.1), dark, Vector3(-80, 0, 0))
		"slamtotem":
			var rock := Shapes.paint(Color(0.58, 0.50, 0.42))
			var dark := Shapes.paint(Color(0.42, 0.35, 0.30))
			Shapes.part(body, "box", Vector3(0, 0.35, 0), Vector3(0.42, 0.35, 0.42), dark)
			Shapes.part(body, "box", Vector3(0, 1.0, 0), Vector3(0.36, 0.34, 0.36), rock, Vector3(0, 12, 0))
			Shapes.part(body, "box", Vector3(0, 1.62, 0), Vector3(0.42, 0.3, 0.42), rock, Vector3(0, -8, 0))
			for side: float in [-1.0, 1.0]:
				Shapes.part(body, "ball", Vector3(0.16 * side, 1.66, -0.42), Vector3(0.08, 0.06, 0.05), Shapes.paint(Color(2.0, 1.2, 0.3), true))
				Shapes.part(body, "cone", Vector3(0.5 * side, 1.95, 0), Vector3(0.1, 0.25, 0.1), dark, Vector3(0, 0, -30 * side))
		"stormorb":
			Shapes.part(body, "ball", Vector3(0, 1.6, 0), Vector3.ONE * 0.32, Shapes.paint(Color(1.0, 1.1, 2.4), true))
			Shapes.part(body, "ball", Vector3(0, 1.6, 0), Vector3.ONE * 0.52, Effects._see_through(Color(0.45, 0.5, 1.0, 0.4)))
			var sparks := Effects.trail(self, Color(0.95, 0.95, 1.0), Color(0.5, 0.5, 1.0, 0.0), 14, 0.1, 0.35, 0.0)
			sparks.position.y = 1.6
			sparks.emission_sphere_radius = 0.6
		"solerai":
			_arm = Node3D.new()
			body.add_child(_arm)
			Shapes.part(body, "ball", Vector3(0, 1.1, 0), Vector3.ONE * 0.19, Shapes.paint(Color(2.4, 1.6, 0.5), true))
			for i in 6:
				Shapes.part(body, "cone", Vector3(0, 1.1, 0) + Vector3(sin(i * TAU / 6.0), cos(i * TAU / 6.0), 0) * 0.3, Vector3(0.06, 0.14, 0.06), Shapes.paint(Color(2.0, 0.9, 0.2), true), Vector3(0, 0, -rad_to_deg(i * TAU / 6.0)))
			var flame := Effects.trail(self, Color(1.0, 0.8, 0.3, 0.9), Color(1.0, 0.3, 0.05, 0.0), 10, 0.16, 0.5, 1.5)
			flame.position.y = 1.05
			flame.emission_sphere_radius = 0.15
		"mirage":    # a ghost of an archer
			var air := Effects._see_through(Color(0.45, 1.0, 0.88, 0.5))
			Shapes.part(body, "cone", Vector3(0, 0.62, 0), Vector3(0.3, 0.62, 0.3), air)
			Shapes.part(body, "ball", Vector3(0, 1.38, 0), Vector3(0.21, 0.23, 0.21), air)
			_arm = Node3D.new()
			_arm.position = Vector3(0.2, 1.05, -0.3)
			body.add_child(_arm)
			for side: float in [-1.0, 1.0]:
				Shapes.part(_arm, "stick", Vector3(0, side * 0.26, 0), Vector3(0.03, 0.29, 0.03), Shapes.paint(Color(0.8, 1.7, 1.5), true), Vector3(20.0 * side, 0, 0))
		"effigy":
			var wood := Shapes.paint(Color(0.24, 0.17, 0.26))
			Shapes.part(body, "stick", Vector3(0, 0.8, 0), Vector3(0.16, 0.8, 0.16), wood)
			Shapes.part(body, "stick", Vector3(0, 1.25, 0), Vector3(0.08, 0.5, 0.08), wood, Vector3(0, 0, 90))
			Shapes.part(body, "ball", Vector3(0, 1.75, 0), Vector3(0.28, 0.33, 0.26), Shapes.paint(Color(0.80, 0.74, 0.62)))
			for side: float in [-1.0, 1.0]:
				Shapes.part(body, "ball", Vector3(0.1 * side, 1.78, -0.22), Vector3(0.07, 0.08, 0.05), Shapes.paint(Color(1.7, 0.6, 2.4), true))
				Shapes.part(body, "cone", Vector3(0.24 * side, 2.08, 0), Vector3(0.05, 0.2, 0.05), wood, Vector3(0, 0, -25.0 * side))
