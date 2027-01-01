extends Node
## What only the Duelist and the Shadow do: buried blades, echoes, floating swords, traps, shades and darkness.
## Sits on the own hero, like wild.gd, sorcery.gd and warrior.gd.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")
const DARK := Color(0.50, 0.30, 0.75)

var hero: Node3D
var _parry := 0.0           # Arcane Parry
var _lure := 0.0            # Duplicity
var _shroud_in := 0.0       # Ghost Dance
var _sword_in := 0.0        # Seething Metal
var _swords: Array = []
var _vampire_at := -10.0
var _blade_at := 0
var _sprung: Array = []     # when traps went off, for Chain Reaction
var _was_poisoned := false
var _bite_at := -1.0


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


# --- Before a skill is used ---

func prepare(spell: String, stats: Dictionary) -> void:
	if "Trap" in Gems.SKILLS[spell].tags and Skills.buffs.has("contingency"):
		stats.projectiles += 2
	if stats.galvanises > 0.0:
		var near := get_tree().get_nodes_in_group("rods").filter(func(one: Node3D) -> bool: return one.mine and one.stats.look == "blade" and one.global_position.distance_to(hero.global_position) < 6.0)
		stats.damage *= 1.0 + stats.galvanises * mini(near.size(), 5)
	if stats.vampire > 0.0 and _now() - _vampire_at > 6.0:
		_vampire_at = _now()
		stats.leech_part += stats.vampire
		stats.damage *= 1.3
		Effects.wave(Net.world, hero.global_position, 1.8, Color(1.8, 0.2, 0.3, 0.95), 0.3)
	if Skills.buffs.has("stealth") and stats.damage > 0.0 and stats.role != "buff":    # out of the shadow
		stats.sure = true
		stats.damage *= 1.3
		Skills.buffs.erase("stealth")
	if Skills.buffs.has("eclipse") and stats.role != "buff":
		stats.sure = true
	if spell == "slicingwinds" or spell == "echoing":
		stats.waited = Skills.take_charges()


# --- When it is used ---

