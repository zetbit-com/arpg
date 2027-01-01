extends Node
## What only the Witch does: corpses, curses, withering, minions that rise again, and buffs that do something every second.
## Sits on the own hero. The static functions are for the curses and withering on a monster.

const Effects := preload("res://scripts/effects.gd")
const Shapes := preload("res://scripts/shapes.gd")
const CURSES := {"elemweak": Color(0.85, 0.60, 0.85), "tempchains": Color(0.80, 0.75, 0.50), "despair": Color(0.72, 0.42, 0.95), "enfeeble": Color(0.55, 0.60, 0.95), "vulnerability": Color(0.95, 0.35, 0.30)}
const SKELETONS := ["arsonist", "sniper", "frostmage", "stormmage", "cleric", "brute", "reaver", "ghost"]   # those can rise again

var hero: Node3D
var _corpses: Array = []      # {node, life, left, kind, look, size, color, abilities}
var _fallen: Array = []       # numbers of minions that fell, the newest last
var _grounds: Array = []      # cursed ground: {stats, spot, left}
var _swarm_in := 0.0
var _wither_in := 0.0


# --- Curses and withering on a monster ---

static func curse(enemy: Node3D, stats: Dictionary) -> void:
	var curses: Dictionary = enemy.get_meta("curses", {})
	var now := Time.get_ticks_msec()
	var fresh: bool = not curses.has(stats.curse) or curses[stats.curse].until < now
	curses[stats.curse] = {"until": now + int(stats.life * 1000), "began": now if fresh else curses[stats.curse].began, "power": stats.strength, "stats": stats}
	enemy.set_meta("curses", curses)
	if stats.curse == "tempchains":
		enemy.slow(stats.life)
		Net.effect(enemy, "slow", stats.life)
	if stats.curse == "enfeeble":
		enemy.weaken(stats.life)
		Net.effect(enemy, "weaken", stats.life)
		enemy.slow(stats.life)
		Net.effect(enemy, "slow", stats.life)
	if fresh:
		var look := Effects.trail(enemy, Color(CURSES[stats.curse], 0.9), Color(CURSES[stats.curse].darkened(0.5), 0.0), 9, 0.14, 0.9, 1.2)
		look.position.y = 1.9 * enemy.size
		look.emission_sphere_radius = 0.45 * enemy.size
		var tween := look.create_tween()
		tween.tween_interval(stats.life)
		tween.tween_callback(look.queue_free)


## How strong this curse is on the monster now, 0 = not cursed.
static func cursed(enemy: Node3D, kind: String) -> float:
	var curses: Dictionary = enemy.get_meta("curses", {})
	return curses[kind].power if curses.has(kind) and curses[kind].until > Time.get_ticks_msec() else 0.0


static func wither(enemy: Node3D) -> void:
	var now := Time.get_ticks_msec()
	var old: Array = enemy.get_meta("withered", [0, 0])
	enemy.set_meta("withered", [mini((old[0] if old[1] > now else 0) + 1, Tuning.wither_most), now + 6000])
	Effects.burst(enemy.get_parent(), enemy.global_position + Vector3.UP * 1.2, Color(0.7, 0.4, 0.9, 0.8), Color(0.3, 0.1, 0.4, 0.0), 4, 1.5, 0.16, 0.6, -1.0)


static func withered(enemy: Node3D) -> float:
	var now: Array = enemy.get_meta("withered", [0, 0])
	return now[0] * Tuning.wither_more if now[1] > Time.get_ticks_msec() else 0.0


## Does chaos already eat this monster? Soul Extraction and Dark Effigy look for it.
static func rots(enemy: Node3D) -> int:
	var count := 1 if withered(enemy) > 0.0 else 0
	for kind: String in ["drain", "contagion", "poison"]:
		if not Triggers.dots(enemy, kind).is_empty():
			count += 1
	return count


