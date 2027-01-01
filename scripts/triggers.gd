extends Node
## Every hit of the own hero goes through strike(): critical hits, poison, and the rules that make
## one skill call another. The rules come from the skill tree and from active buffs, as a Dictionary "does":
##   on: "hit", "kill", "cast", "basic" (free attack), "roll", "move" (landed after a movement skill), "hurt", "crit", "expire" (a minion is gone)
##   or_on: a second event. or: a second "if"
##   and for legendary items: "walk" (every few steps), "time" (every second)
##   of: only for these skills, forms or elements ("minion" for hits of minions). if: "cold", "frozen", "shocked", "burning", "poisoned", "elite", "full" (health)
##   nth: only each nth time. chance: 0.2 = 20%. pause: seconds until it can happen again
##   do: "cast" (a new skill, with the numbers of `skills` in game.cfg; skill: the gem whose level and supports count), "heal" (% health), "mana", "ready" (movement skills),
##       "free" (another attack skill of the hero), "gift" (a random buff of legendaries.gd),
##       "spread" (ailments and poison jump to others), "gain" (a short buff)
## What a rule makes never starts other rules, except by killing something.

const Occult := preload("res://scripts/occult.gd")
const Burning := preload("res://scripts/burning.gd")
const Effects := preload("res://scripts/effects.gd")
const GOLD := Color(1.0, 0.72, 0.15)
const PLAIN := Color(1.0, 0.92, 0.55)

var number_color := PLAIN     # for the damage number of the hit that is counted right now
var _counts := {}
var _last := {}
var _made := 0                # extra skills in the last moment
var _made_left := 0.0


func _process(delta: float) -> void:
	_made_left -= delta
	if _made_left <= 0.0:
		_made_left = 0.25
		_made = 0


## One hit on one monster. part: 0.5 = half of the damage.
func strike(enemy: Node3D, stats: Dictionary, push: Vector3, part := 1.0) -> void:
	if not is_instance_valid(enemy) or not enemy.is_in_group("enemies"):
		return
	var hero: Node3D = Net.local_hero
	var damage: float = stats.damage * part
	if stats.cold_bonus > 0.0 and enemy.is_cold():
		damage *= 1.0 + stats.cold_bonus
	if Passives.has("ranger_shatter") and is_instance_valid(hero):
		damage *= 1.0 + 0.5 * clampf(enemy.global_position.distance_to(hero.global_position) / 14.0, 0.0, 1.0)
	if Passives.has("shadow_wildfire") and enemy.health_part() > 0.99:
		damage *= 2.0
	if Gear.power_total("gamble") > 0.0:
		damage *= randf_range(Tuning.gamble[0], Tuning.gamble[1])
	var fresh: bool = stats.ambush > 0.0 and enemy.health_part() > 0.99
	if fresh:
		damage *= 1.0 + stats.ambush
	if stats.close > 0.0 and is_instance_valid(hero):
		damage *= 1.0 + stats.close * clampf(inverse_lerp(Tuning.support_close_range[1], Tuning.support_close_range[0], enemy.global_position.distance_to(hero.global_position)), 0.0, 1.0)
	var broke := false
	if enemy.is_frozen() and (stats.thaw > 0.0 or stats.shatter > 0.0):
		damage *= 1.0 + stats.thaw
		broke = true
	_break_shards(enemy, stats)
	var lucky: bool = stats.sure or randf() * 100.0 < Gear.crit_chance(stats.crit + (stats.ambush * 100.0 if fresh else 0.0)) * stats.crit_part
	if lucky:
		damage *= 1.0 + Tuning.crit_damage + (Gear.total("crit_damage") + stats.strong_crit) / 100.0
		number_color = GOLD
		Sound.play("crit")
		Effects.burst(enemy.get_parent(), enemy.global_position + Vector3.UP, Color(1.0, 0.9, 0.4), Color(1.0, 0.6, 0.1, 0.0), 6, 6.0, 0.13, 0.3)
	if Passives.has("shadow_cruel") and enemy.health_part() < 0.15 and not enemy.is_in_group("boss"):
		damage = maxf(damage, enemy.full_health())
	damage *= _before_hit(enemy, stats)
	if is_instance_valid(hero) and hero.wild:
		damage *= hero.wild.before_hit(enemy, stats, lucky) * hero.warrior.before_hit(enemy, stats) * hero.druid.before_hit(enemy, stats, lucky) * hero.monk.before_hit(enemy, stats, lucky) * hero.duel.before_hit(enemy, stats, lucky)
	damage += _pull_impale(enemy)
	var extra := {}
	var all := 0.0
	for element: String in stats.extra:
		var added: Array = stats.extra[element]
		var added_hit: float = damage * added[0] * weakness(enemy, element)
		extra[element] = [added_hit, added[1], added[2]]
		all += added_hit
	damage *= weakness(enemy, stats.element)
	all += damage
	enemy.take_hit(damage, push, false, stats.element, stats.power if stats.element != "" else 1.0 + stats.stun + (100.0 if stats.brink else 0.0), stats.boost, extra)
	damage = all
	number_color = PLAIN
	var venom: float = stats.poison + (Gear.total("poison_hit") / 100.0 if stats.depth == 0 else 0.0)
	if venom > 0.0:
		venom *= 1.0 + stats.dot_more
		poison(enemy, damage * venom)
		if stats.twice > 0.0:
			poison(enemy, damage * venom * stats.twice)
	_leave_marks(enemy, stats)
	_after_hit(enemy, stats, damage)
	if is_instance_valid(hero) and hero.wild:
		hero.wild.hit(enemy, stats, damage)
		hero.magic.hit(enemy, stats, damage)
		hero.warrior.hit(enemy, stats, damage)
		hero.druid.hit(enemy, stats, damage)
		hero.monk.hit(enemy, stats, damage)
		hero.duel.hit(enemy, stats, damage)
	if broke:
		_break_ice(enemy, stats)
	elif stats.burst > 0.0:    # Snipe with perfect timing
		_later(stats, "wave", "", stats.damage * stats.burst, Tuning.snipe_burst_size * (1.0 + Gear.total("area") / 100.0), enemy.global_position, enemy)
	_wake_others(enemy, stats)
	if is_instance_valid(hero) and stats.depth == 0:
		hero.heal(Gear.total("leech"))
	if stats.depth > 0:
		return
	fire("hit", enemy.global_position, enemy, stats)
	if lucky:
		fire("crit", enemy.global_position, enemy, stats)


