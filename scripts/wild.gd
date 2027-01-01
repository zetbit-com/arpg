extends Node
## What only the Ranger and the Huntress do: marks, things in the ground, volleys, charges, and buffs that look at every hit.
## Sits on the own hero, like occult.gd and gunner.gd.

const Effects := preload("res://scripts/effects.gd")
const MARKS := {"sniper": Color(1.0, 0.35, 0.25), "voltaic": Color(0.70, 0.66, 1.0), "freezing": Color(0.55, 0.88, 1.0), "bloodhound": Color(0.85, 0.12, 0.18)}

var hero: Node3D
var stored := 0.0           # poison for Plague Bearer
var shot_at := -100.0       # when a projectile and a melee hit last landed, in seconds
var struck_at := -100.0
var _affinity := {"fire": 0.0, "cold": 0.0, "shock": 0.0}
var _stage_in := 1.3
var _frenzy_in := 0.0
var _charged := 0
var _ancestors := 0.0


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


# --- Before a skill is used ---

func prepare(spell: String, stats: Dictionary) -> void:
	if stats.pursuit > 0.0 and _now() - shot_at < 8.0:
		stats.damage *= 1.0 + stats.pursuit
	if stats.retreat > 0.0 and _now() - struck_at < 8.0:
		stats.damage *= 1.0 + stats.retreat
	if stats.rage_cost > 0.0 and Skills.rage() >= 8.0:
		Skills.add_rage(-8.0)
		stats.damage *= 1.0 + stats.rage_cost
	if stats.charged > 0.0:    # Charged Shots
		_charged += 1
		if _charged % 3 == 0:
			stats.extra = stats.extra.duplicate(true)
			var old: Array = stats.extra.get("shock", [0.0, 1.0, 1.0])
			stats.extra["shock"] = [old[0] + stats.charged, old[1], old[2]]
			hero.mana = minf(hero.mana + stats.mana, hero.max_mana())
			Effects.burst(Net.world, hero._hand_spot(), Color(0.9, 0.9, 1.0), Color(0.5, 0.5, 1.0, 0.0), 8, 5.0, 0.14, 0.3)
	if stats.ancestral > 0.0 and _ancestors <= 0.0:
		_ancestors = 4.0
		stats.damage *= 1.0 + stats.ancestral
		stats.reach *= 1.5
		stats.angle = 360.0
		Effects.wave(Net.world, hero.global_position, stats.reach, Color(1.8, 1.3, 0.5, 0.95), 0.3)
	match spell:
		"rainofarrows":
			if Skills.use_charge():
				stats.ticks *= 2
		"spiral":
			var used := Skills.take_charges()
			stats.damage *= 1.0 + 0.4 * used
			stats.ricochet += mini(used, 2)
		"explosivespear":
			if Skills.use_charge():
				stats.fuse = 0.05
				stats.damage *= 1.6
				stats.blast *= 1.25
		"stormlance":
			if Skills.use_charge():
				stats.every *= 0.5


# --- When it is used ---

