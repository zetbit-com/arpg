extends Node
## The skill tree: which nodes exist, which ones the hero has, and what they give.
## One point for each hero level (60 at level 60). Taking and giving back is free.
##
## The tree is round: a middle for everybody, and one zone for each class around it.
## So far only the zone of the Mage works, the others are shown but locked.
## stats are added to those of the gear (see Gear.total). Nodes with a rule are asked for with has("id").

signal changed

const SAVE_FILE := "passives.cfg"
## Class zones clockwise, the first one points up. Only classes with nodes in ZONES work.
const CLASSES := [
	{"id": "mage", "name": "Mage", "weapon": "staff", "color": Color(0.45, 0.62, 1.0)},
	{"id": "summoner", "name": "Summoner", "weapon": "sceptre", "color": Color(0.70, 0.45, 0.95)},
	{"id": "assassin", "name": "Assassin", "weapon": "dagger", "color": Color(0.45, 0.80, 0.50)},
	{"id": "warrior", "name": "Warrior", "weapon": "sword", "color": Color(0.95, 0.42, 0.35)},
	{"id": "hunter", "name": "Hunter", "weapon": "crossbow", "color": Color(0.90, 0.62, 0.30)},
	{"id": "ranger", "name": "Ranger", "weapon": "bow", "color": Color(0.70, 0.85, 0.35)},
]
const TEXT := {
	"spell": "%s%% more spell damage", "fire": "%s%% more fire damage", "cold": "%s%% more cold damage", "shock": "%s%% more lightning damage",
	"all_damage": "%s%% more damage", "cast_speed": "%s%% faster casting", "mana": "+%s mana", "mana_percent": "%s%% more mana",
	"mana_regen": "+%s mana per second", "mana_cheap": "Spells cost %s%% less mana", "area": "%s%% bigger blasts",
	"ignite": "Ignite burns %s%% harder", "freeze": "Freeze lasts %s%% longer", "shocked": "Shock is %s%% stronger",
	"build_fire": "Ignites %s%% faster", "build_cold": "Freezes %s%% faster", "build_shock": "Shocks %s%% faster",
	"projectiles": "Fireball throws +%s", "chain": "Chain Lightning reaches %s more monsters",
	"health": "+%s health", "health_percent": "%s%% more health", "health_regen": "+%s health per second",
	"move_speed": "%s%% faster walking", "roll": "Rolls %s%% farther", "potion": "Potions give %s%% more",
	"health_kill": "+%s health for each kill", "mana_kill": "+%s mana for each kill", "luck": "%s%% more loot",
	"elite": "%s%% more damage to elites and bosses", "armour": "+%s armour",
}
## Groups of 4: three small nodes with the same stats, and a big one behind them. In a class zone the place is
## [sideways, distance from the middle], in the middle it is only an angle.
const MIDDLE := [
	{"id": "speed", "icon": "boot", "small": {"move_speed": 3}, "name": "Quick Feet", "big": {"move_speed": 8, "roll": 25}},
	{"id": "potion", "icon": "flask", "small": {"potion": 12}, "name": "Alchemist", "big": {"potion": 25},
			"rule": "Drinking a potion gives 25% more damage for 6 seconds."},
	{"id": "life", "icon": "heart", "small": {"health": 16}, "name": "Hardy", "big": {"health_percent": 14, "health_regen": 4}},
	{"id": "hunter", "icon": "skull", "small": {"elite": 8}, "name": "Giant Slayer", "big": {"elite": 25}},
	{"id": "luck", "icon": "coin", "small": {"health_kill": 3, "mana_kill": 2}, "name": "Treasure Hunter", "big": {"luck": 25},
			"rule": "Shards fly to you by themselves."},
	{"id": "phantom", "icon": "roll", "small": {"all_damage": 5}, "name": "Phantom Step", "big": {"all_damage": 6},
			"rule": "Your first attack after a roll deals 70% more damage."},
]
const ZONES := {
	"mage": {
		"path": {
			"m1": {"at": [-115, 525], "from": ["start"], "icon": "star", "stats": {"spell": 8}},
			"m2": {"at": [0, 545], "from": ["start"], "icon": "drop", "stats": {"mana": 15, "mana_regen": 1}},
			"m3": {"at": [115, 525], "from": ["start"], "icon": "clock", "stats": {"cast_speed": 4}},
			"h1": {"at": [0, 640], "from": ["m2"], "icon": "star", "stats": {"spell": 8}},
			"h2": {"at": [0, 760], "from": ["h1"], "icon": "bolt", "stats": {"shock": 10}},
		},
		"groups": [
			{"id": "embers", "at": [-290, 690], "from": "m1", "icon": "flame", "small": {"fire": 10},
					"name": "Pyromancer", "big": {"fire": 25, "build_fire": 40}},
			{"id": "searing", "at": [-405, 900], "from": "embers", "icon": "flame", "small": {"ignite": 20, "fire": 5},
					"name": "Split Flame", "big": {"fire": 10, "projectiles": 1}},
			{"id": "chill", "at": [290, 690], "from": "m3", "icon": "flake", "small": {"cold": 10},
					"name": "Winter's Touch", "big": {"cold": 25, "build_cold": 40}},
			{"id": "deep", "at": [405, 900], "from": "chill", "icon": "flake", "small": {"freeze": 12, "cold": 6},
					"name": "Falling Sky", "big": {"cold": 10}, "rule": "Comet falls twice as fast and its blast is 25% bigger."},
			{"id": "might", "at": [-115, 765], "from": "h1", "icon": "star", "small": {"spell": 9},
					"name": "Arcane Might", "big": {"spell": 28}},
			{"id": "well", "at": [115, 765], "from": "h1", "icon": "drop", "small": {"mana": 18, "mana_regen": 1},
					"name": "Flowing Mind", "big": {"mana_percent": 20, "mana_cheap": 15}},
			{"id": "quick", "at": [-195, 975], "from": "might", "icon": "clock", "small": {"cast_speed": 5},
					"name": "Twin Cast", "big": {"cast_speed": 6}, "rule": "Every 4th spell is cast a second time for free."},
			{"id": "wide", "at": [195, 975], "from": "well", "icon": "ring", "small": {"area": 6, "spell": 4},
					"name": "Wide Magic", "big": {"area": 20, "spell": 10}},
			{"id": "storm", "at": [0, 930], "from": "h2", "icon": "bolt", "small": {"shock": 10},
					"name": "Stormcaller", "big": {"shock": 25, "build_shock": 40}},
			{"id": "far", "at": [0, 1150], "from": "storm", "icon": "bolt", "small": {"shocked": 14, "shock": 6},
					"name": "Far Storm", "big": {"shock": 10, "chain": 2}},
			{"id": "cruel", "at": [-350, 1235], "from": "quick", "icon": "skull", "small": {"ignite": 10, "freeze": 8, "shocked": 8},
					"name": "Cruel Elements", "big": {"build_fire": 25, "build_cold": 25, "build_shock": 25, "spell": 12}},
			{"id": "dance", "at": [350, 1235], "from": "wide", "icon": "star", "small": {"fire": 6, "cold": 6, "shock": 6},
					"name": "Elemental Dance", "big": {"cast_speed": 6}, "rule": "14% more damage for each other element you used in the last 8 seconds."},
		],
		"keys": [
			{"id": "wildfire", "at": [-500, 1100], "from": "searing", "icon": "flame", "name": "Wildfire",
					"rule": "When a burning monster dies, the fire jumps to all monsters close to it."},
			{"id": "shatter", "at": [500, 1100], "from": "deep", "icon": "flake", "name": "Shatter",
					"rule": "Frozen monsters burst when they die, and hurt monsters around them for 25% of their full health."},
			{"id": "living", "at": [0, 1340], "from": "far", "icon": "bolt", "name": "Living Storm",
					"rule": "Hitting a shocked monster sends a spark to another one close by, for 40% of the damage."},
			{"id": "glass", "at": [-180, 1170], "from": "quick", "icon": "star", "name": "Glass Soul",
					"rule": "40% more spell damage on top of everything.\nBut you have 35% less health."},
			{"id": "skin", "at": [180, 1170], "from": "wide", "icon": "drop", "name": "Mana Skin",
					"rule": "40% of the damage you take is paid with mana, as long as you have some."},
		],
	},
}

