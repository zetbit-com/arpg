extends Node
## What only the Monk does, and the supports that came with him and the Druid.
## Sits on the own hero, like duel.gd and warrior.gd.

const Effects := preload("res://scripts/effects.gd")

var hero: Node3D
var _charge_in := 0.0        # Charge Regulation
var _hurt_at := -10.0        # Retaliate
var _palm_at := -10.0        # Killing Palm
var _holy: Array = []        # [spot, until, how much]
var _holy_in := 0.0


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _near(spot: Vector3, far: float) -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(enemy: Node3D) -> bool:
		return enemy.global_position.distance_to(spot) < far + enemy.body_radius())


func _is_attack(spell: String) -> bool:
	return Gems.SKILLS.has(spell) and "Attack" in Gems.SKILLS[spell].tags and not "Buff" in Gems.SKILLS[spell].tags


# --- Before a skill is used ---

func prepare(spell: String, stats: Dictionary) -> void:
	if stats.ferocious > 0.0 and Skills.use_charge():
		stats.time /= 1.0 + stats.ferocious
		stats.damage *= 1.2
	if stats.retaliates > 0.0 and _now() - _hurt_at < 4.0:
		stats.damage *= 1.0 + stats.retaliates
	if spell == "fallingthunder":
		stats.waited = Skills.take_charges(stats.keep_charges)
		stats.damage *= 1.0 + 0.25 * stats.waited
	if spell == "chargedstaff":
		stats.waited = Skills.take_charges(stats.keep_charges)
	if Skills.buffs.has("mantra") and _is_attack(spell) and stats.damage > 0.0:
		stats.extra = stats.extra.duplicate(true)
		var had: Array = stats.extra.get("chaos", [0.0, 1.0, 1.0])
		stats.extra["chaos"] = [had[0] + 1.2, had[1], had[2]]
		stats.mantra = true
		Skills.buffs.erase("mantra")


# --- When it is used ---

func cast(spell: String, stats: Dictionary) -> void:
	var aim: Vector3 = hero.aim()
	var here: Vector3 = hero.global_position
	var wild: Node = hero.wild
	match spell:
		"chargedstaff":
			Skills.buffs["chargedstaff"].left += 3.0 * stats.waited
			Skills.buffs["chargedstaff"].life = Skills.buffs["chargedstaff"].left
			Skills.buffs["chargedstaff"].gives = {"gain_shock": 20 + 6 * int(stats.waited)}
		"frozenlocus":
			wild._drop(stats, {"form": "crystals", "count": 1, "hard": 2, "life": 8.0, "damage": stats.damage * 1.9, "blast": 3.4}, here + aim * 0.6, 0.12, aim)
		"fallingthunder":
			wild._drop(stats, {"form": "area", "look": "shock", "blast": 1.6, "damage": stats.damage * 0.3}, hero._before_wall(here, aim * 2.4), 0.07)
			var bolts: int = 2 * int(stats.waited)
			for i in bolts:
				wild._drop(stats, {"form": "shot", "look": "ballbolt", "damage": stats.damage * 0.45, "speed": 17.0, "range": 13.0, "pierce": 99, "projectiles": 1, "homing": 90.0}, hero._hand_spot(), 0.1, aim.rotated(Vector3.UP, (i - (bolts - 1) / 2.0) * 0.2))
		"glacialcascade":
			var spot: Vector3 = hero._before_wall(here, aim * (stats.steps * 1.05 + 0.6))
			wild._drop(stats, {"form": "area", "look": "cold", "blast": 2.1, "damage": stats.damage * 1.6, "thaw": 1.5, "knockback": 0.0}, spot, 0.42)
			get_tree().create_timer(0.44, false).timeout.connect(_break_crystals.bind(spot))
		"gatherstorm":
			for bell: Node3D in get_tree().get_nodes_in_group("rods"):
				if bell.mine and bell.stats.wakes == "strike" and Geometry3D.get_closest_point_to_segment(bell.global_position, here, here + aim * stats.range).distance_to(bell.global_position) < 2.5:
					wild._drop(stats, {"form": "area", "look": "voltaic", "blast": 4.2, "damage": stats.damage * 1.3}, bell.global_position, 0.15)
		"tempestflurry":
			if stats.angle > 150.0:    # the third one
				var goal: Vector3 = hero._before_wall(here, aim * 1.9)
				Effects.spark(Net.world, goal + Vector3.UP * 11.0, goal)
				wild._drop(stats, {"form": "area", "look": "shock", "blast": 2.6, "power": 4.0}, goal, 0.1)
		"wavefrost":
			wild._drop(stats, {"form": "line", "look": "cold", "steps": 5, "blast": 1.5, "damage": stats.damage * 0.5}, here, 0.06, aim)
		"windblast":
			for i in 3:
				wild._drop(stats, {"form": "area", "look": "gust", "damage": 0.0, "blast": 1.0 + 0.5 * i, "knockback": 0.0, "stun": 0.0}, here + aim * (1.5 + 1.7 * i), 0.04 + 0.05 * i)
	if stats.form == "strike" and stats.depth == 0:
		if Skills.buffs.has("chargedstaff"):
			wild._drop(stats, {"form": "area", "look": "ring", "element": "shock", "color": Color(0.7, 0.7, 1.0), "damage": stats.damage * 0.4, "blast": 2.9}, hero._before_wall(here, aim * 1.6), 0.1)
		if Skills.buffs.has("staggering"):
			for i in 3:
				wild._drop(stats, {"form": "shot", "look": "crescent", "element": "", "color": Color(1.0, 0.9, 0.6), "damage": stats.damage * 0.35, "speed": 21.0, "range": 9.0, "pierce": 3, "projectiles": 1}, hero._hand_spot(), 0.08, aim.rotated(Vector3.UP, (i - 1) * 0.28))
		if stats.finals > 0.0:    # Crescendo
			wild._drop(stats, {"form": "area", "look": "wave", "blast": stats.reach * 0.75, "damage": stats.damage * stats.finals}, hero._before_wall(here, aim * 1.4), 0.22)
	if stats.style in ["leap", "rocket"] and (stats.craters > 0.0 or stats.holy > 0.0):
		get_tree().create_timer(stats.fly + 0.03, false).timeout.connect(_landed.bind(stats))


