extends Node
## The skill tree: which nodes exist, which ones the hero has, and what they give.
## One point for each hero level (60 at level 60). Taking and giving back is free.
##
## The tree is round: a middle for everybody, and one zone for each class around it.
## What stands in the zones is in tree_zones.gd.
## stats are added to those of the gear (see Gear.total). Nodes with a rule are asked for with has("id").

signal changed

const ZONES := preload("res://scripts/tree_zones.gd").ZONES
const LAYOUT := preload("res://scripts/tree_zones.gd").LAYOUT
const SAVE_FILE := "passives.cfg"
const OUT := 720.0      # the zones stand this far out, so ten of them have room
## Class zones clockwise, the first one points up. Only classes with nodes in ZONES work.
const CLASSES := [
	{"id": "mage", "name": "Sorceress", "weapon": "staff", "color": Color(0.45, 0.62, 1.0)},
	{"id": "summoner", "name": "Witch", "weapon": "sceptre", "color": Color(0.70, 0.45, 0.95)},
	{"id": "assassin", "name": "Shadow", "weapon": "dagger", "color": Color(0.45, 0.80, 0.50)},
	{"id": "warrior", "name": "Duelist", "weapon": "sword", "color": Color(0.95, 0.42, 0.35)},
	{"id": "hunter", "name": "Mercenary", "weapon": "crossbow", "color": Color(0.90, 0.62, 0.30)},
	{"id": "ranger", "name": "Ranger", "weapon": "bow", "color": Color(0.70, 0.85, 0.35)},
	{"id": "smith", "name": "Warrior", "weapon": "mace", "color": Color(0.90, 0.58, 0.36)},
	{"id": "huntress", "name": "Huntress", "weapon": "spear", "color": Color(0.35, 0.82, 0.76)},
	{"id": "monk", "name": "Monk", "weapon": "quarterstaff", "color": Color(1.0, 0.80, 0.35)},
	{"id": "druid", "name": "Druid", "weapon": "talisman", "color": Color(0.55, 0.80, 0.35)},
]
const TEXT := {
	"leech_part": "%s%% of the damage of your hits heals you",
	"spell": "%s%% more skill damage", "phys": "%s%% more physical damage", "fire": "%s%% more fire damage", "cold": "%s%% more cold damage", "shock": "%s%% more lightning damage",
	"all_damage": "%s%% more damage", "cast_speed": "%s%% faster skills", "attack_speed": "%s%% faster basic attacks", "mana": "+%s mana", "mana_percent": "%s%% more mana",
	"mana_regen": "+%s mana per second", "mana_cheap": "Spells cost %s%% less mana", "area": "%s%% bigger blasts",
	"ignite": "Ignite burns %s%% harder", "freeze": "Freeze lasts %s%% longer", "shocked": "Shock is %s%% stronger",
	"build_fire": "Ignites %s%% faster", "build_cold": "Freezes %s%% faster", "build_shock": "Shocks %s%% faster",
	"projectiles": "Fireball throws +%s", "chain": "Spark throws %s more sparks",
	"health": "+%s health", "health_percent": "%s%% more health", "health_regen": "+%s health per second",
	"move_speed": "%s%% faster walking", "roll": "Rolls %s%% farther", "potion": "Potions give %s%% more",
	"health_kill": "+%s health for each kill", "mana_kill": "+%s mana for each kill", "luck": "%s%% more loot", "gem_level": "All skills count %s levels higher",
	"crit": "+%s%% critical chance", "crit_damage": "Critical hits deal %s%% more", "poison": "Poison deals %s%% more",
	"poison_hit": "Every hit, also of minions, poisons for %s%% of its damage", "leech": "+%s health for each hit, also of minions",
	"guard": "%s%% less damage taken", "dodge": "+%s%% chance to avoid a hit", "frail": "%s%% less health",
	"reach": "Melee attacks reach %s%% farther", "shots": "All shots have +%s projectile", "ricochet": "Projectiles jump on to another monster (+%s)",
	"homing": "Projectiles curve towards monsters", "fork": "Projectiles split in two behind the first monster", "back": "Projectiles fly back to you and hit everything again",
	"again": "Area skills strike a second time for %s%% of the damage", "ready": "Movement and buff skills are ready %s%% sooner", "buff_time": "Buffs last %s%% longer",
	"minion_damage": "Minions deal %s%% more damage", "minion_speed": "Minions attack and run %s%% faster", "minion_life": "Minions stay %s%% longer",
	"minion_guard": "Minions take %s%% less damage", "minions": "+%s minions at the same time",
	"elite": "%s%% more damage to elites and bosses", "armour": "+%s armour",
}
## Groups of 4: three small nodes with the same stats, and a big one behind them. In a class zone the place is
## [sideways, distance from the middle], in the middle it is only an angle.
const MIDDLE := [
	{"id": "speed", "icon": "boot", "small": {"move_speed": 3}, "name": "Quick Feet", "big": {"move_speed": 8, "roll": 25},
			"rule": "Every 3rd roll makes your movement skill ready again.", "does": {"on": "roll", "nth": 3, "do": "ready"}},
	{"id": "potion", "icon": "flask", "small": {"potion": 12}, "name": "Alchemist", "big": {"potion": 25},
			"rule": "Drinking a potion gives 25% more damage for 6 seconds."},
	{"id": "life", "icon": "heart", "small": {"health": 16}, "name": "Hardy", "big": {"health_percent": 12, "health_regen": 3},
			"rule": "When you are hit, sharp thorns fly out in all directions.",
			"does": {"on": "hurt", "pause": 1.0, "do": "cast", "form": "shot", "look": "bone", "big": 0.5, "projectiles": 8, "around": true, "damage": 0.9, "range": 6.0}},
	{"id": "hunter", "icon": "skull", "small": {"elite": 8}, "name": "Giant Slayer", "big": {"elite": 15},
			"rule": "Every 6th hit on an elite or a boss calls a comet on it.",
			"does": {"on": "hit", "if": "elite", "nth": 6, "pause": 0.5, "do": "cast", "skill": "comet", "form": "comet", "element": "cold", "damage": 2.0, "blast": 2.0, "fall": 0.7}},
	{"id": "luck", "icon": "coin", "small": {"health_kill": 3, "mana_kill": 2}, "name": "Treasure Hunter", "big": {"luck": 25},
			"rule": "Gems fly to you by themselves, like shards do."},
	{"id": "phantom", "icon": "roll", "small": {"all_damage": 5}, "name": "Phantom Step", "big": {"all_damage": 6},
			"rule": "Your first attack after a roll deals 70% more damage."},
]
var nodes := {}          # id -> {at, kind, name, icon, stats, rule, links, zone, locked}
var taken := {}          # id -> true, without the start
var _sums := {}
var rules: Array = []    # [id, does] of all taken nodes that make one skill call another
# What some rules remember for a moment:
var rolled_at := -10000
var drank_at := -10000
var _casts := 0


