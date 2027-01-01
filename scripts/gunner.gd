extends Node
## What only the Mercenary does: bolts from the sky, things that lie and wait, heat, and buffs that look at the monsters.
## Sits on the own hero, like occult.gd.

const Effects := preload("res://scripts/effects.gd")
const BALLISTAS := ["siege", "artillery", "mortar"]

var hero: Node3D
var _refill := 0.0        # pause of Shard Scavenger


## Changes the numbers of this one use.
func prepare(spell: String, stats: Dictionary) -> void:
	if stats.heat > 0:
		Skills.add_heat(stats.heat)
	if stats.uses_heat > 0.0 and Skills.heat() >= 5:
		Skills.add_heat(-5)
		stats.damage *= 1.0 + stats.uses_heat
		stats.boost *= 1.0 + stats.uses_heat * 0.5
		Effects.burst(Net.world, hero._hand_spot(), Color(1.0, 0.8, 0.3), Color(1.0, 0.2, 0.05, 0.0), 10, 5.0, 0.18, 0.35)
	if stats.stoic > 0.0:    # Stoicism: the longer since the last roll or jump
		var calm := minf((Time.get_ticks_msec() - hero.moved_at) / 5000.0, 1.0)
		stats.damage *= 1.0 + stats.stoic * calm
	if spell == "mortar":
		stats.load = _grenade()


## The grenade in one of the slots, or a plain Explosive Grenade.
func _grenade() -> Dictionary:
	for skill: Dictionary in Gems.skill_slots:
		if not skill.is_empty() and skill.id != "mortar" and "Grenade" in Gems.SKILLS[skill.id].tags:
			return Gems.spell_stats(skill.id)
	var plain := Gems.spell_stats("mortar")
	plain.merge(Tuning.skills.grenade, true)
	plain.merge({"id": "grenade", "form": "area", "damage": Gems.spell_stats("mortar").damage}, true)
	return plain


func cast(spell: String, stats: Dictionary) -> void:
	match spell:
		"hailstorm":
			var count := clampi(8 + int(stats.waited * 5.0), 8, 26)
			for i in count:
				_drop(stats, {"form": "area", "look": "hail"}, _around(stats.spot, 3.8 * sqrt((i + 1.0) / count), 0.5), 0.1 + i * 0.035)
		"iceshards":
			_lay(stats, _around(stats.spot, 0.9, 0.0), 0.05)
		"stormblast":
			for i: int in stats.count + (stats.projectiles - 1):
				var spot := _around(stats.spot, 2.2, 0.3)
				_drop(stats, {"form": "area", "look": "siege", "damage": stats.damage * 0.4, "blast": 1.0, "delay": 0.0}, spot, 0.12 + i * 0.07)
				_lay(stats, spot, 0.14 + i * 0.07)
		"cascade":
			var found := 0
			for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
				if enemy.global_position.distance_to(stats.spot) < stats.seek + enemy.body_radius():
					found += 1
					for i: int in stats.projectiles:
						_drop(stats, {"form": "area", "look": "siege", "delay": 0.35}, enemy.global_position + (Vector3.ZERO if i == 0 else _around(Vector3.ZERO, 1.0, 0.5)), 0.03 * (found % 12))
			if found == 0:
				_drop(stats, {"form": "area", "look": "siege", "delay": 0.35}, stats.spot, 0.0)
		"emergency":
			for skill: String in Skills.waits.keys():
				if skill != "emergency":
					Skills.waits.erase(skill)
			Gems.message.emit("All your skills are ready again")


func _around(spot: Vector3, far: float, least: float) -> Vector3:
	return spot + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * lerpf(least, far, sqrt(randf()))


func _drop(stats: Dictionary, change: Dictionary, spot: Vector3, time: float) -> void:
	get_tree().create_timer(maxf(time, 0.01), false).timeout.connect(func() -> void:
		if is_instance_valid(hero) and hero.is_inside_tree():
			var made := stats.duplicate()
			made.merge(change, true)
			made.projectiles = 1
			hero.spawn(made, Vector3(spot.x, 0, spot.z), Vector3.FORWARD))


## Things that wait on the ground. The oldest ones make room.
func _lay(stats: Dictionary, spot: Vector3, time: float) -> void:
	var mines := get_tree().get_nodes_in_group("mines").filter(func(one: Node3D) -> bool: return one.owner_hero == hero and one.stats.id == stats.id)
	if mines.size() >= stats.most:
		mines[0].queue_free()
	_drop(stats, {"form": "mine"}, spot, time)


## A hit of the hero: lightning and explosions set off the charged bolts.
func wake_bolts(spot: Vector3, stats: Dictionary) -> void:
	if stats.get("id", "") == "stormblast" or not (stats.element in ["shock", "fire"] or stats.extra.has("shock")):
		return
	for bolt: Node3D in get_tree().get_nodes_in_group("mines"):
		if bolt.stats.trigger == "spark" and bolt.mine and bolt.global_position.distance_to(spot) < 2.4:
			bolt.go_off(1.3 if stats.element == "fire" else 1.0)


func enemy_died(enemy: Node3D) -> void:
	if Skills.buffs.has("scavenger") and _refill <= 0.0 and (enemy.is_frozen() or enemy.ailments.is_shocked() or enemy.ailments.is_burning() or Triggers.is_broken(enemy)):
		_refill = 5.0
		Skills.gain("frenzy", {"attack_speed": 40}, 3.0, "Loaded")
		for skill: String in Skills.waits.keys():
			if "Grenade" in Gems.SKILLS[skill].tags or Gems.SKILLS[skill].role == "move":
				Skills.waits.erase(skill)


## Attrition: how much harder a strong monster is hit, the longer the fight.
func worn_down(enemy: Node3D) -> float:
	if not Skills.buffs.has("attrition"):
		return 0.0
	if not enemy.has_meta("seen"):
		enemy.set_meta("seen", Time.get_ticks_msec())
	return minf((Time.get_ticks_msec() - int(enemy.get_meta("seen"))) / 1000.0 * 0.04, 0.5)


func _physics_process(delta: float) -> void:
	_refill -= delta