func _break_crystals(spot: Vector3) -> void:
	for crystal: Node3D in get_tree().get_nodes_in_group("crystals"):
		if crystal.mine and crystal.global_position.distance_to(spot) < 2.6:
			crystal.shatter()


## Crater and Holy Descent.
func _landed(stats: Dictionary) -> void:
	if not is_instance_valid(hero) or not hero.is_inside_tree():
		return
	if stats.craters > 0.0:
		for i in 3:
			hero.wild._drop(stats, {"form": "line", "look": "fissure", "element": "fire", "steps": 3, "blast": 1.1, "damage": stats.damage * stats.craters, "depth": 1}, hero.global_position, 0.02, Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0 + hero.rotation.y))
	if stats.holy > 0.0:
		_holy.append([hero.global_position, _now() + 7.0, stats.holy])
		hero.wild._drop(stats, {"form": "zone", "look": "holy", "damage": 0.0, "blast": 2.6, "life": 7.0, "every": 1.0, "along": 0.0}, hero.global_position, 0.02)


# --- Hits ---

func before_hit(enemy: Node3D, stats: Dictionary, _lucky: bool) -> float:
	var stance: Array = enemy.get_meta("stance", [0, 0.0])    # Vaulting Impact
	if stance[0] > 0 and stance[1] > _now() and stats.damage > 0.0:
		enemy.set_meta("stance", [stance[0] - 1, stance[1]])
		return 1.35
	return 1.0