func _ready() -> void:
	_build()
	load_character()


# --- Building the tree ---

func _build() -> void:
	for i in CLASSES.size():
		var turn := TAU * i / CLASSES.size()
		_node("ring%d" % i, Vector2(0, -330).rotated(turn), "small", "", "heart" if i % 2 == 0 else "star",
				{"health": 12} if i % 2 == 0 else {"all_damage": 4})
	_node("second", Vector2.ZERO, "key", "Second Life", "heart", {},
			"A deadly hit leaves you with half of your health instead. Once every 60 seconds.")
	for i in MIDDLE.size():
		var group: Dictionary = MIDDLE[i]
		var turn := TAU * (i + 0.5) / MIDDLE.size()
		_group(group, Vector2(0, -195).rotated(turn), Vector2(0, 1).rotated(turn), "", false)
		# The two closest places of the ring.
		var spot := (i + 0.5) / MIDDLE.size() * CLASSES.size()
		_link(group.id + "1", "ring%d" % (int(floorf(spot)) % CLASSES.size()))
		_link(group.id + "1", "ring%d" % (int(floorf(spot) + 1.0) % CLASSES.size()))
		_link(group.id, "second")
	for i in CLASSES.size():
		_build_zone(i)


func _build_zone(i: int) -> void:
	var zone: String = CLASSES[i].id
	var turn := TAU * i / CLASSES.size()
	var plan: Dictionary = ZONES[zone]
	var pre := "" if zone == "mage" else zone + "_"
	var place := func(at: Array) -> Vector2: return Vector2(at[0], -at[1] - OUT).rotated(turn)
	_node(start_of(zone), place.call([0, 430]), "start", CLASSES[i].name, CLASSES[i].weapon, {}, "", zone)
	_link(start_of(zone), "ring%d" % i)
	for id: String in plan.path:
		_node(pre + id, place.call(LAYOUT.path[id][0]), "small", "", plan.path[id][0], plan.path[id][1], "", zone)
		var from: String = LAYOUT.path[id][1]
		_link(pre + id, start_of(zone) if from == "start" else pre + from)
	for id: String in plan.groups:
		var one: Array = plan.groups[id]
		_group({"id": id, "icon": one[0], "small": one[1], "name": one[2], "big": one[3], "rule": one[4] if one.size() > 4 else "", "does": one[5] if one.size() > 5 else {}},
				place.call(LAYOUT.groups[id][0]), Vector2(0, -1).rotated(turn), zone, false, pre)
		_link(pre + id + "1", pre + LAYOUT.groups[id][1])
	for id: String in plan["keys"]:
		var one: Array = plan["keys"][id]
		_node(pre + id, place.call(LAYOUT["keys"][id][0]), "key", one[1], one[0], one[3] if one.size() > 3 else {}, one[2], zone)
		nodes[pre + id].does = one[4] if one.size() > 4 else {}
		_link(pre + id, pre + LAYOUT["keys"][id][1])


