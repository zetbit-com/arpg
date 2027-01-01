extends Node
## What only the Sorceress does: infusions, living bombs, storms, embers, and buffs of the elements.
## Sits on the own hero, like occult.gd, gunner.gd and wild.gd.
## Infusion: some spells leave a glowing remnant. It flies to the hero, and another spell uses it up and gets much stronger.

const Effects := preload("res://scripts/effects.gd")
const Occult := preload("res://scripts/occult.gd")
const Remnant := preload("res://scripts/remnant.gd")
const COLORS := {"fire": Color(1.0, 0.5, 0.15), "cold": Color(0.55, 0.88, 1.0), "shock": Color(0.72, 0.68, 1.0), "mana": Color(0.25, 0.5, 1.0)}
const NAMES := {"fire": "Fire Infusion", "cold": "Cold Infusion", "shock": "Lightning Infusion"}

var hero: Node3D
var _used := {}              # spell -> when, in milliseconds
var _embers: Array = []      # the small balls that wait above the hero
var _ember_in := 0.0
var _ember_stats := {}
var _storm: Tween
var _boost_at := -100000     # Ancestral Inferno
var _stage_in := 1.0
var _conflux_in := 0.0
var _outside := 0.0
var _bombs: Array = []


# --- Infusions ---

## A glowing remnant that flies to the hero.
func drop(what: String, spot: Vector3, more := 0.0) -> void:
	for i in 2 if randf() < more else 1:
		var one := Remnant.new()
		one.what = what
		one.hero = hero
		one.position = Vector3(spot.x + 0.5 * i, 0.9, spot.z)
		Net.world.add_child.call_deferred(one)


func collected(what: String) -> void:
	Sound.play("socket")
	if what == "mana":
		hero.mana = minf(hero.mana + hero.max_mana() * Tuning.mana_remnant, hero.max_mana())
		return
	var id := "inf_" + what
	var have: int = Skills.buffs[id].count if Skills.buffs.has(id) else 0
	Skills.gain(id, {}, Tuning.infusion_time, NAMES[what])
	Skills.buffs[id].count = mini(have + 1, Tuning.infusion_most)


func take(what: String, stats: Dictionary) -> bool:
	var id := "inf_" + what
	if not Skills.buffs.has(id):
		return false
	Skills.buffs[id].count -= 1
	if Skills.buffs[id].count <= 0:
		Skills.buffs.erase(id)
	stats.damage *= 1.0 + stats.infusion
	Effects.burst(Net.world, hero._hand_spot(), COLORS[what].lightened(0.4), Color(COLORS[what], 0.0), 16, 6.0, 0.17, 0.4)
	Effects.wave(Net.world, hero.global_position, 1.6, Color(COLORS[what] * 1.8, 0.95), 0.25)
	return true


# --- Before a spell is used ---

func prepare(spell: String, stats: Dictionary) -> void:
	var now := Time.get_ticks_msec()
	if stats.shifting > 0.0:
		stats.time /= 1.0 + stats.shifting * _used.keys().filter(func(id: String) -> bool: return now - _used[id] < 8000).size()
	if stats.zenith > 0.0 and hero.mana > hero.max_mana() * 0.8:
		stats.damage *= 1.0 + stats.zenith
	if stats.swells > 0.0:
		stats.blast *= 1.0 + stats.swells * clampi(int(Skills.since_used(spell)), 0, 3)
	if stats.inferno > 0.0 and now - _boost_at > 6000:
		_boost_at = now
		stats.damage *= 1.0 + stats.inferno
		stats.boost *= 1.5
		Effects.wave(Net.world, hero.global_position, 2.4, Color(2.2, 1.0, 0.3, 0.95), 0.3)
	if not stats.infused.is_empty() and take(stats.infused.element, stats):
		stats.damage *= 1.0 + stats.infused.more
	match spell:
		"arc":
			if take("shock", stats):
				stats.damage *= 2.0
				stats.jumps += 5
		"frostdarts":
			if take("cold", stats):
				stats.leaves = {"look": "cold", "part": 1.3, "blast": 2.0}
		"balllightning":
			if take("fire", stats):
				stats.leaves = {"look": "boom", "part": 9.0, "blast": 3.0, "element": "fire"}
				stats.speed *= 0.75
		"ember":
			if take("shock", stats):
				stats.beam = 0.7
		"frostwall":
			if take("shock", stats):
				stats.extra = stats.extra.duplicate(true)
				var old: Array = stats.extra.get("shock", [0.0, 1.0, 1.0])
				stats.extra["shock"] = [old[0] + 1.0, old[1] * 1.5, old[2]]
		"incinerate":
			if not Skills.buffs.has("whitehot") and take("fire", stats):
				Skills.gain("whitehot", {}, 5.0, "White-Hot")
			if Skills.buffs.has("whitehot"):
				stats.damage *= 1.8
				stats.range *= 1.25
				stats.big *= 1.4
	_used[spell] = now