func cast(spell: String, stats: Dictionary) -> void:
	var aim: Vector3 = hero.aim()
	match spell:
		"freezingsalvo":
			var count: int = clampi(3 + int(stats.waited * 1.8), 3, 12) + (stats.projectiles - 1)
			for i in count:
				var goal := _around(stats.spot, 2.6, 0.2)
				_drop(stats, {"form": "area", "look": "hail"}, goal, 0.15 + i * 0.07)
			for shard: Node3D in get_tree().get_nodes_in_group("mines"):
				if shard.mine and shard.stats.trigger == "step" and shard.global_position.distance_to(stats.spot) < 4.5:
					shard.go_off()
		"magnetic": _magnetic(stats)
		"tornadoshot":
			var old := get_tree().get_nodes_in_group("tornadoes").filter(func(one: Node3D) -> bool: return one.mine)
			if old.size() >= 2:
				old[0]._left = 0.0
			_drop(stats, {"form": "zone"}, stats.spot, 0.3)
		"stormlance":
			for i: int in stats.projectiles:
				_drop(stats, {"form": "zone", "projectiles": 1}, stats.spot if i == 0 else _around(stats.spot, 3.4, 1.2), 0.25)
		"escapeshot": scatter("escapeshot", "fragment", hero.global_position, 6, 1.8, {"element": "cold", "damage": stats.damage * 0.4, "power": 2.0, "life": 5.0, "color": stats.color})
		"disengage": Skills.add_charge()
		"toxicdomain": _drop(stats, {"form": "zone"}, hero.global_position, 0.0)
		"vinearrow":
			for i: int in stats.projectiles:
				_drop(stats, {"form": "zone", "projectiles": 1}, stats.spot if i == 0 else _around(stats.spot, 3.4, 0.8), 0.3)
		"toxicgrowth":
			for i: int in stats.count + (stats.projectiles - 1):
				lay(stats, _around(stats.spot, 2.3, 0.2), 0.25 + 0.05 * i)
		"spiral": _spiral(stats)
		"snipermark", "voltmark", "freezingmark", "bloodmark": _mark(stats)
		"plaguebearer":
			var made := stats.duplicate()
			made.merge({"form": "area", "look": "plague", "damage": stats.damage + stored, "blast": minf(stats.blast * (1.0 + stored / maxf(stats.damage, 1.0) * 0.12), 6.5)}, true)
			stored = 0.0
			made.chased = []
			hero.spawn(made, hero.global_position, aim)
		"sundering": _sunder(stats)
		"whirlance":
			var strong := Skills.use_charge()
			_drop(stats, {"form": "zone", "look": "whirl", "enter": true, "base": 0.3, "damage": stats.damage * 0.3, "stage": 2 if strong else 1}, stats.spot, 0.3)
		"serpent":
			var count: int = 1 + Skills.take_charges()
			for i in count:
				_drop(stats, {"form": "line", "damage": stats.damage * (1.0 if i == 0 else 0.6)}, hero.global_position, 0.12 + i * 0.2, aim.rotated(Vector3.UP, 0.0 if i == 0 else randf_range(-0.16, 0.16)))
		"rapidassault":
			for i in 5:
				var stab := stats.duplicate()
				stab.third = {}
				stab.step_in = 0.0
				if i == 4:
					stab.merge({"damage": stats.damage * 1.6, "bleed": 1.4, "slows": 2.0, "knockback": 8.0}, true)
				get_tree().create_timer(0.09 * (i + 1), false).timeout.connect(func() -> void:
					if is_instance_valid(hero) and not hero.is_dead():
						hero._release(spell, stab))
		"spearfield":
			for i: int in stats.count + (stats.projectiles - 1) * 3:
				var spot: Vector3 = hero._before_wall(hero.global_position, aim.rotated(Vector3.UP, randf_range(-0.55, 0.55)) * (1.6 + 4.8 * sqrt(randf())))
				lay(stats, spot, 0.08 + 0.02 * i)
		"bloodrage":
			var got := 1 + int(Skills.rage() / 7.0)
			Skills.buffs.erase("rage")
			for i in got:
				Skills.add_charge()
	if stats.spectral > 0.0 and stats.form == "shot":    # Spectral Volley: the same shot again, later
		var ghost := stats.duplicate()
		ghost.merge({"damage": stats.damage * stats.spectral, "spectral": 0.0, "depth": 1, "color": Color(0.7, 0.95, 1.0)}, true)
		_drop(ghost, {}, hero._hand_spot(), 1.3, aim)
	if Skills.buffs.has("barrage") and stats.form in ["shot", "area"] and not stats.role in ["buff", "move"] and not stats.here:
		var barrage: Dictionary = Skills.buffs["barrage"]
		for i: int in barrage.more:
			var again := stats.duplicate()
			again.damage *= 0.5
			get_tree().create_timer(0.1 * (i + 1), false).timeout.connect(func() -> void:
				if is_instance_valid(hero) and not hero.is_dead():
					hero._release(spell, again))
		barrage.count -= 1
		if barrage.count <= 0:
			Skills.buffs.erase("barrage")
	if spell == "barrage":
		Skills.buffs["barrage"].count = 4
		Skills.buffs["barrage"].more = 2 + mini(Skills.take_charges(), 3)


func _around(spot: Vector3, far: float, least: float) -> Vector3:
	return hero._before_wall(spot, Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * lerpf(least, far, sqrt(randf())))


func _drop(stats: Dictionary, change: Dictionary, spot: Vector3, time: float, way := Vector3.FORWARD) -> void:
	get_tree().create_timer(maxf(time, 0.01), false).timeout.connect(func() -> void:
		if is_instance_valid(hero) and hero.is_inside_tree():
			var made := stats.duplicate()
			made.merge(change, true)
			made.chased = []
			hero.spawn(made, Vector3(spot.x, spot.y if made.form == "shot" else 0.0, spot.z), way))