## Three small nodes and a big one, as a diamond. The big one has the id of the group.
func _group(group: Dictionary, middle: Vector2, way: Vector2, zone: String, locked: bool, pre := "") -> void:
	var id: String = pre + group.id
	var side := way.orthogonal() * 52.0
	_node(id + "1", middle - way * 62.0, "small", "", group.icon, group.small, "", zone, locked)
	_node(id + "2", middle + side, "small", "", group.icon, group.small, "", zone, locked)
	_node(id + "3", middle - side, "small", "", group.icon, group.small, "", zone, locked)
	_node(id, middle + way * 66.0, "big", group.name, group.icon, group.big, group.get("rule", ""), zone, locked)
	nodes[id].does = group.get("does", {})
	for link: Array in [["1", "2"], ["1", "3"], ["2", ""], ["3", ""]]:
		_link(id + link[0], id + link[1])


func _node(id: String, at: Vector2, kind: String, title: String, icon: String, stats: Dictionary, rule := "", zone := "", locked := false) -> void:
	nodes[id] = {"at": at, "kind": kind, "name": title, "icon": icon, "stats": stats, "rule": rule, "zone": zone, "locked": locked, "links": [], "does": {}}


func _link(a: String, b: String) -> void:
	nodes[a].links.append(b)
	nodes[b].links.append(a)


# --- Points ---

func start_of(zone: String) -> String:
	return "start_" + zone


func my_start() -> String:
	return start_of(Save.info()["class"])


func owns(id: String) -> bool:
	return taken.has(id) or id == my_start()


func points_left() -> int:
	return Progress.level - taken.size()


## Through the start of another class you can travel into its zone, when it has one.
func can_walk(id: String) -> bool:
	return not nodes[id].locked and (nodes[id].kind != "start" or id == my_start() or ZONES.has(nodes[id].zone))


## The nodes to take to reach one, the closest way. Empty when it cannot be reached.
func way_to(goal: String) -> Array[String]:
	var way: Array[String] = []
	if owns(goal) or not can_walk(goal):
		return way
	var came := {}
	var open: Array[String] = [my_start()]
	open.append_array(taken.keys())
	for id in open:
		came[id] = ""
	while not open.is_empty():
		var id: String = open.pop_front()
		if id == goal:
			while not owns(id):
				way.push_front(id)
				id = came[id]
			return way
		for next: String in nodes[id].links:
			if not came.has(next) and can_walk(next):
				came[next] = id
				open.append(next)
	return way


func take(goal: String) -> bool:
	var way := way_to(goal)
	if way.is_empty() or way.size() > points_left():
		return false
	for id in way:
		taken[id] = true
	_save()
	return true


## This node and all nodes that would hang in the air without it.
func falls_with(id: String) -> Array[String]:
	var falls: Array[String] = []
	if not taken.has(id):
		return falls
	var safe := {my_start(): true}
	var open: Array[String] = [my_start()]
	while not open.is_empty():
		for next: String in nodes[open.pop_front()].links:
			if taken.has(next) and next != id and not safe.has(next):
				safe[next] = true
				open.append(next)
	for other: String in taken:
		if not safe.has(other):
			falls.append(other)
	return falls