## Hexblast: every curse on the monster explodes. Old ones much harder.
static func blow_up(enemy: Node3D, stats: Dictionary) -> void:
	var curses: Dictionary = enemy.get_meta("curses", {})
	var now := Time.get_ticks_msec()
	for kind: String in curses:
		var one: Dictionary = curses[kind]
		if one.until <= now:
			continue
		var old: bool = now - one.began > (one.until - one.began) * 0.4
		Triggers._later(stats, "spirit", "chaos", stats.damage * stats.hex * (2.2 if old else 1.0), stats.blast * (1.0 if old else 0.7), enemy.global_position)
	enemy.remove_meta("curses")


# --- Before and after a skill is used ---

## Changes the numbers of this one use.
func prepare(spell: String, stats: Dictionary) -> void:
	if stats.profanity > 0.0 and not use_corpse(hero.global_position, 7.0, stats).is_empty():
		stats.damage *= 1.0 + stats.profanity
	if spell == "zombie":
		if not use_corpse(hero.aim_spot(12.0), 5.0, stats).is_empty():
			stats.damage *= 1.7
			stats.size = 1.3
		if Skills.charges() > 0:
			Skills.take_charges()
			stats.count += 2


func cast(spell: String, stats: Dictionary) -> void:
	match spell:
		"detonate": _detonate(stats)
		"ritual": _ritual(stats)
		"unearth": _unearth(stats)
		"spectre": _spectre(stats)
	if stats.curse != "" and stats.ground > 0.0:
		_grounds.append({"stats": stats, "spot": stats.spot, "left": stats.ground})
		if _grounds.size() > 2:
			_grounds.pop_front()
		Effects.mark(Net.world, stats.spot, stats.blast, Color(CURSES[stats.curse].darkened(0.5), 0.5), stats.ground)
	if Skills.buffs.has("spirits") and Gems.SKILLS.has(spell) and "Spell" in Gems.SKILLS[spell].tags:
		_raise("spirits", "skull", stats.get("spot", hero.global_position).lerp(hero.global_position, 0.6), 2)


func _detonate(stats: Dictionary) -> void:
	var left := int(stats.count)
	while left > 0:
		var corpse := use_corpse(stats.spot, 4.5 if left < stats.count else 6.0, stats)
		if corpse.is_empty():
			break
		_explode(stats, corpse.spot, stats.damage + corpse.life * stats.part, left)
		left -= 1
	if left == int(stats.count):    # no corpse at all: only the ground bursts
		_explode(stats, stats.spot, stats.damage * 0.6, left)


func _explode(stats: Dictionary, spot: Vector3, damage: float, number: int) -> void:
	var made := stats.duplicate()
	made.merge({"form": "area", "look": "boom", "damage": damage, "count": 1, "delay": 0.05 + 0.1 * (stats.count - number)}, true)
	hero.spawn_all(made, spot, Vector3.FORWARD)


## A zone of chaos. Over a corpse it gives a charge at the end.
func _ritual(stats: Dictionary) -> void:
	var corpse := use_corpse(stats.spot, 4.0, stats)
	var spot: Vector3 = stats.spot if corpse.is_empty() else corpse.spot
	var made := stats.duplicate()
	made.form = "zone"
	hero.spawn(made, spot, Vector3.FORWARD)
	get_tree().create_timer(stats.life, false).timeout.connect(func() -> void:
		if corpse.is_empty() or not is_instance_valid(hero) or hero.is_dead():
			return
		Skills.add_charge()
		Effects.wave(Net.world, spot, 2.0, Color(1.0, 0.6, 1.6, 0.95), 0.35))


## The spikes come from the skill itself. The bones they tear out stand up: one always, and one for every corpse.
func _unearth(stats: Dictionary) -> void:
	var count := 1
	for i in 4:
		if not use_corpse(hero.global_position + hero.aim() * 3.5, 4.5, stats).is_empty():
			count += 1
	_raise("unearth", "construct", hero.global_position + hero.aim() * 3.0, count)