## Something that waits on the ground, see mine.gd. The oldest ones make room.
func lay(stats: Dictionary, spot: Vector3, time := 0.0) -> void:
	var old := get_tree().get_nodes_in_group("mines").filter(func(one: Node3D) -> bool: return one.owner_hero == hero and one.stats.id == stats.id)
	if old.size() >= stats.most:
		old[0].queue_free()
	_drop(stats, {"form": "mine", "projectiles": 1}, spot, time)


## Ice fragments, caltrops: made by something else than a skill of their own.
func scatter(id: String, piece: String, spot: Vector3, count: int, far: float, numbers: Dictionary) -> void:
	var made: Dictionary = Gems._fresh_stats({"id": id, "piece": piece, "trigger": "step", "life": 6.0, "most": 24, "blast": 1.3, "knockback": 1.0, "depth": 1})
	made.merge(numbers, true)
	for i in count:
		lay(made, hero._before_wall(spot, Vector3.FORWARD.rotated(Vector3.UP, TAU * i / count + randf() * 0.6) * far * randf_range(0.6, 1.1)), 0.02)


func _power() -> float:
	return Gear.weapon_damage() * Gems.increases("Attack", "") * Passives.damage_factor(false) * (1.0 + Tuning.damage_per_gem_level * (Gems.best_gem() - 1))


# --- Bow ---

## Missiles for every rod and bolt in the ground. Without any they look for monsters.
func _magnetic(stats: Dictionary) -> void:
	var goals: Array = (get_tree().get_nodes_in_group("rods").filter(func(one: Node3D) -> bool: return one.stats.wakes == "shock") \
			+ get_tree().get_nodes_in_group("mines").filter(func(one: Node3D) -> bool: return one.stats.trigger == "spark")) \
			.filter(func(one: Node3D) -> bool: return one.mine and one.global_position.distance_to(stats.spot) < 9.0)
	for i in mini(goals.size(), 8 + stats.projectiles - 1):
		_drop(stats, {"form": "area", "look": "voltaic", "damage": stats.damage * 1.7, "blast": stats.blast * 1.5}, goals[i].global_position, 0.25 + i * 0.07)
		if goals[i].has_method("go"):
			goals[i].go()
		else:
			goals[i].queue_free()
	if goals.is_empty():
		for i: int in 3 + stats.projectiles - 1:
			_drop(stats, {"form": "area", "look": "shock"}, _around(stats.spot, 1.8, 0.0), 0.25 + i * 0.07)


## Arrows in a circle, straight at monsters when there are some.
func _spiral(stats: Dictionary) -> void:
	var done := {}
	var start := randf() * TAU
	for i in 20:
		get_tree().create_timer(0.02 + i * 0.04, false).timeout.connect(func() -> void:
			if not is_instance_valid(hero) or hero.is_dead():
				return
			var way := Vector3.FORWARD.rotated(Vector3.UP, start + TAU * i / 10.0)
			var best := 11.0
			for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
				var gap: Vector3 = enemy.global_position - hero.global_position
				gap.y = 0.0
				if gap.length() < best and done.get(enemy.get_instance_id(), 0) < 1 + i / 7:
					best = gap.length()
					way = gap.normalized()
					done["next"] = enemy.get_instance_id()
			if done.has("next"):
				done[done.next] = done.get(done.next, 0) + 1
				done.erase("next")
			var made := stats.duplicate()
			made.merge({"form": "shot", "look": "knife" if stats.look == "knife" else "arrow", "chased": []}, true)
			hero._model.rotation.y = atan2(-way.x, -way.z)
			hero.spawn(made, hero._hand_spot(), way))


# --- Marks ---