func cast(spell: String, stats: Dictionary) -> void:
	var aim: Vector3 = hero.aim()
	var here: Vector3 = hero.global_position
	var wild: Node = hero.wild
	match spell:
		"bladeconduit":
			for blade: Node3D in get_tree().get_nodes_in_group("rods"):
				if blade.mine and blade.stats.look == "blade" and blade.global_position.distance_to(here) < 8.0:
					blade.pulse()
		"bladeplunge":
			wild._drop(stats, {"form": "area", "look": "quake", "blast": stats.blast}, hero._before_wall(here, aim * 1.2), 0.08)
			for i in 3:
				var way := aim.rotated(Vector3.UP, (i - 1) * 0.55)
				wild._drop(stats, {"form": "line", "look": "fissure", "damage": stats.damage * 0.5, "steps": 4, "blast": 1.0}, here, 0.1, way)
				var spot: Vector3 = hero._before_wall(here, way * 5.2)
				wild._drop(stats, {"form": "area", "look": "blades"}, spot, 0.45)
				bury(stats, spot, 0.5)
		"earthrend": bury(stats, hero._before_wall(here, aim * 7.5), 0.45)
		"echoing": Skills.buffs["echoing"].count = 3 + int(stats.waited)
		"slicingwinds":
			Skills.buffs["slicingwinds"].left += 3.0 * stats.waited
			Skills.buffs["slicingwinds"].life = Skills.buffs["slicingwinds"].left
			Skills.buffs["slicingwinds"].gives = {"attack_speed": 15 + 4 * int(stats.waited), "phys": 15 + 5 * int(stats.waited)}
		"intimidate":
			wild._drop(stats, {"form": "area", "look": "ring"}, here, 0.05)
			Skills.gain("intimidating", {}, 10.0, "Intimidating", {"on": "hit", "of": ["strike", "area", "line"], "pause": 0.35, "do": "cast", "form": "area", "look": "wave", "blast": 2.6, "damage": 1.3})
		"rainsteel":
			for i in 15 + (stats.projectiles - 1) * 4:
				var spot: Vector3 = wild._around(stats.spot, stats.seek, 0.0)
				if i % 2 == 0:
					var foes := _near(stats.spot, stats.seek)
					if not foes.is_empty():
						spot = foes.pick_random().global_position
				wild._drop(stats, {"form": "area", "look": "blades", "projectiles": 1}, spot, 0.15 + i * 0.07)
				if i % 4 == 0:
					bury(stats, spot, 0.2 + i * 0.07)
		"sandscour":
			if Skills.use_charge():
				for i in 3:
					wild._drop(stats, {"form": "shot", "look": "twister", "speed": 9.0, "range": 11.0, "pierce": 999, "rehit": 0.35, "catch": 1.1, "damage": stats.damage * 0.35, "blinds": 1.0, "stun": 0.0, "third": {}}, hero._hand_spot(), 0.12, aim.rotated(Vector3.UP, (i - 1) * 0.35))
		"sandblast": wild._drop(stats, {"form": "zone"}, here, 0.05)
		"shadowassault":
			if stats.angle > 150.0:    # the third one
				shade_cut(stats, here, aim)
		"bladevortex":
			var found := false
			for orbit: Node3D in get_tree().get_nodes_in_group("orbits"):
				if orbit.mine and orbit._left > 0.1:
					orbit.more_blades(stats)
					found = true
			if not found:
				wild._drop(stats, {"form": "zone"}, here, 0.02)
		"detonator":
			var traps := get_tree().get_nodes_in_group("mines").filter(func(one: Node3D) -> bool: return one.mine and one.stats.trigger == "trap" and one.global_position.distance_to(here) < 16.0)
			for i in traps.size():
				var trap: Node3D = traps[i]
				var tween := trap.create_tween()
				tween.tween_interval(0.02 + 0.09 * i)
				tween.tween_callback(trap.go_off.bind(1.35))
			if traps.is_empty():
				Gems.message.emit("You have no traps close by")
		"shroud":
			shade(here, aim, 1.2)
			Skills.gain("stealth", {"dodge": 30, "move_speed": 20}, 3.0, "Hidden")
		"ethereal", "pestilent": shade(here, aim, 0.5)
		"whirlingblades": wild._spiral(stats)
		"whispers":
			for enemy: Node3D in _near(here, stats.blast):
				enemy.set_meta("exposed_chaos", [0.25, Time.get_ticks_msec() + 8000])
				engulf(enemy, stats)
			Effects.wave(Net.world, here, stats.blast, Color(0.9, 0.4, 1.5, 0.95), 0.5)
			Skills.gain("whispering", {"gain_chaos": 35}, 8.0, "Whispers")
		"nightmare":
			for i: int in stats.count:
				shade(here, aim.rotated(Vector3.UP, i * 2.1), 0.6)
	if "Trap" in Gems.SKILLS[spell].tags and stats.form == "corpse" and spell != "detonator":
		for i: int in stats.projectiles:
			wild.lay(stats, stats.spot if i == 0 else wild._around(stats.spot, 2.0, 1.1), 0.12 + 0.05 * i)
	if stats.form == "strike":
		_with_strike(stats, aim)
	if Skills.buffs.has("seething") and spell != "seething" and stats.role in ["single", "area"] and not _swords.is_empty():
		_throw_swords()


## What follows a melee strike: afterimages, waves of wind, a giant sword.
func _with_strike(stats: Dictionary, aim: Vector3) -> void:
	if Skills.buffs.has("echoing"):
		Skills.buffs["echoing"].count -= 1
		if Skills.buffs["echoing"].count <= 0:
			Skills.buffs.erase("echoing")
		var others := _near(hero.global_position, 9.0).filter(func(enemy: Node3D) -> bool: return enemy.global_position.distance_to(hero.global_position) > 1.0)
		others.shuffle()
		for enemy: Node3D in others.slice(0, 3):
			shade(enemy.global_position - aim * 1.2, aim, 0.35, Color(0.75, 0.85, 1.0))
			hero.wild._drop(stats, {"form": "area", "look": "wave", "blast": 1.9, "third": {}}, enemy.global_position, 0.12)
	if Skills.buffs.has("slicingwinds"):
		hero.wild._drop(stats, {"form": "shot", "look": "crescent", "element": "", "damage": stats.damage * 0.6, "speed": 22.0, "range": 8.0, "catch": 1.6, "pierce": 99, "third": {}, "color": Color(0.8, 1.0, 0.92)}, hero._hand_spot(), 0.08, aim)
	if stats.giant > 0.0:
		_blade_at += 1
		if _blade_at % 4 == 0:
			hero.wild._drop(stats, {"form": "line", "look": "blades", "damage": stats.damage * stats.giant, "steps": 5, "blast": 1.1, "third": {}, "impale": 0.3}, hero.global_position, 0.1, aim)