# --- What the supports of the bow leave on a monster. Each player counts his own, only for his own hits ---

func _leave_marks(enemy: Node3D, stats: Dictionary) -> void:
	var now := Time.get_ticks_msec()
	if stats.expose > 0.0:
		enemy.set_meta("exposed_" + (stats.expose_kind if stats.expose_kind != "" else stats.element), [stats.expose, now + int(Tuning.support_expose_time * 1000)])
	if stats.potent > 0.0:
		enemy.set_meta("exposed_all", [stats.potent, now + int(Tuning.support_expose_time * 1000)])
	if stats.corrode > 0.0:
		var old: Array = enemy.get_meta("corroded", [0.0, 0])
		enemy.set_meta("corroded", [minf((old[0] if old[1] > now else 0.0) + stats.corrode, stats.corrode * Tuning.support_corrosion_most), now + int(Tuning.support_corrosion_time * 1000)])
	if stats.plague > 0.0:
		enemy.set_meta("plague", [stats.plague, now + int((Tuning.poison_time + 1.0) * 1000)])


## How much more damage of this kind it takes, 1.0 = normal. "" is physical, "poison" is poison.
func weakness(enemy: Node3D, element: String) -> float:
	var now := Time.get_ticks_msec()
	if element in ["", "poison"]:
		var eaten: Array = enemy.get_meta("corroded", [0.0, 0])
		var wounded: Array = enemy.get_meta("wounded", [0.0, 0])
		return 1.0 + (wounded[0] if element == "" and wounded[1] > now else 0.0) + (eaten[0] if eaten[1] > now else 0.0) + (Tuning.broken_more if element == "" and is_broken(enemy) else 0.0) \
				+ (Occult.cursed(enemy, "vulnerability") if element == "" else 0.0)
	var more := 1.0
	if element == "chaos":
		more += Occult.cursed(enemy, "despair") + Occult.withered(enemy)
	if element in ["fire", "cold", "shock"]:
		more += Occult.cursed(enemy, "elemweak")
	for mark: String in ["exposed_" + element, "exposed_all"]:
		var exposed: Array = enemy.get_meta(mark, [0.0, 0])
		more += exposed[0] if exposed[1] > now else 0.0
	return more