func hit(enemy: Node3D, stats: Dictionary, damage: float) -> void:
	var alive := enemy.is_in_group("enemies")
	var boss := enemy.is_in_group("boss")
	if stats.electro > 0.0 and alive and not boss and enemy.ailments.is_shocked() and enemy.get_meta("electro", 0.0) < _now() and randf() < stats.electro:
		enemy.set_meta("electro", _now() + 4.0)
		enemy.stun(1.2)
		Net.effect(enemy, "stun", 1.2)
		Effects.spark(Net.world, enemy.global_position + Vector3.UP * 2.2, enemy.global_position)
	if stats.nexus > 0.0 and enemy.is_frozen() and enemy.get_meta("nexus", 0.0) < _now():
		enemy.set_meta("nexus", _now() + 6.0)
		hero.wild._drop(stats, {"form": "zone", "look": "ice", "element": "cold", "damage": damage * stats.nexus, "blast": 2.0, "life": 5.0, "every": 0.5, "slows": 1.0, "along": 0.0, "pool": {}, "depth": 1, "nexus": 0.0, "knockback": 0.0}, enemy.global_position, 0.05)
	if stats.fans > 0.0 and enemy.ailments.is_burning() and enemy.get_meta("fanned", 0.0) < _now():
		enemy.set_meta("fanned", _now() + 0.5)
		var way: Vector3 = enemy.global_position - hero.global_position
		way.y = 0.0
		Triggers._later(stats, "boom", "fire", damage * stats.fans, 2.3, enemy.global_position + way.normalized() * 1.2)
	if stats.beheads > 0.0 and not alive and enemy.rank == "rare":
		var gift: Array = [["Stolen Strength", {"all_damage": 30}], ["Stolen Speed", {"attack_speed": 20, "cast_speed": 20, "move_speed": 15}], ["Stolen Hide", {"guard": 15}], ["Stolen Fire", {"gain_fire": 25}], ["Stolen Eye", {"crit": 10, "crit_damage": 30}]].pick_random()
		Skills.gain("stolen", gift[1], stats.beheads, gift[0])
		Gems.message.emit(gift[0])
	if stats.mantra and not alive:
		Skills.gain("purple", {"gain_chaos": 25}, 12.0, "Purple Flames")
	if stats.depth > 0:
		return
	match stats.id:
		"siphoning":
			if stats.form == "strike" and enemy.ailments.is_shocked():
				enemy.ailments.shock_left = 0.0
				Triggers._later(stats, "voltaic", "shock", damage * 1.3, 3.0, enemy.global_position)
				Skills.add_charge()
		"killingpalm":
			if not alive:
				Skills.add_charge()
				if _now() - _palm_at > 0.2:    # on to the other weak ones
					_palm_at = _now()
					for one: Node3D in _near(hero.global_position, 7.0):
						if one.health_part() < 0.35 and not one.is_in_group("boss"):
							hero.duel.shade(one.global_position - hero.aim(), hero.aim(), 0.3, Color(1.0, 0.85, 0.5))
							hero.wild._drop(stats, {"form": "area", "look": "wave", "blast": 1.0, "depth": 1}, one.global_position, 0.08)
		"staggerpalm":
			if stats.form == "strike" and (enemy.is_stunned() or enemy.ailments.is_primed()):
				if not enemy.is_stunned():
					enemy.stun(Tuning.stun_time)
					Net.effect(enemy, "stun", Tuning.stun_time)
				var left: float = Skills.buffs["staggering"].left if Skills.buffs.has("staggering") else 0.0
				Skills.gain("staggering", {}, minf(left + 7.5, 30.0), "Staggering Palm")
		"vaulting":
			enemy.set_meta("stance", [10, _now() + 8.0])
		"gatherstorm":
			if stats.angle > 300.0:    # let go in the golden moment
				Triggers._later(stats, "voltaic", "shock", damage * 0.55, 2.2, enemy.global_position)
		"wavefrost":
			if enemy.is_cold() and alive and not boss and not enemy.is_frozen() and enemy.ailments.filled.cold > 0.5:
				enemy.freeze(1.5)


func enemy_died(_enemy: Node3D) -> void:
	pass


func hurt(_damage: float) -> void:
	_hurt_at = _now()


## Lingering Illusion: a copy stays where the roll began, and bursts.
func rolled() -> void:
	if not Skills.buffs.has("lingering"):
		return
	var stats: Dictionary = Gems.spell_stats("lingering")
	var spot: Vector3 = hero.global_position
	hero.duel.shade(spot, hero.aim(), 1.3, Color(0.85, 0.75, 1.0))
	hero.wild._drop(stats, {"form": "area", "look": "spirit", "depth": 1, "blinds": 2.0}, spot, 1.1)
	if not _near(spot, 4.0).is_empty():
		Skills.add_charge()


func _physics_process(delta: float) -> void:
	if Skills.buffs.has("chargereg"):
		var have: int = mini(Skills.charges(), 3)
		_charge_in -= delta
		if _charge_in <= 0.0:
			_charge_in = 8.0
			Skills.use_charge()
		Skills.buffs["chargereg"].gives = {"attack_speed": 8 * have, "cast_speed": 8 * have, "crit_more": 15 * have, "armour_percent": 10 * have, "guard": 2 * have}
	_holy_in -= delta
	if _holy_in <= 0.0 and not _holy.is_empty():
		_holy_in = 0.5
		_holy = _holy.filter(func(one: Array) -> bool: return one[1] > _now())
		for one: Array in _holy:
			if hero.global_position.distance_to(one[0]) < 2.9:
				hero.heal(hero.max_health() * one[2] * 0.5)
				break