# --- When it is used ---

func cast(spell: String, stats: Dictionary) -> void:
	var is_spell: bool = "Spell" in Gems.SKILLS[spell].tags
	if stats.wild > 0.0 and stats.form == "shot" and randf() < stats.wild:
		var ring := stats.duplicate()
		ring.merge({"projectiles": 8, "around": true, "chased": [], "wild": 0.0}, true)
		hero.spawn(ring, hero._hand_spot(), hero.aim())
	if is_spell:
		for orb: Node3D in hero.my_minions("stormorb"):
			if orb.global_position.distance_to(hero.global_position) < 11.0:
				orb._wait = minf(orb._wait, 0.05)
		if Skills.buffs.has("archmage"):
			hero.mana = maxf(hero.mana - hero.max_mana() * 0.04, 0.0)
		if Skills.buffs.has("solerai") and stats.element == "fire" and spell != "solerai" and stats.role in ["area", "single"]:
			_call_spirit()
	match spell:
		"archmage": Skills.buffs["archmage"].gives["gain_shock"] = clampi(roundi(hero.max_mana() * 0.1), 15, 60)
		"conflux": _conflux_in = 0.0
		"arcticarmour": Skills.buffs["arcticarmour"].count = 1
		"convalescence":
			hero._shield_wait = 0.0
			hero.shield = minf(hero.shield + hero.max_shield() * 0.2, hero.max_shield())
		"snap": _snap(stats)
		"livingbomb": _plant(stats)
		"ember": _add_ember(stats)
		"firestorm": _start_storm(stats)
		"frostbomb":
			for i: int in stats.projectiles:
				var spot: Vector3 = stats.spot if i == 0 else hero.wild._around(stats.spot, 3.5, 2.0)
				hero.wild._drop(stats, {"form": "zone", "damage": stats.damage * 0.1, "projectiles": 1}, spot, 0.05)
				hero.wild._drop(stats, {"form": "area", "look": "cold", "projectiles": 1, "blast": stats.blast * 1.25, "power": stats.power * 1.5, "knockback": 8.0}, spot, stats.life + 0.1)
				get_tree().create_timer(stats.life + 0.1, false).timeout.connect(func() -> void:
					if is_instance_valid(hero) and hero.is_inside_tree():
						drop("cold", spot, stats.abundant))
		"conduit": _conduit(stats)
		"lightningwarp": _warp(stats)
		"manatempest":
			for old: Node3D in get_tree().get_nodes_in_group("tempests"):
				if old.mine:
					old._left = 0.0
			_outside = 0.0
			hero.wild._drop(stats, {"form": "zone"}, hero.global_position, 0.02)


func _foes(spot: Vector3, far: float) -> Array:
	var near := get_tree().get_nodes_in_group("enemies").filter(func(enemy: Node3D) -> bool:
		return enemy.global_position.distance_to(spot) < far + enemy.body_radius())
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(spot) < b.global_position.distance_squared_to(spot))
	return near


func _has(enemy: Node3D, element: String) -> bool:
	match element:
		"fire": return enemy.ailments.is_burning()
		"cold": return enemy.is_cold()
	return enemy.ailments.is_shocked()


## Snap: what burns, freezes or is shocked explodes, and so does everything close by with the same.
func _snap(stats: Dictionary) -> void:
	var done := false
	for bolt: Node3D in get_tree().get_nodes_in_group("frostbolts"):
		if bolt.mine and bolt.global_position.distance_to(stats.spot) < 4.0:
			Triggers._later(stats, "cold", "cold", stats.damage * 2.0, stats.blast * 1.9, bolt.global_position)
			bolt.queue_free()
			drop("cold", bolt.global_position, stats.abundant)
			done = true
			break
	var near := _foes(stats.spot, 4.5)
	for element: String in ["fire", "cold", "shock"]:
		var first: Array = near.filter(func(enemy: Node3D) -> bool: return _has(enemy, element))
		if first.is_empty():
			continue
		done = true
		drop(element, first[0].global_position, stats.abundant)
		for enemy: Node3D in _foes(first[0].global_position, 6.0).filter(func(one: Node3D) -> bool: return _has(one, element)):
			Triggers._later(stats, {"fire": "boom", "cold": "cold", "shock": "shock"}[element], element, stats.damage, stats.blast, enemy.global_position)
			match element:
				"fire": enemy.ailments._burn_left = 0.0
				"cold":
					if enemy.is_frozen():
						enemy.thaw()
				"shock": enemy.ailments.shock_left = 0.0
	if not done:    # nothing to set off: only a small burst
		Triggers._later(stats, "cold", "cold", stats.damage * 0.5, stats.blast, stats.spot)