## Supports and states that make one hit stronger.
func _before_hit(enemy: Node3D, stats: Dictionary) -> float:
	var more := 1.0
	var strong: bool = enemy.rank == "rare" or enemy.is_in_group("boss")
	if stats.penetrate > 0.0 and strong:
		more *= 1.0 + stats.penetrate
	if stats.heft > 0.0:
		more *= 1.0 + randf() * stats.heft
	if stats.vs_broken > 0.0 and is_broken(enemy):
		more *= 1.0 + stats.vs_broken
		enemy.remove_meta("broken")
		Effects.burst(enemy.get_parent(), enemy.global_position + Vector3.UP, Color(0.9, 0.92, 1.0), Color(0.5, 0.5, 0.6, 0.2), 14, 8.0, 0.2, 0.5, 14.0, "stone")
		Sound.play("slam")
	if stats.far > 0.0 and is_instance_valid(Net.local_hero):
		more *= 1.0 + stats.far * clampf(inverse_lerp(3.5, 9.0, enemy.global_position.distance_to(Net.local_hero.global_position)), 0.0, 1.0)
	if stats.vs_held > 0.0 and (enemy.is_frozen() or enemy.is_stunned()):
		more *= 1.0 + stats.vs_held
	if stats.finish > 0.0 and enemy.health_part() < Tuning.low_life:
		more *= 1.0 + stats.finish
	if stats.each_ailment > 0.0:
		more *= 1.0 + stats.each_ailment * (int(enemy.ailments.is_burning()) + int(enemy.is_cold()) + int(enemy.ailments.is_shocked()))
	if strong and is_instance_valid(Net.local_hero):
		more *= 1.0 + Net.local_hero.gunner.worn_down(enemy)
	if stats.reap > 0.0 and Occult.rots(enemy) > 0:
		more *= 1.0 + stats.reap
	return more


## Impaled: a part of an earlier hit is dealt again.
func _pull_impale(enemy: Node3D) -> float:
	var stuck: Array = enemy.get_meta("impaled", [0.0, 0])
	if stuck[1] <= 0:
		return 0.0
	enemy.set_meta("impaled", [stuck[0], stuck[1] - 1])
	return stuck[0]


func is_broken(enemy: Node3D) -> bool:
	var broken: Array = enemy.get_meta("broken", [0.0, 0])
	return broken[0] >= 1.0 and broken[1] > Time.get_ticks_msec()


## Breaks armour a bit more. part: 0.25 = four hits for a normal monster.
func _break_armour(enemy: Node3D, part: float) -> void:
	var now := Time.get_ticks_msec()
	if enemy.is_in_group("boss"):
		part *= 0.35
	elif enemy.rank == "rare":
		part *= 0.6
	var broken: Array = enemy.get_meta("broken", [0.0, 0])
	var filled: float = (broken[0] if broken[1] > now else 0.0)
	if filled >= 1.0:
		return
	enemy.set_meta("broken", [filled + part, now + int(Tuning.broken_time * 1000)])
	if filled + part >= 1.0:
		Effects.burst(enemy.get_parent(), enemy.global_position + Vector3.UP, Color(0.85, 0.87, 0.95), Color(0.45, 0.45, 0.55, 0.3), 9, 6.0, 0.16, 0.5, 14.0, "stone")
		Effects.wave(enemy.get_parent(), enemy.global_position, 1.2, Color(0.9, 0.95, 1.3, 0.9), 0.3)