func give_back(id: String) -> bool:
	var falls := falls_with(id)
	for other in falls:
		taken.erase(other)
	if not falls.is_empty():
		_save()
	return not falls.is_empty()


func start_over() -> void:
	taken = {}
	_save()


func load_character() -> void:
	taken = {}
	_casts = 0
	var file := ConfigFile.new()
	if Save.fetch(file, Save.path(SAVE_FILE)) == OK:
		for id: String in file.get_value("tree", "taken", []):
			if nodes.has(id) and can_walk(id):
				taken[id] = true
	# The tree may have changed since the last time: drop what hangs in the air or is too much.
	if not taken.is_empty():
		var kept := {}
		var open: Array[String] = [my_start()]
		while not open.is_empty():
			for next: String in nodes[open.pop_front()].links:
				if taken.has(next) and not kept.has(next) and kept.size() < Progress.level:
					kept[next] = true
					open.append(next)
		taken = kept
	_add_up()


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("tree", "taken", taken.keys())
	Save.store(file, Save.path(SAVE_FILE))
	_add_up()


func _add_up() -> void:
	_sums = {}
	rules = []
	for id: String in taken:
		if not nodes[id].does.is_empty():
			rules.append([id, nodes[id].does])
		for stat: String in nodes[id].stats:
			_sums[stat] = _sums.get(stat, 0.0) + nodes[id].stats[stat]
	changed.emit()


# --- What it gives ---

func total(stat: String) -> float:
	return _sums.get(stat, 0.0) + Progress.star_total(stat)


func sums() -> Dictionary:
	return _sums


## Has the hero a node with a special rule?
func has(id: String) -> bool:
	return taken.has(id) or Gear.grants(id)


func stat_text(stat: String, value: float) -> String:
	if stat == "projectiles":
		return "Fireball throws %d more fireball%s" % [value, "" if value == 1 else "s"]
	if stat in ["homing", "fork", "back"]:   # they work or they do not, without a number
		return TEXT[stat]
	if stat == "gem_level" and value == 1:
		return "All skills count 1 level higher"
	if value < 0.0:
		return TEXT[stat].replace("more", "less").replace("faster", "slower").replace("+%s", "-%s") % String.num(-value, 1).trim_suffix(".0")
	return TEXT[stat] % String.num(value, 1).trim_suffix(".0")


## Everything that multiplies the damage of an attack right now.
func damage_factor(is_spell: bool, element := "") -> float:
	var factor := 1.0 + (total("all_damage") + Gear.power_total("all_damage")) / 100.0
	factor *= 1.0 + Skills.buff_total("all_damage") / 100.0
	var hero: Node3D = Net.local_hero
	if has("warrior_living") and is_instance_valid(hero):
		factor *= 1.0 + 0.6 * (1.0 - clampf(hero.health / hero.max_health(), 0.0, 1.0))
	if has("hunter_glass") and is_instance_valid(hero) and hero.velocity.length() < 0.5:
		factor *= 1.45
	if has("glass") and is_spell:
		factor *= 1.0 + Tuning.tree_glass_damage
	if has("potion") and _since(drank_at) < Tuning.tree_potion_time:
		factor *= 1.0 + Tuning.tree_potion_damage
	if has("phantom") and _since(rolled_at) < Tuning.tree_phantom_time:
		factor *= 1.0 + Tuning.tree_phantom_damage
	if has("dance") and element != "":
		factor *= 1.0 + Tuning.tree_dance_damage * (Gems.elements_used(element) - 1)
	return factor


func _since(moment: int) -> float:
	return (Time.get_ticks_msec() - moment) / 1000.0


## An attack was made: the bonus after a roll is used up.
func attacked() -> void:
	rolled_at = -10000


## True for every 4th spell with Twin Cast.
func casts_twice() -> bool:
	if not has("quick"):
		return false
	_casts += 1
	return _casts % Tuning.tree_twin_every == 0


## How strong the ailment of this element is, compared to normal.
func ailment_strength(element: String) -> float:
	return 1.0 + total({"fire": "ignite", "cold": "freeze", "shock": "shocked"}.get(element, "")) / 100.0