var nodes := {}          # id -> {at, kind, name, icon, stats, rule, links, zone, locked}
var taken := {}          # id -> true, without the start
var _sums := {}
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
		_link(group.id + "1", "ring%d" % i)
		_link(group.id + "1", "ring%d" % ((i + 1) % CLASSES.size()))
		_link(group.id, "second")
	for i in CLASSES.size():
		_build_zone(i)


## Classes that do not exist yet get the shape of the Mage, but locked.
func _build_zone(i: int) -> void:
	var zone: String = CLASSES[i].id
	var turn := TAU * i / CLASSES.size()
	var locked := not ZONES.has(zone)
	var plan: Dictionary = ZONES[zone if not locked else "mage"]
	var pre := "" if zone == "mage" else zone + "_"
	var place := func(at: Array) -> Vector2: return Vector2(at[0], -at[1]).rotated(turn)
	_node(start_of(zone), place.call([0, 430]), "start", CLASSES[i].name, CLASSES[i].weapon, {}, "", zone)
	_link(start_of(zone), "ring%d" % i)
	for id: String in plan.path:
		var step: Dictionary = plan.path[id]
		_node(pre + id, place.call(step.at), "small", "", step.icon, step.stats, "", zone, locked)
		for from: String in step.from:
			_link(pre + id, start_of(zone) if from == "start" else pre + from)
	for group: Dictionary in plan.groups:
		_group(group, place.call(group.at), Vector2(0, -1).rotated(turn), zone, locked, pre)
		_link(pre + group.id + "1", pre + group.from)
	for key: Dictionary in plan["keys"]:
		_node(pre + key.id, place.call(key.at), "key", key.name, key.icon, {}, key.rule, zone, locked)
		_link(pre + key.id, pre + key.from)