func _mark(stats: Dictionary) -> void:
	var best: Node3D = null
	var far := 7.0
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap: float = enemy.global_position.distance_to(stats.spot) - (2.0 if enemy.rank == "rare" or enemy.is_in_group("boss") else 0.0)
		if gap < far:
			far = gap
			best = enemy
	if best == null:
		Gems.message.emit("No monster there to mark")
		return
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):    # only one at a time of each kind
		if enemy.get_meta("mark", {}).get("kind", "") == stats.mark:
			_unmark(enemy)
	var ring := Effects.trail(best, Color(MARKS[stats.mark] * 1.5, 0.95), Color(MARKS[stats.mark], 0.0), 14, 0.16, 0.7, 0.6)
	ring.position.y = 2.2 * best.size
	ring.emission_sphere_radius = 0.35 * best.size
	best.set_meta("mark", {"kind": stats.mark, "until": _now() + stats.life, "stats": stats, "look": ring, "again": stats.eternal})
	var until := Time.get_ticks_msec() + int(stats.life * 1000)
	if stats.mark == "voltaic":
		best.set_meta("exposed_shock", [0.25, until])
	elif stats.mark == "freezing":
		best.set_meta("exposed_cold", [0.25, until])
	Sound.play("socket")
	Effects.wave(Net.world, best.global_position, 1.6, Color(MARKS[stats.mark] * 1.8, 0.95), 0.35)
	var tween := ring.create_tween()
	tween.tween_interval(stats.life)
	tween.tween_callback(ring.queue_free)


func marked(enemy: Node3D) -> Dictionary:
	var mark: Dictionary = enemy.get_meta("mark", {})
	return mark if not mark.is_empty() and mark.until > _now() else {}


func _unmark(enemy: Node3D) -> void:
	var mark: Dictionary = enemy.get_meta("mark", {})
	if is_instance_valid(mark.get("look")):
		mark.look.queue_free()
	enemy.remove_meta("mark")


## The mark does its thing and is used up.
func _set_off(enemy: Node3D, mark: Dictionary) -> void:
	var strong := 3 if enemy.is_in_group("boss") else (2 if enemy.rank == "rare" else 1)
	match mark.kind:
		"sniper":
			for i in strong:
				Skills.add_charge()
		"voltaic": Skills.gain("voltaic", {"gain_shock": 30}, 10.0, "Voltaic Mark")
		"freezing": Skills.gain("freezing", {"gain_cold": 30}, 10.0, "Freezing Mark")
		"bloodhound": Triggers._later(mark.stats, "gore", "", mark.stats.hurt * 3.5, 3.0, enemy.global_position)
	if mark.stats.mark_boom > 0.0:
		Triggers._later(mark.stats, "shock", "shock", mark.stats.hurt * mark.stats.mark_boom, 2.8, enemy.global_position)
	Effects.wave(Net.world, enemy.global_position, 2.0, Color(MARKS[mark.kind] * 1.8, 0.95), 0.3)
	Sound.play("crit")
	if mark.again:
		mark.again = false
	else:
		_unmark(enemy)


# --- Spear ---

## Every ailment on the monsters around explodes.
func _sunder(stats: Dictionary) -> void:
	Effects.wave(Net.world, hero.global_position, stats.blast, Color(1.3, 1.3, 1.6, 0.9), 0.35)
	Sound.play("slam")
	var found := 0
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if enemy.global_position.distance_to(hero.global_position) > stats.blast + enemy.body_radius():
			continue
		if enemy.is_frozen() and not enemy.is_stunned() or enemy.is_cold():
			found += 1
			Triggers._later(stats, "cold", "cold", stats.damage, 2.2, enemy.global_position)
			enemy.thaw()
			Net.effect(enemy, "thaw")
		if enemy.ailments.is_shocked():
			found += 1
			Triggers._later(stats, "shock", "shock", stats.damage, 2.2, enemy.global_position)
			enemy.ailments.shock_left = 0.0
		if enemy.ailments.is_burning():
			found += 1
			Triggers._later(stats, "boom", "fire", stats.damage, 2.2, enemy.global_position)
			enemy.ailments._burn_left = 0.0
	if found == 0:
		Triggers._later(stats, "ring", "", stats.damage * 0.5, 3.0, hero.global_position)


# --- Hits ---

## Makes one hit stronger.
func before_hit(enemy: Node3D, stats: Dictionary, lucky: bool) -> float:
	var mark := marked(enemy)
	if lucky and mark.get("kind", "") == "sniper":
		var more: float = mark.stats.strength
		_set_off(enemy, mark)
		return 1.0 + more
	return 1.0