func _near(spot: Vector3, far: float) -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(enemy: Node3D) -> bool:
		return enemy.global_position.distance_to(spot) < far + enemy.body_radius())


## A sword that stays in the ground. Lightning wakes it, like a Lightning Rod.
func bury(stats: Dictionary, spot: Vector3, time: float) -> void:
	var blade: Dictionary = Gems._fresh_stats(Tuning.skills.rod)
	blade.merge({"id": "rod", "form": "rod", "look": "blade", "element": "shock", "color": Color(0.75, 0.78, 1.0), "damage": stats.damage * 0.45, "delay": 0.05, "life": 9.0, "most": 12, "bursts": 8, "blast": 2.6}, true)
	hero.wild._drop(blade, {}, spot, time)


## A shadow of the hero, for a moment.
func shade(spot: Vector3, way: Vector3, time: float, color := DARK) -> void:
	var ghost := Node3D.new()
	var paint := Effects._see_through(Color(color, 0.55))
	Shapes.part(ghost, "cone", Vector3(0, 0.62, 0), Vector3(0.32, 0.64, 0.32), paint)
	Shapes.part(ghost, "ball", Vector3(0, 1.38, 0), Vector3(0.24, 0.26, 0.24), paint)
	Shapes.part(ghost, "cone", Vector3(0.25, 0.95, -0.55), Vector3(0.05, 0.4, 0.05), paint, Vector3(-90, 0, 0))
	ghost.position = Vector3(spot.x, 0, spot.z)
	ghost.rotation.y = atan2(-way.x, -way.z)
	Net.world.add_child(ghost)
	var tween := ghost.create_tween()
	tween.tween_property(paint, "albedo_color:a", 0.0, time)
	tween.tween_callback(ghost.queue_free)


## A shade runs through the monsters and cuts them.
func shade_cut(stats: Dictionary, from: Vector3, way: Vector3) -> void:
	for i in 4:
		shade(from + way * i * 2.0, way, 0.25 + 0.08 * i)
	hero.wild._drop(stats, {"form": "line", "look": "dark", "steps": 7, "blast": 1.3, "damage": stats.damage * 0.9, "third": {}, "angle": 60.0}, from, 0.12, way)


## Grasp of Darkness: it bursts when the monster dies or cannot move.
func engulf(enemy: Node3D, stats: Dictionary) -> void:
	if enemy.has_meta("engulfed"):
		enemy.get_meta("engulfed").until = _now() + 7.0
		return
	var smoke := Effects.trail(enemy, Color(0.45, 0.22, 0.70, 0.85), Color(0.10, 0.03, 0.18, 0.0), 12, 0.24, 0.8, 0.8)
	smoke.position.y = 0.9 * enemy.size
	smoke.emission_sphere_radius = enemy.body_radius()
	enemy.set_meta("engulfed", {"until": _now() + 7.0, "stats": stats, "look": smoke})


func _burst_dark(enemy: Node3D, part := 1.0) -> void:
	var dark: Dictionary = enemy.get_meta("engulfed")
	enemy.remove_meta("engulfed")
	if is_instance_valid(dark.look):
		dark.look.queue_free()
	if dark.until < _now():
		return
	Triggers._later(dark.stats, "dark", "chaos", dark.stats.hurt * 0.9 * part, 2.5, enemy.global_position)
	if randf() < 0.35:
		Skills.add_charge()


# --- Traps, see mine.gd ---

## How much harder this trap hits because others went off just now.
func trap_went_off(stats: Dictionary, spot: Vector3) -> float:
	_sprung = _sprung.filter(func(at: float) -> bool: return _now() - at < 2.0)
	var more: float = 1.0 + stats.chained * mini(_sprung.size(), 8)
	_sprung.append(_now())
	if randf() < stats.rearms:
		hero.wild.lay(stats, spot, 0.7)
	return more