## Bleeding, impale and so on. damage: of the main hit.
func _after_hit(enemy: Node3D, stats: Dictionary, damage: float) -> void:
	if stats.armour_break > 0.0:
		var was := is_broken(enemy)
		_break_armour(enemy, stats.armour_break)
		if stats.armour_boom > 0.0 and not was and is_broken(enemy):
			_later(stats, "boom", "fire", stats.damage * stats.armour_boom, 2.4, enemy.global_position)
	if stats.impale > 0.0:
		var stuck: Array = enemy.get_meta("impaled", [0.0, 0])
		enemy.set_meta("impaled", [maxf(damage * stats.impale, stuck[0] * 0.5), mini(stuck[1] + 1 + int(stats.impale_more), 5)])
	if stats.payoff > 0.0 and (enemy.is_stunned() or enemy.ailments.is_primed()):   # Boneshatter
		enemy.stun(Tuning.stun_time)
		Net.effect(enemy, "stun", Tuning.stun_time)
		_later(stats, "quake", "", damage * stats.payoff, stats.blast, enemy.global_position)
	if stats.impact_wave > 0.0 and enemy.is_stunned():
		_later(stats, "wave", "", damage * stats.impact_wave, 2.4, enemy.global_position, enemy)
	if stats.sky > 0.0:    # Primal Strikes
		_later(stats, "shock", "shock", damage * stats.sky * (2.0 if enemy.ailments.is_shocked() else 1.0), 1.9, enemy.global_position)
	if stats.marks > 0.0:    # Shattering Palm
		for other: Node3D in get_tree().get_nodes_in_group("enemies"):
			if other.global_position.distance_to(enemy.global_position) < 3.6:
				other.set_meta("shards", [stats.damage * stats.marks, stats.blast, Time.get_ticks_msec() + 5000])
				Effects.spikes(other.get_parent(), other.global_position, 0.5, 3, 0.5)
	if stats.icebite > 0.0 and enemy.is_frozen():
		Skills.gain("icebite", {"cold": stats.icebite}, 6.0, "Ice Bite")
	if stats.rupture > 0.0:
		_rupture(enemy, stats)
	if stats.bleed > 0.0:
		add_dot(enemy, "bleed", damage * stats.bleed * (1.0 + stats.dot_more), 4.0 * stats.dot_time)
	if stats.drain > 0.0:
		add_dot(enemy, "drain", stats.damage * stats.drain * (1.0 + stats.dot_more) * stats.life * stats.dot_time, stats.life * stats.dot_time, stats)
	if stats.contagion > 0.0:
		add_dot(enemy, "contagion", stats.damage / stats.base * 0.3 * stats.contagion * (1.0 + stats.dot_more) * stats.life * stats.dot_time, stats.life * stats.dot_time, stats)
	var leech: float = stats.leech_part + Skills.buff_total("leech_part") / 100.0
	if leech > 0.0 and is_instance_valid(Net.local_hero):
		Net.local_hero.heal(minf(damage * leech, Net.local_hero.max_health() * 0.05))
	if stats.depth == 0 and is_instance_valid(Net.local_hero):
		var drunk := Gear.total("leech_life")
		if drunk > 0.0:
			Net.local_hero.heal(minf(damage * drunk / 100.0, Net.local_hero.max_health() * Tuning.leech_most))
		drunk = Gear.total("leech_mana")
		if drunk > 0.0:
			Net.local_hero.mana = minf(Net.local_hero.mana + minf(damage * drunk / 100.0, Net.local_hero.max_mana() * Tuning.leech_most), Net.local_hero.max_mana())
	if stats.cull > 0.0 and enemy.is_in_group("enemies") and enemy.health_part() < stats.cull * (1.0 if enemy.rank == "rare" or enemy.is_in_group("boss") else 2.0):
		enemy.take_hit(enemy.full_health(), Vector3.ZERO)
		return
	if stats.reignite > 0.0 and enemy.ailments.is_burning():
		_later(stats, "boom", "fire", damage * stats.reignite, 2.0, enemy.global_position)
	if stats.holds > 0.0:
		enemy.stun(stats.holds)
		Net.effect(enemy, "stun", stats.holds)
	if enemy.ailments.is_shocked():
		if stats.vs_shocked > 0.0:
			_later(stats, "shock", "shock", stats.damage * stats.vs_shocked, 1.7, enemy.global_position)
		if stats.conducts > 0.0:
			_later(stats, "shock", "shock", damage * stats.conducts, 2.6, enemy.global_position, enemy)
		if stats.innervates > 0.0:
			Skills.gain("innervate", {"gain_shock": stats.innervates}, 5.0, "Innervate")
	if stats.beam > 0.0 and stats.depth == 0:
		_jump(enemy, stats, stats.beam, 1)
	if stats.living > 0.0 and randf() < 0.34:
		_jump(enemy, stats, stats.living, 2)
	if stats.withers > 0.0 and randf() < stats.withers:
		Occult.wither(enemy)
	if stats.hex > 0.0:
		Occult.blow_up(enemy, stats)
	if stats.slows > 0.0:
		enemy.slow(stats.slows)
		Net.effect(enemy, "slow", stats.slows)
	if stats.blinds > 0.0:
		enemy.weaken(stats.blinds)
		Net.effect(enemy, "weaken", stats.blinds)
	if stats.rage > 0.0:
		Skills.add_rage(stats.rage)