func _spectre(stats: Dictionary) -> void:
	var corpse := use_corpse(stats.spot, 3.5, stats)
	if not corpse.is_empty():
		Skills.ghost = {"look": corpse.look, "size": corpse.size, "color": corpse.color, "kind": corpse.kind, "abilities": corpse.abilities}
		Skills.assign(0, Skills.slots[0])   # saves it
		Gems.message.emit("The ghost of a %s serves you now" % corpse.kind.capitalize())
	if Skills.ghost.is_empty():
		Gems.message.emit("Point at a fallen monster to bind its ghost")
		return
	_raise("spectre", "ghost", hero.global_position + hero.aim() * 1.5, int(stats.most))


## Calls minions with the numbers of a skill.
func _raise(spell: String, look: String, spot: Vector3, count: int) -> void:
	var made := Gems.spell_stats(spell)
	made.merge({"form": "minion", "look": look, "count": count}, true)
	if spell == "unearth":
		made.life = Tuning.construct_life
		made.most = Tuning.construct_most
	elif spell == "spirits":
		made.life = 5.0
	elif spell == "swarm":
		made.life = 6.0
	if look == "ghost":
		made.beast = Skills.ghost
		if Skills.ghost.abilities.has("Swift"):
			made.pace *= Tuning.swift_speed
		if Skills.ghost.abilities.has("Savage"):
			made.damage *= Tuning.savage_damage
	hero.spawn(made, Vector3(spot.x, 0, spot.z), Vector3.FORWARD)


# --- Corpses ---

func enemy_died(enemy: Node3D) -> void:
	_curse_ends(enemy)
	if Gear.weapon_type() != "sceptre" or enemy.is_in_group("boss"):
		return
	var pile := Node3D.new()
	var flesh := Shapes.paint(enemy.body_color.darkened(0.55))
	var bone := Shapes.paint(Color(0.85, 0.82, 0.72))
	Shapes.part(pile, "ball", Vector3(0, 0.08, 0), Vector3(0.42, 0.12, 0.34), flesh)
	Shapes.part(pile, "ball", Vector3(0.28, 0.14, 0.1), Vector3.ONE * 0.13, bone)
	for i in 3:
		Shapes.part(pile, "stick", Vector3(-0.15 + i * 0.14, 0.2, -0.05), Vector3(0.025, 0.16, 0.025), bone, Vector3(20 * i - 20, 0, 24 * i - 24))
	pile.scale = Vector3.ONE * enemy.size
	pile.rotation.y = randf() * TAU
	pile.position = Vector3(enemy.global_position.x, 0, enemy.global_position.z)
	Net.world.add_child(pile)
	_corpses.append({"node": pile, "life": enemy.full_health(), "left": Tuning.corpse_time, "kind": enemy.kind, "look": enemy.look, "size": enemy.size, "color": enemy.body_color, "abilities": enemy.abilities.duplicate()})
	if _corpses.size() > 40:
		_remove(_corpses[0])


func _remove(corpse: Dictionary) -> void:
	_corpses.erase(corpse)
	if is_instance_valid(corpse.node):
		corpse.node.queue_free()


## The closest corpse to a spot is used up. {} = none. With Sacrifice a skeleton can take its place.
func use_corpse(spot: Vector3, far: float, stats := {}) -> Dictionary:
	var best := {}
	for corpse: Dictionary in _corpses:
		if is_instance_valid(corpse.node):
			var gap: float = corpse.node.global_position.distance_to(spot)
			if gap < far:
				far = gap
				best = corpse
	if not best.is_empty():
		var found := best.duplicate()
		found.spot = best.node.global_position
		Effects.burst(Net.world, found.spot + Vector3.UP * 0.2, Color(0.85, 0.6, 1.0), Color(0.4, 0.15, 0.6, 0.0), 8, 3.5, 0.18, 0.5)
		if randf() >= stats.get("keeps", 0.0):
			_remove(best)
		return found
	if not Skills.buffs.has("sacrifice"):
		return {}
	for minion: Node3D in hero.my_minions():
		if minion.kind in SKELETONS and minion.global_position.distance_to(spot) < maxf(far, 6.0):
			var given := {"spot": minion.global_position, "life": minion.stats.health * Tuning.sacrifice_life, "kind": minion.kind, "look": minion.kind, "size": 1.0, "color": Color.WHITE, "abilities": []}
			minion.fell = true
			minion.go()
			_rise_later(minion.stats, 5.0)
			return given
	return {}