# --- Hits ---

func before_hit(enemy: Node3D, stats: Dictionary, lucky: bool) -> float:
	var more := 1.0
	if lucky and stats.blazes > 0.0:
		Skills.gain("blazing", {"gain_fire": stats.blazes}, 5.0, "Blazing Critical")
	if stats.levers > 0.0 and not lucky and (enemy.is_stunned() or enemy.is_frozen()) and randf() < stats.levers:
		more *= 2.0
		Triggers.number_color = Triggers.GOLD
	if stats.id == "viperbite":
		_was_poisoned = Triggers.is_poisoned(enemy)
	return more


func hit(enemy: Node3D, stats: Dictionary, damage: float) -> void:
	var alive := enemy.is_in_group("enemies")
	var bleeds: bool = not Triggers.dots(enemy, "bleed").is_empty()
	if stats.wounds > 0.0 and bleeds:
		enemy.set_meta("wounded", [stats.wounds, Time.get_ticks_msec() + 4000])
	if stats.excise > 0.0 and stats.depth == 0 and alive:
		var pulled: float = Triggers._pull_impale(enemy)
		if pulled > 0.0:
			enemy.take_hit(pulled * (1.0 + stats.excise), Vector3.ZERO)
	if stats.dismembers > 0.0 and not alive and bleeds:
		Triggers._later(stats, "gore", "", damage * stats.dismembers, 2.6, enemy.global_position)
	if Skills.buffs.has("jaggededge") and stats.form == "strike" and stats.depth == 0:
		var shards: int = mini(Skills.buffs["jaggededge"].get("count", 0) + 1, 10)
		Skills.buffs["jaggededge"].count = shards
		Skills.buffs["jaggededge"].gives = {"phys": 4 * shards, "crit": shards}
	if enemy.has_meta("engulfed") and (not alive or enemy.is_stunned() or enemy.is_frozen()):
		_burst_dark(enemy)
	if stats.depth > 0:
		return
	if stats.id in ["engage", "skewer", "viperbite"] and stats.form != "strike":    # not for afterimages and sparks
		return
	match stats.id:
		"engage":
			if enemy.is_stunned():
				Triggers._later(stats, "ring", "", damage * 1.2, 2.6, enemy.global_position)
				Skills.add_charge()
		"gladiator":
			if bleeds:
				Triggers._later(stats, "gore", "", damage * 0.6, 2.2, enemy.global_position)
			if enemy.ailments.is_primed():
				enemy.stun(Tuning.stun_time)
				Net.effect(enemy, "stun", Tuning.stun_time)
		"skewer":
			if alive and int(enemy.get_meta("skewered", 0)) < Time.get_ticks_msec():
				enemy.set_meta("skewered", Time.get_ticks_msec() + 6000)
				enemy.take_hit(enemy.full_health() * (0.02 if enemy.is_in_group("boss") else 0.1) * (2.0 if enemy.is_stunned() else 1.0), Vector3.ZERO)
		"bladenight", "nulltrap": engulf(enemy, stats)
		"rendingdash":
			if not alive:
				Skills.add_charge()
		"shadowextract":
			if enemy.has_meta("engulfed"):
				shade(enemy.global_position + Vector3(0.9, 0, 0), Vector3.LEFT, 0.5)
				_burst_dark(enemy, 1.8)
		"viperbite":
			if _was_poisoned and _now() - _bite_at > 0.15:    # one bite for each use
				_bite_at = _now()
				Triggers._later(stats, "serpent", "chaos", damage * 2.0, 2.5, enemy.global_position)
	if not alive and hero._flick.get("stats", {}).get("id", "") == "eviscerate":
		hero._flick.left = mini(hero._flick.left + 2, 12)


func enemy_died(enemy: Node3D) -> void:
	if enemy.has_meta("engulfed"):
		_burst_dark(enemy)
	if hero._flick.get("stats", {}).get("id", "") == "eviscerate":
		hero._flick.left = mini(hero._flick.left + 1, 12)


