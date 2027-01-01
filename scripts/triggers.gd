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
	if Passives.has("assassin_wildfire") and enemy.health_part() > 0.99:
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
	var lucky: bool = stats.sure or randf() * 100.0 < (Gear.total("crit") + stats.crit + (stats.ambush * 100.0 if fresh else 0.0)) * stats.crit_part
	if lucky:
		damage *= 1.0 + Tuning.crit_damage + (Gear.total("crit_damage") + stats.strong_crit) / 100.0
		number_color = GOLD
		Sound.play("crit")
		Effects.burst(enemy.get_parent(), enemy.global_position + Vector3.UP, Color(1.0, 0.9, 0.4), Color(1.0, 0.6, 0.1, 0.0), 6, 6.0, 0.13, 0.3)
	if Passives.has("assassin_cruel") and enemy.health_part() < 0.15 and not enemy.is_in_group("boss"):
		damage = maxf(damage, enemy.full_health())
	var extra := {}
	var all := 0.0
	for element: String in stats.extra:
		var added: Array = stats.extra[element]
		var added_hit: float = damage * added[0] * weakness(enemy, element)
		extra[element] = [added_hit, added[1], added[2]]
		all += added_hit
	damage *= weakness(enemy, stats.element)
	all += damage
	enemy.take_hit(damage, push, false, stats.element, stats.power, stats.boost, extra)
	damage = all
	number_color = PLAIN
	var venom: float = stats.poison + (Gear.total("poison_hit") / 100.0 if stats.depth == 0 else 0.0)
	if venom > 0.0:
		poison(enemy, damage * venom)
		if stats.twice > 0.0:
			poison(enemy, damage * venom * stats.twice)
	_leave_marks(enemy, stats)
	if broke:
		_break_ice(enemy, stats)
	elif stats.burst > 0.0:    # Snipe with perfect timing
		_later(stats, "wave", "", stats.damage * stats.burst, Tuning.snipe_burst_size * (1.0 + Gear.total("area") / 100.0), enemy.global_position, enemy)
	_wake_others(enemy, stats)
	if stats.burn > 0.0 and enemy.is_in_group("enemies"):
		_add_burn(enemy, damage * stats.burn, false)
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
		enemy.set_meta("exposed", [stats.element, stats.expose, now + int(Tuning.support_expose_time * 1000)])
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
		return 1.0 + (eaten[0] if eaten[1] > now else 0.0)
	var exposed: Array = enemy.get_meta("exposed", ["", 0.0, 0])
	return 1.0 + (exposed[1] if exposed[0] == element and exposed[2] > now else 0.0)


## The ice of a frozen monster breaks. Snipe makes an explosion of it.
func _break_ice(enemy: Node3D, stats: Dictionary) -> void:
	enemy.thaw()
	Sound.play("glass")
	Effects.burst(enemy.get_parent(), enemy.global_position + Vector3.UP * 0.8, Color(0.85, 0.97, 1.0), Color(0.5, 0.8, 1.0, 0.3), 18, 8.0, 0.2, 0.5, 14.0, "cone")
	if stats.shatter > 0.0:
		_later(stats, "cold", "cold", stats.damage * stats.shatter, Tuning.snipe_shatter_size * (1.0 + Gear.total("area") / 100.0), enemy.global_position, enemy)


## Lightning wakes the rods, fire the gas.
func _wake_others(enemy: Node3D, stats: Dictionary) -> void:
	if stats.element == "shock" and stats.get("id", "") != "rod":
		for rod: Node3D in get_tree().get_nodes_in_group("rods"):
			if rod.global_position.distance_to(enemy.global_position) < rod.stats.blast + enemy.body_radius():
				rod.pulse()
	if (stats.element == "fire" or stats.extra.has("fire") or stats.burn > 0.0) and stats.get("id", "") != "gas":
		for cloud: Node3D in get_tree().get_nodes_in_group("gas"):
			if cloud.global_position.distance_to(enemy.global_position) < cloud.stats.blast + enemy.body_radius():
				cloud.light_up()