func _plant(stats: Dictionary) -> void:
	var near := _foes(stats.spot, 5.0).filter(func(enemy: Node3D) -> bool: return not enemy.has_meta("bomb"))
	if near.is_empty():
		Triggers._later(stats, "boom", "fire", stats.damage * 0.5, stats.blast, stats.spot)
		return
	var host: Node3D = near[0]
	_bombs = _bombs.filter(func(one: Variant) -> bool: return is_instance_valid(one) and one.has_meta("bomb"))
	if _bombs.size() >= stats.most:
		_blow(_bombs.pop_front())
	var glow := Effects.trail(host, Color(1.0, 0.75, 0.25, 0.95), Color(1.0, 0.2, 0.05, 0.0), 16, 0.2, 0.5, 2.5)
	glow.position.y = 1.0 * host.size
	host.set_meta("bomb", {"stats": stats, "need": minf(host.full_health() * 0.25, stats.hurt * 5.0), "until": Time.get_ticks_msec() + int(stats.life * 1000), "look": glow})
	_bombs.append(host)


func _blow(host: Node3D) -> void:
	var bomb: Dictionary = host.get_meta("bomb")
	host.remove_meta("bomb")
	_bombs.erase(host)
	if is_instance_valid(bomb.look):
		bomb.look.queue_free()
	if bomb.until < Time.get_ticks_msec() - 500:
		return
	Triggers._later(bomb.stats, "boom", "fire", bomb.stats.damage, bomb.stats.blast, host.global_position)
	drop("fire", host.global_position, bomb.stats.abundant)


func _add_ember(stats: Dictionary) -> void:
	_ember_stats = stats
	_ember_in = 0.9
	for i: int in 1 + (stats.projectiles - 1):
		if _embers.size() >= 9:
			break
		var ball := Effects.trail(hero, Color(1.0, 0.8, 0.3, 0.95), Color(1.0, 0.25, 0.05, 0.0), 9, 0.2, 0.35, 1.0)
		ball.emission_sphere_radius = 0.06
		_embers.append(ball)


## All embers fly, each to another monster. The later ones are stronger.
func _fire_embers() -> void:
	var near := _foes(hero.global_position, 14.0)
	for i in _embers.size():
		var from: Vector3 = _embers[i].global_position
		_embers[i].queue_free()
		var way: Vector3 = hero.aim()
		if not near.is_empty():
			way = near[i % near.size()].global_position - hero.global_position
			way.y = 0.0
			way = way.normalized()
		hero.wild._drop(_ember_stats, {"form": "shot", "look": "ball", "projectiles": 1, "damage": _ember_stats.damage * (1.0 + 0.08 * i)}, Vector3(from.x, 1.1, from.z), 0.01 + i * 0.05, way)
	_embers.clear()


## Firestorm: bolts of fire for 6 seconds, some of them straight on monsters.
func _start_storm(stats: Dictionary) -> void:
	if _storm:
		_storm.kill()
	var fire := take("fire", stats)
	var cold := take("cold", stats)
	var shock := take("shock", stats)
	if fire:
		stats.damage *= 1.5
	var wide: float = 3.2 * stats.blast / maxf(Tuning.skills.firestorm.blast, 0.1) * (1.45 if fire else 1.0)
	var spot: Vector3 = stats.spot
	Effects.mark(Net.world, spot, wide, Color(0.9, 0.3, 0.05, 0.3), stats.life)
	_storm = create_tween().set_loops(int(stats.life / (0.11 if fire else 0.19)))
	_storm.tween_interval(0.11 if fire else 0.19)
	_storm.tween_callback(func() -> void:
		_storm_bolt(stats, spot, wide, "rainfire", "fire", 1.0, 1.0)
		if cold and randf() < 0.45:
			_storm_bolt(stats, spot, wide, "hail", "cold", 0.9, 1.3)
		if shock and randf() < 0.45:
			_storm_bolt(stats, spot, wide, "shock", "shock", 1.1, 0.9))