func hit(enemy: Node3D, stats: Dictionary, damage: float) -> void:
	if stats.form == "shot":
		shot_at = _now()
	elif stats.form == "strike":
		struck_at = _now()
	var alive := enemy.is_in_group("enemies")
	if alive:
		var mark := marked(enemy)
		if not mark.is_empty():
			if mark.stats.siphons > 0.0:
				hero.mana = minf(hero.mana + hero.max_mana() * mark.stats.siphons, hero.max_mana())
			if (mark.kind == "voltaic" and enemy.ailments.is_shocked()) or (mark.kind == "freezing" and enemy.is_frozen() and not enemy.is_stunned()) \
					or (mark.kind == "bloodhound" and enemy.is_stunned() and not Triggers.dots(enemy, "bleed").is_empty()):
				_set_off(enemy, mark)
	if stats.frostwave > 0.0:
		Triggers._later(stats, "cold", "cold", damage * stats.frostwave, 2.3, enemy.global_position)
	if stats.id == "electrocutingarrow" and alive and int(enemy.get_meta("current", 0)) < Time.get_ticks_msec():
		enemy.set_meta("current", Time.get_ticks_msec() + 5000)
		enemy.stun(1.5)
		Net.effect(enemy, "stun", 1.5)
	if stats.id != "toxicgrowth" and (stats.poison > 0.0 or Triggers.is_poisoned(enemy)):
		wake_pustules(enemy.global_position, 2.4)
	if stats.spite > 0.0 and not alive and enemy.is_frozen():
		scatter("frozenspite", "fragment", enemy.global_position, 3, 1.5, {"element": "cold", "damage": damage * stats.spite, "life": 2.0, "ends": true, "color": Color(0.7, 0.92, 1.0)})
	if not alive:
		if stats.bounty > 0.0:
			hero._fill_potions(Tuning.potion_per_kill * stats.bounty)
		if stats.id == "cullweak":
			Skills.add_charge()
			if hero._flick.is_empty():
				var on := stats.duplicate()
				on.range = 8.0
				on.id = ""
				hero._flick = {"left": 3, "wait": 0.06, "stats": on, "last": null}
	if stats.profusion > 0.0 and randf() < stats.profusion:
		Skills.add_charge()
	if Skills.buffs.has("combatfrenzy") and _frenzy_in <= 0.0 and alive and (enemy.is_frozen() or enemy.is_stunned()):
		_frenzy_in = 2.5
		Skills.add_charge()
	if Skills.buffs.has("trinity") and _affinity.has(stats.element):
		for element: String in _affinity:
			_affinity[element] = clampf(_affinity[element] + (9.0 if element == stats.element else -2.0), 0.0, 100.0)
		Skills.buffs["trinity"].gives["elemental"] = roundi((_affinity.fire + _affinity.cold + _affinity.shock) * 0.15)
	if stats.form == "shot" and stats.depth == 0:
		if Skills.buffs.has("icetipped") and alive and int(enemy.get_meta("iced", 0)) < Time.get_ticks_msec():
			enemy.set_meta("iced", Time.get_ticks_msec() + 900)
			var ice: Dictionary = Gems.spell_stats("icetipped")
			scatter("icetipped", "fragment", enemy.global_position, 4, 1.7, {"element": "cold", "damage": ice.damage, "power": 2.0, "life": 2.2, "ends": true, "color": ice.color})
		for zone: Node3D in get_tree().get_nodes_in_group("zones"):
			if zone.stats.look == "bloom" and zone.mine and zone.touches(hero.global_position, 0.5) and int(enemy.get_meta("pustule", 0)) < Time.get_ticks_msec():
				enemy.set_meta("pustule", Time.get_ticks_msec() + 1600)
				Effects.trail(enemy, Color(0.7, 1.0, 0.3, 0.9), Color(0.3, 0.6, 0.1, 0.0), 8, 0.2, 0.5, 1.0).position.y = 1.2
				_pustule(enemy, zone.stats)


## Plague Bearer saves up a part of the poison.
func save_up(damage: float) -> void:
	stored = minf(stored + damage * 0.12, _power() * 9.0)


func wake_pustules(spot: Vector3, far: float) -> void:
	for one: Node3D in get_tree().get_nodes_in_group("mines"):
		if one.mine and one.stats.trigger == "time" and one.global_position.distance_to(spot) < far:
			one.go_off()