## Something takes the hit for him.
func blocks() -> bool:
	if Skills.buffs.has("arcaneparry") and _parry >= 3.5:
		_parry = 0.0
		_answer("arcaneparry", "ring", "", 3.6)
		hero.mana = minf(hero.mana + hero.max_mana() * 0.2, hero.max_mana())
		return true
	if Skills.buffs.has("duplicity") and _lure >= 5.0:
		_lure = 0.0
		shade(hero.global_position, hero.aim(), 1.0)
		var stats: Dictionary = Gems.spell_stats("duplicity")
		for enemy: Node3D in _near(hero.global_position, 4.0):
			engulf(enemy, stats)
		Skills.gain("stealth", {"dodge": 30, "move_speed": 20}, 3.0, "Hidden")
		return true
	if Skills.buffs.has("ghostdance") and Skills.buffs["ghostdance"].get("count", 0) > 0:
		Skills.buffs["ghostdance"].count -= 1
		hero.heal(hero.max_health() * 0.08)
		hero.shield = minf(hero.shield + hero.max_shield() * 0.2, hero.max_shield())
		Effects.burst(Net.world, hero.global_position + Vector3.UP, Color(0.8, 0.95, 1.0, 0.8), Color(0.4, 0.5, 0.9, 0.0), 14, 3.5, 0.3, 0.6, -1.0)
		return true
	return false


## A wave around the hero, with the damage of a buff.
func _answer(id: String, look: String, element: String, size: float) -> void:
	var made: Dictionary = Gems._fresh_stats({"id": id, "form": "area", "look": look, "element": element, "blast": size, "blinds": 3.0, "slows": 2.0, "knockback": 8.0, "stun": 1.0, "depth": 1, "color": Gems.SKILLS[id].color})
	made.damage = Gems.spell_stats(id).damage
	hero.spawn(made, hero.global_position, Vector3.FORWARD)


func _throw_swords() -> void:
	var stats: Dictionary = Gems.spell_stats("seething")
	var near := _near(hero.global_position + hero.aim() * 6.0, 8.0)
	for i in _swords.size():
		var from: Vector3 = _swords[i].global_position
		_swords[i].queue_free()
		var way: Vector3 = hero.aim()
		if not near.is_empty():
			way = near[i % near.size()].global_position - hero.global_position
			way.y = 0.0
			way = way.normalized()
		hero.wild._drop(stats, {"form": "shot", "look": "knife", "big": 2.6, "speed": 26.0, "range": 15.0, "homing": 160.0, "pierce": 2, "projectiles": 1}, Vector3(from.x, 1.1, from.z), 0.02 + 0.04 * i, way)
	_swords.clear()
	_sword_in = 1.5


func _physics_process(delta: float) -> void:
	if Skills.buffs.has("arcaneparry"):
		if _parry < 3.5 and _parry + delta >= 3.5:
			Effects.wave(Net.world, hero.global_position, 1.4, Color(1.0, 0.9, 1.9, 0.9), 0.3)
		_parry += delta
	if Skills.buffs.has("duplicity"):
		_lure += delta
	if Skills.buffs.has("ghostdance"):
		_shroud_in -= delta
		if _shroud_in <= 0.0:
			_shroud_in = 5.0
			Skills.buffs["ghostdance"].count = mini(Skills.buffs["ghostdance"].get("count", 0) + 1, 3)
	if Skills.buffs.has("seething"):
		_sword_in -= delta
		if _sword_in <= 0.0 and _swords.size() < 7:
			_sword_in = 1.1
			var sword := Node3D.new()
			Shapes.part(sword, "cone", Vector3(0, 0, -0.35), Vector3(0.09, 0.45, 0.03), Shapes.paint(Color(1.6, 1.0, 0.5), true), Vector3(-90, 0, 0))
			Shapes.part(sword, "box", Vector3(0, 0, 0.12), Vector3(0.16, 0.03, 0.03), Shapes.paint(Color(0.9, 0.7, 0.3)))
			hero.add_child(sword)
			_swords.append(sword)
	elif not _swords.is_empty():
		for sword: Node3D in _swords:
			sword.queue_free()
		_swords.clear()
	for i in _swords.size():
		var turn := TAU * i / _swords.size() + Time.get_ticks_msec() * 0.002
		_swords[i].position = Vector3.FORWARD.rotated(Vector3.UP, turn) * 0.95 + Vector3.UP * 1.7
		_swords[i].rotation = Vector3(0.9, turn, 0)