## An extra hit on everything around a spot, a moment later.
func _later(from: Dictionary, look: String, element: String, damage: float, size: float, spot: Vector3, ignore: Node3D = null) -> void:
	var made: Dictionary = Gems._fresh_stats({"id": from.get("id", ""), "form": "area", "look": look, "element": element, "damage": damage, "blast": size,
			"knockback": 5.0, "depth": 1, "color": {"cold": Color(0.6, 0.88, 1.0), "fire": Color(1.0, 0.5, 0.12)}.get(element, Color(0.6, 0.95, 0.3))})
	get_tree().create_timer(0.06, false).timeout.connect(_cast_now.bind(made, spot, Vector3.FORWARD, ignore.get_instance_id() if ignore else 0, Net.map_seed))


func poison(enemy: Node3D, damage: float) -> void:
	if enemy.is_in_group("enemies"):
		_add_burn(enemy, damage * weakness(enemy, "poison") * (1.0 + Gear.total("poison") / 100.0), true)


func _add_burn(enemy: Node3D, damage: float, green: bool) -> void:
	var same := enemy.get_children().filter(func(child: Node) -> bool: return child is Burning and child.poison == green)
	if same.size() >= Tuning.poison_most:
		same.pick_random().damage += damage * 0.5
		return
	var fresh := Burning.new()
	fire_of(fresh, enemy, damage, green, same.is_empty())
	enemy.add_child(fresh)


func fire_of(burn: Node, enemy: Node3D, damage: float, green: bool, shown: bool) -> void:
	burn.enemy = enemy
	burn.damage = damage
	burn.poison = green
	burn.shown = shown


func is_poisoned(enemy: Node3D) -> bool:
	return enemy.get_children().any(func(child: Node) -> bool: return child is Burning and child.poison)


## A monster died not far from the own hero.
func died(enemy: Node3D) -> void:
	var plague: Array = enemy.get_meta("plague", [0.0, 0])
	if plague[1] > Time.get_ticks_msec():
		_later({"id": "gas"}, "plague", "", enemy.full_health() * plague[0], Tuning.support_plague_size, enemy.global_position)
	fire("kill", enemy.global_position, enemy, {})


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
			return stats.get("extra", {}).has(tag) or tag != "" and tag in [stats.get("id", ""), stats.get("form", ""), stats.get("element", ""), stats.get("role", ""), "minion" if stats.get("form", "") == "minion" else ""]):
		return false
	return _state(does.get("if", ""), enemy, stats) or (does.has("or") and _state(does.or, enemy, stats))


func _state(which: String, enemy: Node3D, _stats: Dictionary) -> bool:
	match which:
		"cold": return enemy.is_cold()
		"frozen": return enemy.is_frozen()
		"shocked": return enemy.ailments.is_shocked()
		"burning": return enemy.ailments.is_burning()
		"poisoned": return is_poisoned(enemy)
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
		return one not in ["", not_this] and Skills.fits_weapon(one) and Gems.SKILLS[one].form in ["shot", "area", "line", "chain", "ring", "comet", "rod"])
	if ids.is_empty():
		return
	var hero: Node3D = Net.local_hero
	var made: Dictionary = Gems.spell_stats(ids.pick_random())
	made.depth = 1
	var spot: Vector3 = hero.global_position
	if made.form in ["area", "comet", "rod"]:
		spot = hero.aim_spot(made.ahead if made.ahead > 0.0 else made.range)
	get_tree().create_timer(0.12, false).timeout.connect(_cast_now.bind(made, spot, hero.aim(), 0, Net.map_seed))


func _spread(does: Dictionary, spot: Vector3, from: Node3D) -> void:
	var hot: float = Gear.weapon_damage() * does.get("damage", 1.0) * (1.0 + Gear.total("spell") / 100.0) * Passives.damage_factor(true)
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