## Lightning from a monster to others.
func _jump(enemy: Node3D, stats: Dictionary, part: float, jumps: int) -> void:
	var made: Dictionary = Gems._fresh_stats({"id": stats.get("id", ""), "form": "chain", "element": "shock", "damage": stats.damage * part, "jumps": jumps, "range": 6.5, "depth": 1, "color": Color(0.66, 0.64, 1.0)})
	var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	var best := 6.5
	for other: Node3D in get_tree().get_nodes_in_group("enemies"):
		var gap := other.global_position - enemy.global_position
		gap.y = 0.0
		if other != enemy and gap.length() < best and gap.length() > 0.1:
			best = gap.length()
			way = gap.normalized()
	if best < 6.5:
		get_tree().create_timer(0.03, false).timeout.connect(_cast_now.bind(made, enemy.global_position, way, enemy.get_instance_id(), Net.map_seed))


## The shards of Shattering Palm explode with the next hit.
func _break_shards(enemy: Node3D, stats: Dictionary) -> void:
	if not enemy.has_meta("shards") or stats.get("id", "") == "palm":
		return
	var shards: Array = enemy.get_meta("shards")
	enemy.remove_meta("shards")
	if shards[2] > Time.get_ticks_msec():
		_later({"id": "palm"}, "cold", "cold", shards[0], shards[1], enemy.global_position)


## Haemorrhage: all the blood at once.
func _rupture(enemy: Node3D, stats: Dictionary) -> void:
	var wounds := dots(enemy, "bleed")
	if wounds.is_empty():
		return
	var all := 0.0
	for wound: Node in wounds:
		all += wound.rest()
		wound.queue_free()
	all *= stats.rupture
	Effects.burst(enemy.get_parent(), enemy.global_position + Vector3.UP, Color(1.0, 0.15, 0.1), Color(0.5, 0.0, 0.0, 0.3), 22, 8.0, 0.2, 0.5, 14.0)
	number_color = Color(1.0, 0.25, 0.25)
	enemy.take_hit(all, Vector3.ZERO)
	number_color = PLAIN
	_later(stats, "gore", "", all * 0.4, 2.2, enemy.global_position, enemy)


## The ice of a frozen monster breaks. Snipe makes an explosion of it.
func _break_ice(enemy: Node3D, stats: Dictionary) -> void:
	enemy.thaw()
	Sound.play("glass")
	Effects.burst(enemy.get_parent(), enemy.global_position + Vector3.UP * 0.8, Color(0.85, 0.97, 1.0), Color(0.5, 0.8, 1.0, 0.3), 18, 8.0, 0.2, 0.5, 14.0, "cone")
	if stats.shatter > 0.0:
		_later(stats, "cold", "cold", stats.damage * stats.shatter, Tuning.snipe_shatter_size * (1.0 + Gear.total("area") / 100.0), enemy.global_position, enemy)