func _storm_bolt(stats: Dictionary, spot: Vector3, wide: float, look: String, element: String, part: float, size: float) -> void:
	var goal: Vector3 = hero.wild._around(spot, wide, 0.0)
	if randf() < 0.5:
		var near := _foes(spot, wide)
		if not near.is_empty():
			goal = near.pick_random().global_position
	var made := stats.duplicate()
	made.merge({"form": "area", "look": look, "element": element, "damage": stats.damage * part, "blast": stats.blast * size, "delay": 0.0, "projectiles": 1, "depth": 1, "chased": [], "color": COLORS[element]}, true)
	hero.spawn(made, Vector3(goal.x, 0, goal.z), Vector3.FORWARD)


## Lightning on everything in front.
func _conduit(stats: Dictionary) -> void:
	var aim: Vector3 = hero.aim()
	var hits := _foes(hero.global_position, stats.range).filter(func(enemy: Node3D) -> bool:
		var gap := enemy.global_position - hero.global_position
		gap.y = 0.0
		return gap.length() < 1.5 or aim.angle_to(gap) < 0.62)
	Sound.play("lightning")
	for i in 7:
		var spot: Vector3 = hero.global_position + aim.rotated(Vector3.UP, randf_range(-0.55, 0.55)) * randf_range(2.0, stats.range)
		Effects.spark(Net.world, spot + Vector3(0.5, 7.0, -0.5), spot)
	for i in mini(hits.size(), 20):
		var enemy: Node3D = hits[i]
		var strong: bool = enemy.ailments.is_shocked()
		hero.wild._drop(stats, {"form": "area", "look": "shock", "blast": 0.5, "damage": stats.damage * (2.4 if strong else 1.0), "projectiles": 1}, enemy.global_position, 0.05 + 0.02 * i)


# --- Lightning Warp ---

func _weak_enough(enemy: Node3D) -> bool:
	return enemy.health_part() < (0.08 if enemy.rank == "rare" or enemy.is_in_group("boss") else 0.3)


func _warp(stats: Dictionary) -> void:
	var near := _foes(stats.spot, 4.0)
	if near.is_empty():
		Triggers._later(stats, "shock", "shock", stats.damage * 0.35, stats.blast, stats.spot)
		return
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.health_part() < b.health_part())
	var goal: Node3D = near[0]
	if _weak_enough(goal):
		var from: Vector3 = hero.global_position
		var spot: Vector3 = hero._reachable(goal.global_position, stats.range + 3.0)
		hero.global_position = spot
		hero.reset_physics_interpolation()
		hero._safe_left = maxf(hero._safe_left, 0.3)
		Effects.spark(Net.world, from + Vector3.UP, spot + Vector3.UP)
		Sound.play("blink")
		_burst_open(goal, stats)
	else:
		goal.set_meta("warp", {"stats": stats, "until": Time.get_ticks_msec() + 6000})
		Effects.trail(goal, Color(0.85, 0.82, 1.0), Color(0.5, 0.45, 1.0, 0.0), 10, 0.13, 0.4, 0.5).position.y = 1.4 * goal.size
		Triggers._later(stats, "shock", "shock", stats.damage * 0.35, 1.6, goal.global_position)


func _burst_open(enemy: Node3D, stats: Dictionary) -> void:
	enemy.remove_meta("warp")
	Triggers._later(stats, "voltaic", "shock", stats.damage, stats.blast, enemy.global_position)
	drop("shock", enemy.global_position, stats.abundant)
	if not enemy.is_in_group("boss"):
		enemy.take_hit.call_deferred(enemy.full_health(), Vector3.ZERO)


func _call_spirit() -> void:
	var made := Gems.spell_stats("solerai")
	made.merge({"form": "minion", "look": "solerai", "health": hero.max_health() * 0.4, "life": 9.0, "most": 5, "count": 1, "range": 9.0, "every": 0.9}, true)
	hero.spawn(made, hero.wild._around(hero.global_position, 1.8, 1.2), hero.aim())


# --- Hits ---