## Three small nodes and a big one, as a diamond. The big one has the id of the group.
func _group(group: Dictionary, middle: Vector2, way: Vector2, zone: String, locked: bool, pre := "") -> void:
	var id: String = pre + group.id
	var side := way.orthogonal() * 52.0
	_node(id + "1", middle - way * 62.0, "small", "", group.icon, group.small, "", zone, locked)
	_node(id + "2", middle + side, "small", "", group.icon, group.small, "", zone, locked)
	_node(id + "3", middle - side, "small", "", group.icon, group.small, "", zone, locked)
	_node(id, middle + way * 66.0, "big", group.name, group.icon, group.big, group.get("rule", ""), zone, locked)
	for link: Array in [["1", "2"], ["1", "3"], ["2", ""], ["3", ""]]:
		_link(id + link[0], id + link[1])


func _node(id: String, at: Vector2, kind: String, title: String, icon: String, stats: Dictionary, rule := "", zone := "", locked := false) -> void:
	nodes[id] = {"at": at, "kind": kind, "name": title, "icon": icon, "stats": stats, "rule": rule, "zone": zone, "locked": locked, "links": []}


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
	if file.load(Save.path(SAVE_FILE)) == OK:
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
	file.save(Save.path(SAVE_FILE))
	_add_up()


func _add_up() -> void:
	_sums = {}
	for id: String in taken:
		for stat: String in nodes[id].stats:
			_sums[stat] = _sums.get(stat, 0.0) + nodes[id].stats[stat]
	changed.emit()


# --- What it gives ---

func total(stat: String) -> float:
	return _sums.get(stat, 0.0)


func sums() -> Dictionary:
	return _sums


## Has the hero a node with a special rule?
func has(id: String) -> bool:
	return taken.has(id)


func stat_text(stat: String, value: float) -> String:
	if stat == "projectiles":
		return "Fireball throws %d more fireball%s" % [value, "" if value == 1 else "s"]
	return TEXT[stat] % String.num(value, 1).trim_suffix(".0")


## Everything that multiplies the damage of an attack right now.
func damage_factor(is_spell: bool, element := "") -> float:
	var factor := 1.0 + total("all_damage") / 100.0
	if not is_spell and Gear.weapon_type() == "sword":
		factor *= 1.0 + Tuning.sword_bonus_per_level * (Progress.level - 1)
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