## Lightning wakes the rods, fire the gas.
func _wake_others(enemy: Node3D, stats: Dictionary) -> void:
	if is_instance_valid(Net.local_hero):
		Net.local_hero.gunner.wake_bolts(enemy.global_position, stats)
	if stats.element == "shock" and stats.get("id", "") != "rod":
		for rod: Node3D in get_tree().get_nodes_in_group("rods"):
			if rod.stats.wakes == "shock" and rod.global_position.distance_to(enemy.global_position) < rod.stats.blast + enemy.body_radius():
				rod.pulse()
	if (stats.element == "fire" or stats.extra.has("fire")) and stats.get("id", "") != "gas":
		for cloud: Node3D in get_tree().get_nodes_in_group("gas"):
			if cloud.global_position.distance_to(enemy.global_position) < cloud.stats.blast + enemy.body_radius():
				cloud.light_up()
		for grenade: Node3D in get_tree().get_nodes_in_group("grenades"):
			if stats.get("id", "") != "grenade" and grenade.global_position.distance_to(enemy.global_position) < 2.5:
				grenade.light_up()
	for crystal: Node3D in get_tree().get_nodes_in_group("crystals"):
		if not stats.get("id", "") in ["glacial", "frostwall"] and crystal.global_position.distance_to(enemy.global_position) < 1.0 + enemy.body_radius():
			crystal.crack()


## An extra hit on everything around a spot, a moment later.
func _later(from: Dictionary, look: String, element: String, damage: float, size: float, spot: Vector3, ignore: Node3D = null) -> void:
	var made: Dictionary = Gems._fresh_stats({"id": from.get("id", ""), "form": "area", "look": look, "element": element, "damage": damage, "blast": size,
			"knockback": 5.0, "depth": 1, "color": {"cold": Color(0.6, 0.88, 1.0), "fire": Color(1.0, 0.5, 0.12)}.get(element, Color(0.6, 0.95, 0.3))})
	get_tree().create_timer(0.06, false).timeout.connect(_cast_now.bind(made, spot, Vector3.FORWARD, ignore.get_instance_id() if ignore else 0, Net.map_seed))


func poison(enemy: Node3D, damage: float) -> void:
	if is_instance_valid(Net.local_hero) and Net.local_hero.wild:
		Net.local_hero.wild.save_up(damage)
	if enemy.is_in_group("enemies"):
		add_dot(enemy, "poison", damage * weakness(enemy, "poison"))


## Hurts it for a while. Of Essence Drain and Contagion there is only one on each monster, the others add up.
func add_dot(enemy: Node3D, kind: String, damage: float, life := 0.0, stats := {}) -> void:
	if not enemy.is_in_group("enemies"):
		return
	if kind in ["bleed", "poison", "fire"]:    # damaging ailments. Essence Drain and Contagion already have it from the skill
		damage *= 1.0 + (Gear.total("dot") + Gear.total("ailments") + (Gear.total("poison") if kind == "poison" else 0.0)) / 100.0
	var chained := 1.0 + Occult.cursed(enemy, "tempchains")    # Temporal Chains: longer, so more of it
	damage *= chained
	life = (life if life > 0.0 else Tuning.poison_time) * chained
	var same := enemy.get_children().filter(func(child: Node) -> bool: return child is Burning and child.kind == kind)
	if kind in ["drain", "contagion"] and not same.is_empty():
		same[0].renew(damage)
		return
	if same.size() >= Tuning.poison_most:
		same.pick_random().damage += damage * 0.5
		return
	var fresh := Burning.new()
	fresh.enemy = enemy
	fresh.kind = kind
	fresh.damage = damage
	fresh.life = life if life > 0.0 else Tuning.poison_time
	fresh.heal = stats.get("heal", 0.0)
	fresh.stats = stats
	fresh.shown = same.is_empty()
	enemy.add_child(fresh)


func dots(enemy: Node3D, kind: String) -> Array:
	return enemy.get_children().filter(func(child: Node) -> bool: return child is Burning and child.kind == kind)


func is_poisoned(enemy: Node3D) -> bool:
	return enemy.get_children().any(func(child: Node) -> bool: return child is Burning and child.kind == "poison")