func hit(enemy: Node3D, stats: Dictionary, damage: float) -> void:
	var alive := enemy.is_in_group("enemies")
	if enemy.has_meta("bomb"):
		var bomb: Dictionary = enemy.get_meta("bomb")
		bomb.need -= damage
		if bomb.need <= 0.0 and alive:
			_blow(enemy)
	if alive and enemy.has_meta("warp"):
		var warp: Dictionary = enemy.get_meta("warp")
		if warp.until < Time.get_ticks_msec():
			enemy.remove_meta("warp")
		elif _weak_enough(enemy):
			_burst_open(enemy, warp.stats)
	if not alive:
		return
	if stats.id == "frostdarts" and stats.depth == 0 and enemy.is_cold():
		Triggers._later(stats, "cold", "cold", stats.damage * 0.9, 1.7, enemy.global_position)
	if stats.wildfire > 0.0 and enemy.ailments.is_burning() and int(enemy.get_meta("wildfire", 0)) < Time.get_ticks_msec():
		enemy.set_meta("wildfire", Time.get_ticks_msec() + 2000)
		for other: Node3D in _foes(enemy.global_position, 2.8):
			if other != enemy:
				Triggers.add_dot(other, "fire", damage * stats.wildfire, 3.0)
	if Skills.buffs.has("siphon"):
		var now := int(enemy.ailments.is_burning()) + 2 * int(enemy.is_frozen()) + 4 * int(enemy.ailments.is_shocked())
		var fresh: int = now & ~int(enemy.get_meta("siphoned", 0))
		enemy.set_meta("siphoned", now)
		for i in 3:
			if fresh & (1 << i) and randf() < (0.6 if enemy.rank == "rare" or enemy.is_in_group("boss") else 0.2):
				drop(["fire", "cold", "shock"][i], enemy.global_position)
	if Skills.buffs.has("manaremnants") and (enemy.rank == "rare" or enemy.is_in_group("boss")) and randf() < 0.05:
		drop("mana", enemy.global_position)


func enemy_died(enemy: Node3D) -> void:
	if enemy.has_meta("bomb"):
		_blow(enemy)
	if Skills.buffs.has("manaremnants") and randf() < 0.25 and (_has(enemy, "fire") or _has(enemy, "cold") or _has(enemy, "shock")):
		drop("mana", enemy.global_position)


## Arctic Armour: the ice breaks into the faces of everybody close by.
func hurt() -> void:
	if not Skills.buffs.has("arcticarmour") or Skills.buffs["arcticarmour"].get("count", 0) <= 0:
		return
	Skills.buffs["arcticarmour"].count -= 1
	_stage_in = 1.0
	var made: Dictionary = Gems._fresh_stats({"id": "arcticarmour", "form": "area", "look": "cold", "element": "cold", "blast": 3.0, "power": 3.0, "knockback": 5.0, "depth": 1, "color": COLORS.cold})
	made.damage = Gems.spell_stats("arcticarmour").damage
	hero.spawn(made, hero.global_position, Vector3.FORWARD)


func _physics_process(delta: float) -> void:
	if not _embers.is_empty():
		for i in _embers.size():
			_embers[i].position = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / _embers.size() + Time.get_ticks_msec() * 0.003) * 0.6 + Vector3.UP * 2.0
		_ember_in -= delta
		if _ember_in <= 0.0 or _embers.size() >= 9:
			_fire_embers()
	if Skills.buffs.has("conflux"):
		_conflux_in -= delta
		if _conflux_in <= 0.0:
			_conflux_in = 5.0
			var element: String = ["fire", "cold", "shock"].pick_random()
			Skills.buffs["conflux"].gives = {element: 60}
			Effects.wave(Net.world, hero.global_position, 1.8, Color(COLORS[element] * 1.8, 0.95), 0.35)
	if Skills.buffs.has("arcticarmour"):
		_stage_in -= delta
		if _stage_in <= 0.0 and Skills.buffs["arcticarmour"].get("count", 0) < 3:
			_stage_in = 1.0
			Skills.buffs["arcticarmour"].count = Skills.buffs["arcticarmour"].get("count", 0) + 1
	if Skills.buffs.has("convalescence"):
		hero._shield_wait = 0.0
	for id: String in Skills.buffs.keys():
		if Skills.buffs[id].get("mystic", 0.0) > 0.0 and hero.max_shield() > 0.0 and hero.shield > hero.max_shield() * 0.95:
			Skills.gain("mystic", {"spell": Skills.buffs[id].mystic}, 0.5, "Mysticism")
			break
	_keep_tempest(delta)


## Mana Tempest: strong while the hero stands in it, but it eats his mana.
func _keep_tempest(delta: float) -> void:
	for storm: Node3D in get_tree().get_nodes_in_group("tempests"):
		if not storm.mine or storm._left <= 0.3:
			continue
		if storm.touches(hero.global_position):
			_outside = 0.0
			hero.mana -= hero.max_mana() * 0.09 * delta
			Skills.gain("tempest", {"gain_shock": storm.stats.strength, "cast_speed": 15}, 2.0, "Mana Tempest")
		else:
			_outside += delta
		if hero.mana < 1.0 or _outside > 2.5:
			hero.mana = maxf(hero.mana, 0.0)
			storm._left = 0.05