## An arrow or a spear is at its end: something happens there, now or a moment later.
func arrow_ended(spot: Vector3, stats: Dictionary) -> void:
	spot.y = 0.0
	var leaves: Dictionary = stats.leaves
	if leaves.has("rod"):
		var rod: Dictionary = Gems._fresh_stats(Tuning.skills.rod)
		rod.merge({"id": "rod", "form": "rod", "element": "shock", "color": stats.color, "damage": stats.damage * 0.7, "delay": 0.05, "life": 10.0}, true)
		_drop(rod, {}, spot, 0.02)
	elif leaves.has("ice"):
		scatter(stats.id, "fragment", spot, leaves.ice, 1.3, {"element": "cold", "damage": stats.damage * leaves.part, "power": 1.5, "life": 6.0, "color": stats.color})
	else:
		if stats.fuse > 0.2:    # it can be seen in the ground
			Effects.mark(Net.world, spot, 0.5, Color(stats.color, 0.8), stats.fuse)
		_drop(stats, {"form": "area", "look": leaves.look, "element": leaves.get("element", stats.element), "leaves": {}, "projectiles": 1, "depth": 1, "delay": 0.0, "fuse": 0.0, "pierce": 0, "sets_off": 0.0, "damage": stats.damage * leaves.part, "blast": leaves.blast * stats.blast / Gems.EMPTY.blast}, spot, maxf(stats.fuse, 0.02))


func _pustule(enemy: Node3D, stats: Dictionary) -> void:
	var tween := enemy.create_tween()    # gone together with the monster
	tween.tween_interval(1.1)
	tween.tween_callback(func() -> void:
		var made := stats.duplicate()
		made.merge({"form": "area", "look": "plague", "damage": stats.hurt * 1.3, "blast": 2.2, "depth": 1, "pool": {}, "delay": 0.0}, true)
		hero.spawn(made, enemy.global_position, Vector3.FORWARD))


func enemy_died(enemy: Node3D) -> void:
	var mark := marked(enemy)
	if mark.get("kind", "") == "bloodhound" and not Triggers.dots(enemy, "bleed").is_empty():
		mark.again = false
		_set_off(enemy, mark)


func rolled() -> void:
	hero.monk.rolled()
	if Skills.buffs.has("caltrops"):
		var sharp: Dictionary = Gems.spell_stats("caltrops")
		scatter("caltrops", "caltrop", hero.global_position, 5, 1.3, {"damage": sharp.damage, "slows": 2.0, "life": 9.0, "blast": 1.2, "burst_look": "fissure"})
	if Skills.buffs.has("mirage"):
		_mirage()


## A copy of the hero that shoots with the first skill that shoots.
func _mirage() -> void:
	for skill: Dictionary in Gems.skill_slots:
		if skill.is_empty() or not Gems.SKILLS[skill.id].form in ["shot", "area", "rod"] or not Gems.SKILLS[skill.id].role in ["area", "single"]:
			continue
		var made := Gems.spell_stats("mirage")
		var load := Gems.spell_stats(skill.id)
		load.damage *= 0.5
		load.charge = false
		made.merge({"form": "minion", "look": "mirage", "load": load, "health": hero.max_health() * 0.5, "life": 4.0, "most": 2, "count": 1, "every": maxf(load.time, 0.3), "range": 13.0}, true)
		hero.spawn(made, hero.global_position, hero.aim())
		return


## The hero was hit: Wind Dancer blows everything away.
func hurt() -> void:
	if not Skills.buffs.has("winddancer") or Skills.buffs["winddancer"].get("count", 0) <= 0:
		return
	var stages: int = Skills.buffs["winddancer"].count
	_set_stage(0)
	var made: Dictionary = Gems._fresh_stats({"id": "winddancer", "form": "area", "look": "gust", "blast": 2.2 + 0.7 * stages, "damage": _power() * 0.9 * stages, "knockback": 8.0 + 3.0 * stages, "depth": 1, "color": Color(0.7, 1.0, 0.85)})
	hero.spawn(made, hero.global_position, Vector3.FORWARD)


func _set_stage(stage: int) -> void:
	Skills.buffs["winddancer"].count = stage
	Skills.buffs["winddancer"].gives = {"evasion_percent": 25 * stage, "dodge": 4 * stage}
	_stage_in = 1.3


func _physics_process(delta: float) -> void:
	_frenzy_in -= delta
	_ancestors -= delta
	if Skills.buffs.has("winddancer"):
		_stage_in -= delta
		var stage: int = Skills.buffs["winddancer"].get("count", 0)
		if _stage_in <= 0.0 and stage < 3:
			_set_stage(stage + 1)