## A monster died not far from the own hero.
func died(enemy: Node3D) -> void:
	Skills.on_kill(enemy)
	_break_shards(enemy, {})
	if int(enemy.get_meta("tame", 0)) > Time.get_ticks_msec() and is_instance_valid(Net.local_hero):
		Net.local_hero.tamed(enemy)
	_spread_contagion(enemy)
	if is_instance_valid(Net.local_hero) and Net.local_hero.occult:
		Net.local_hero.occult.enemy_died(enemy)
		Net.local_hero.gunner.enemy_died(enemy)
		Net.local_hero.wild.enemy_died(enemy)
		Net.local_hero.magic.enemy_died(enemy)
		Net.local_hero.warrior.enemy_died(enemy)
		Net.local_hero.druid.enemy_died(enemy)
		Net.local_hero.monk.enemy_died(enemy)
		Net.local_hero.duel.enemy_died(enemy)
	var plague: Array = enemy.get_meta("plague", [0.0, 0])
	if plague[1] > Time.get_ticks_msec():
		_later({"id": "gas"}, "plague", "", enemy.full_health() * plague[0], Tuning.support_plague_size, enemy.global_position)
	fire("kill", enemy.global_position, enemy, {})


## Contagion jumps on, and takes Essence Drain with it.
func _spread_contagion(enemy: Node3D) -> void:
	var sick := dots(enemy, "contagion")
	if sick.is_empty():
		return
	var stats: Dictionary = sick[0].stats
	var drains := dots(enemy, "drain")
	var far: float = stats.spread * stats.blast / maxf(Tuning.skills.contagion.blast, 0.1)
	Effects.wave(Net.world, enemy.global_position, far, Color(0.6, 1.3, 0.7, 0.9), 0.35)
	for other: Node3D in get_tree().get_nodes_in_group("enemies"):
		if other != enemy and other.global_position.distance_to(enemy.global_position) < far + other.body_radius():
			add_dot(other, "contagion", sick[0].damage * 1.15, sick[0].life, stats)
			if not drains.is_empty():
				add_dot(other, "drain", drains[0].damage, drains[0].life, drains[0].stats)


## Something happened: does a rule wait for it?
func fire(event: String, spot: Vector3, enemy: Node3D, stats: Dictionary) -> void:
	var hero: Node3D = Net.local_hero
	if not is_instance_valid(hero) or hero.is_dead():
		return
	for rule: Array in Passives.rules + Gear.rules() + Skills.buff_rules():
		var does: Dictionary = rule[1]
		if event not in [does.on, does.get("or_on", "")] or not _fits(does, enemy, stats):
			continue
		var now := Time.get_ticks_msec()
		if now - int(_last.get(rule[0], -100000)) < does.get("pause", 0.1) * 1000.0:
			continue
		if does.has("nth"):
			_counts[rule[0]] = _counts.get(rule[0], 0) + 1
			if _counts[rule[0]] < does.nth:
				continue
			_counts[rule[0]] = 0
		if randf() > does.get("chance", 1.0):
			continue
		_last[rule[0]] = now
		_act(rule[0], does, spot, enemy, stats)


func _fits(does: Dictionary, enemy: Node3D, stats: Dictionary) -> bool:
	if does.has("of") and not does.of.any(func(tag: String) -> bool:
			return stats.get("extra", {}).has(tag) or tag != "" and tag in [stats.get("id", ""), stats.get("form", ""), stats.get("element", ""), stats.get("role", ""), "minion" if stats.get("form", "") == "minion" or stats.get("summoned", false) else ""]):
		return false
	return _state(does.get("if", ""), enemy, stats) or (does.has("or") and _state(does.or, enemy, stats))


func _state(which: String, enemy: Node3D, _stats: Dictionary) -> bool:
	match which:
		"cold": return enemy.is_cold()
		"frozen": return enemy.is_frozen()
		"shocked": return enemy.ailments.is_shocked()
		"burning": return enemy.ailments.is_burning()
		"poisoned": return is_poisoned(enemy)
		"bleeding": return not dots(enemy, "bleed").is_empty()
		"elite": return enemy.rank == "rare" or enemy.is_in_group("boss")
		"full": return Net.local_hero.health >= Net.local_hero.max_health() * 0.95
	return true