func _curse_ends(enemy: Node3D) -> void:
	var curses: Dictionary = enemy.get_meta("curses", {})
	for kind: String in curses:
		var one: Dictionary = curses[kind]
		if one.until <= Time.get_ticks_msec():
			continue
		var stats: Dictionary = one.stats
		if stats.bloom > 0.0:
			Effects.wave(Net.world, enemy.global_position, stats.bloom, Color(CURSES[kind] * 1.5, 0.8), 0.3)
			for other: Node3D in get_tree().get_nodes_in_group("enemies"):
				if other != enemy and other.global_position.distance_to(enemy.global_position) < stats.bloom + other.body_radius():
					curse(other, stats)
		if stats.doom > 0.0:
			Triggers._later(stats, "spirit", "chaos", stats.hurt * stats.doom, 2.6, enemy.global_position)


# --- Minions that come back ---

## A minion was killed by monsters.
func minion_died(stats: Dictionary) -> void:
	if not stats.look in SKELETONS:
		return
	if Skills.buffs.has("feast"):
		_rise_later(stats, 3.0)
		return
	_fallen.append(stats)
	if _fallen.size() > 6:
		_fallen.pop_front()


func _rise_later(stats: Dictionary, time: float) -> void:
	get_tree().create_timer(time, false).timeout.connect(_rise.bind(stats))


func _rise(stats: Dictionary) -> void:
	if not is_instance_valid(hero) or hero.is_dead() or hero.my_minions(stats.look).size() >= stats.most:
		return
	var again := stats.duplicate()
	again.count = 1
	if not again.get("risen", false):
		again.risen = true
		again.damage *= 1.0 + again.crazed
	hero.spawn(again, hero.global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 1.5, Vector3.FORWARD)


## The Skeletal Cleric. True when somebody stood up.
func raise_fallen() -> bool:
	while not _fallen.is_empty():
		var stats: Dictionary = _fallen.pop_back()
		if hero.my_minions(stats.look).size() < stats.most:
			_rise(stats)
			return true
	return false


# --- Every moment ---

func _physics_process(delta: float) -> void:
	for corpse: Dictionary in _corpses.duplicate():
		corpse.left -= delta
		if corpse.left <= 0.0 or not is_instance_valid(corpse.node):
			_remove(corpse)
	for ground: Dictionary in _grounds.duplicate():
		ground.left -= delta
		if ground.left <= 0.0:
			_grounds.erase(ground)
	_wither_in -= delta
	_swarm_in -= delta
	if _wither_in <= 0.0:
		_wither_in = 1.0
		for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
			if Skills.buffs.has("presence") and enemy.global_position.distance_to(hero.global_position) < Tuning.presence_size:
				wither(enemy)
			for ground: Dictionary in _grounds:
				if enemy.global_position.distance_to(ground.spot) < ground.stats.blast + enemy.body_radius():
					curse(enemy, ground.stats)
	if _swarm_in <= 0.0 and Skills.buffs.has("swarm") and not hero.is_dead():
		_swarm_in = 1.0
		for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
			if enemy.is_chasing() and enemy.global_position.distance_to(hero.global_position) < 9.0:
				_raise("swarm", "swarm", hero.global_position, 1)
				break