func _act(id: String, does: Dictionary, spot: Vector3, enemy: Node3D, stats: Dictionary) -> void:
	var hero: Node3D = Net.local_hero
	match does.do:
		"cast":
			_made += 1
			if _made > Tuning.trigger_most:
				return
			var made: Dictionary = Gems.trigger_stats(does)
			if does.has("part"):   # a part of the full health of the dead monster
				made.damage = enemy.full_health() * does.part
				made.extra = {}
			var way: Vector3 = hero.aim()
			if made.around:
				way = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
			if does.has("from_hero"):
				spot = hero.global_position
			if made.form == "line" and enemy:
				way = (spot - hero.global_position).normalized()
			# A moment later: it can be seen better, and the monster list is not changed while it is read.
			get_tree().create_timer(does.get("later", 0.07), false).timeout.connect(
					_cast_now.bind(made, spot, way, enemy.get_instance_id() if enemy else 0, Net.map_seed))
		"heal": hero.heal(hero.max_health() * does.amount / 100.0)
		"mana": hero.mana = minf(hero.mana + does.amount, hero.max_mana())
		"ready": Skills.make_ready()
		"gain": Skills.gain("tree_" + id, does.gives, does.life, Gear.Legendaries.ITEMS[id.trim_prefix("legend_")].name if id.begins_with("legend_") else "")
		"spread": _spread(does, spot, enemy)
		"free": _cast_free(stats.get("id", ""))
		"gift":
			give_gift(randi() % Gear.Legendaries.GIFTS.size(), does.life)


## A random good thing for a while, see GIFTS in legendaries.gd.
func give_gift(which: int, life: float) -> void:
	var gift: Array = Gear.Legendaries.GIFTS[which]
	var hero: Node3D = Net.local_hero
	# The same gift again only lasts longer. Different ones work together.
	var id := "gift_%d" % which
	var left: float = Skills.buffs[id].left if Skills.buffs.has(id) else 0.0
	Skills.gain(id, gift[1], maxf(life, left), gift[0].split(":")[0], gift[2])
	Gems.message.emit(gift[0])
	Effects.wave(hero.get_parent(), hero.global_position, 2.8, Color(gift[3] * 1.6, 0.95), 0.45)


## One of the other attack skills of the hero, without mana.
func _cast_free(not_this: String) -> void:
	var ids: Array = Gems.skill_slots.map(func(gem: Dictionary) -> String: return gem.get("id", "")).filter(func(one: String) -> bool:
		return one not in ["", not_this] and Skills.fits_weapon(one) and Gems.SKILLS[one].form in ["shot", "area", "line", "chain", "ring", "comet", "rod", "wall", "crystals"] and not Tuning.skills[one].get("charge", false))
	if ids.is_empty():
		return
	var hero: Node3D = Net.local_hero
	var made: Dictionary = Gems.spell_stats(ids.pick_random())
	made.depth = 1
	var spot: Vector3 = hero.global_position
	if made.form in ["area", "comet", "rod", "wall"]:
		spot = hero.aim_spot(made.ahead if made.ahead > 0.0 else made.range)
	get_tree().create_timer(0.12, false).timeout.connect(_cast_now.bind(made, spot, hero.aim(), 0, Net.map_seed))


func _spread(does: Dictionary, spot: Vector3, from: Node3D) -> void:
	var hot: float = Gear.weapon_damage() * does.get("damage", 1.0) * Gems.increases(Gems.own_tags(), does.get("element", "")) * Passives.damage_factor(true)
	Effects.wave(Net.world, spot, does.blast, Color(0.6, 1.4, 0.3, 0.9), 0.35)
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if enemy != from and enemy.global_position.distance_to(spot) < does.blast + enemy.body_radius():
			poison(enemy, hot)


## The monster may be gone by now, or even the whole map.
func _cast_now(made: Dictionary, spot: Vector3, way: Vector3, enemy_id: int, his_seed: int) -> void:
	var hero: Node3D = Net.local_hero
	if his_seed != Net.map_seed or not is_instance_valid(hero) or not hero.is_inside_tree():
		return
	hero.spawn_all(made, spot, way, instance_from_id(enemy_id) as Node3D if is_instance_id_valid(enemy_id) else null)
	if made.echo > 0.0:   # the support Echo
		var repeat := made.duplicate()
		repeat.damage *= made.echo
		repeat.echo = 0.0
		get_tree().create_timer(Tuning.support_echo_delay, false).timeout.connect(_cast_now.bind(repeat, spot, way, 0, his_seed))
