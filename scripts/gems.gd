extends Node
## The bag, the socketed skill gems, and the rules for cutting and socketing.
## Works like Path of Exile 2: raw gems drop, you choose what to cut them into,
## then you socket them. Everything here is saved between games.
##
## An item is a Dictionary: kind, id, level, count. An empty bag slot is {}.
## Kinds: raw_skill, raw_support, skill, support.
## A socketed skill is {id, level, supports: ["", "", ""]}, an empty slot is {}.

signal changed
signal message(text: String)

const SAVE_PATH := "user://gems.cfg"
const BAG_SIZE := 40
const SKILL_SLOTS := 5
const SUPPORT_SOCKETS := 3
const MAX_LEVEL := 20

const SKILLS := {
	"fireball": {"name": "Fireball", "color": Color(1.0, 0.5, 0.12)},
}
const SUPPORTS := {
	"multi": {"name": "More Projectiles", "color": Color(0.35, 0.8, 0.35)},
	"haste": {"name": "Faster Casting", "color": Color(0.35, 0.6, 1.0)},
	"damage": {"name": "More Damage", "color": Color(0.95, 0.3, 0.3)},
	"blast": {"name": "Bigger Explosion", "color": Color(1.0, 0.75, 0.2)},
	"pierce": {"name": "Pierce", "color": Color(0.3, 0.85, 0.75)},
	"homing": {"name": "Homing", "color": Color(0.75, 0.45, 1.0)},
}

var bag: Array = []
var skill_slots: Array = []


func _ready() -> void:
	bag.resize(BAG_SIZE)
	bag.fill({})
	skill_slots.resize(SKILL_SLOTS)
	skill_slots.fill({})
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) == OK:
		var old_bag: Array = file.get_value("gems", "bag", [])
		var old_slots: Array = file.get_value("gems", "skill_slots", [])
		for i in mini(old_bag.size(), BAG_SIZE):
			bag[i] = old_bag[i]
		for i in mini(old_slots.size(), SKILL_SLOTS):
			skill_slots[i] = old_slots[i]


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("gems", "bag", bag)
	file.set_value("gems", "skill_slots", skill_slots)
	file.save(SAVE_PATH)
	changed.emit()


# --- Names and descriptions ---

func item_name(item: Dictionary) -> String:
	match item.kind:
		"raw_skill": return "Raw Skill Gem (level %d)" % item.level
		"raw_support": return "Raw Support Gem"
		"skill": return "%s (level %d)" % [SKILLS[item.id].name, item.level]
	return SUPPORTS[item.id].name


func item_text(item: Dictionary) -> String:
	match item.kind:
		"raw_skill": return "Click to cut it into a spell, or to raise the level of a spell you have."
		"raw_support": return "Click to cut it into a support of your choice."
		"skill": return "Click to socket it."
	return support_text(item.id) + " Click to socket it."


func item_color(item: Dictionary) -> Color:
	match item.kind:
		"raw_skill": return Color(0.55, 0.8, 0.95)
		"raw_support": return Color(0.8, 0.8, 0.8)
		"skill": return SKILLS[item.id].color
	return SUPPORTS[item.id].color


func support_text(id: String) -> String:
	var text := ""
	match id:
		"multi": text = "%d extra projectiles, each deals %d%% less damage." % [
				Tuning.support_extra_projectiles, roundi((1.0 - Tuning.support_multi_damage) * 100)]
		"haste": text = "Casts %d%% faster." % roundi((Tuning.support_cast_speed - 1.0) * 100)
		"damage": text = "Deals %d%% more damage." % roundi((Tuning.support_more_damage - 1.0) * 100)
		"blast": text = "The explosion is %d%% wider." % roundi((Tuning.support_blast_size - 1.0) * 100)
		"pierce": text = "Flies on through %d groups of monsters." % Tuning.support_pierce
		"homing": text = "Curves towards monsters."
	var extra_cost := roundi((Tuning.support_mana_cost[id] - 1.0) * 100)
	return text + (" Costs %d%% more mana." % extra_cost if extra_cost > 0 else "")


# --- Bag ---

func find_same(item: Dictionary) -> int:
	for i in bag.size():
		var other: Dictionary = bag[i]
		if not other.is_empty() and other.kind == item.kind and other.id == item.id and other.level == item.level:
			return i
	return -1


func has_room(item: Dictionary) -> bool:
	return find_same(item) >= 0 or bag.has({})


## Same gems share one slot. Returns false when the bag is full.
func add_item(item: Dictionary) -> bool:
	var spot := find_same(item)
	if spot >= 0:
		bag[spot].count += 1
	else:
		spot = bag.find({})
		if spot < 0:
			return false
		bag[spot] = {"kind": item.kind, "id": item.id, "level": item.level, "count": 1}
	_save()
	return true


func _take_one(slot: int) -> void:
	bag[slot].count -= 1
	if bag[slot].count <= 0:
		bag[slot] = {}


# --- Cutting raw gems ---

func socketed_skill(id: String) -> Dictionary:
	for skill: Dictionary in skill_slots:
		if not skill.is_empty() and skill.id == id:
			return skill
	return {}


## Cuts a raw skill gem. It raises the socketed spell if there is one, else makes a new gem.
func cut_skill(bag_slot: int, id: String) -> void:
	var level: int = bag[bag_slot].level
	var owned := socketed_skill(id)
	if not owned.is_empty() and owned.level >= level:
		return
	_take_one(bag_slot)
	if owned.is_empty():
		add_item({"kind": "skill", "id": id, "level": level})
	else:
		owned.level = level
		_save()


func cut_support(bag_slot: int, id: String) -> void:
	var gem := {"kind": "support", "id": id, "level": 1}
	if bag[bag_slot].count > 1 and not has_room(gem):
		message.emit("Your bag is full")
		return
	_take_one(bag_slot)
	add_item(gem)


# --- Sockets ---

func socket_from_bag(bag_slot: int) -> void:
	var item: Dictionary = bag[bag_slot]
	if item.kind == "skill":
		_socket_skill(bag_slot, item)
	elif item.kind == "support":
		_socket_support(bag_slot, item)


func _socket_skill(bag_slot: int, item: Dictionary) -> void:
	var owned := socketed_skill(item.id)
	if not owned.is_empty():
		# Swap the gem, keep its supports.
		var old := {"kind": "skill", "id": owned.id, "level": owned.level}
		owned.level = item.level
		_take_one(bag_slot)
		add_item(old)
		return
	var free := skill_slots.find({})
	if free < 0:
		message.emit("All skill slots are used")
		return
	skill_slots[free] = {"id": item.id, "level": item.level, "supports": ["", "", ""]}
	_take_one(bag_slot)
	_save()


## Goes into the first spell with a free socket. A spell cannot hold the same support twice.
func _socket_support(bag_slot: int, item: Dictionary) -> void:
	var any_skill := false
	var same := false
	for skill: Dictionary in skill_slots:
		if skill.is_empty():
			continue
		any_skill = true
		if skill.supports.has(item.id):
			same = true
			continue
		var free: int = skill.supports.find("")
		if free >= 0:
			skill.supports[free] = item.id
			_take_one(bag_slot)
			_save()
			return
	if not any_skill:
		message.emit("Socket a spell first")
	elif same:
		message.emit("This spell already has that support")
	else:
		message.emit("All 3 sockets are used. Click a support to take it out")


func unsocket_support(skill_slot: int, socket: int) -> void:
	var skill: Dictionary = skill_slots[skill_slot]
	var gem := {"kind": "support", "id": skill.supports[socket], "level": 1}
	if not has_room(gem):
		message.emit("Your bag is full")
		return
	skill.supports[socket] = ""
	add_item(gem)


## Takes a spell out. Its supports go back to the bag too.
func unsocket_skill(skill_slot: int) -> void:
	var skill: Dictionary = skill_slots[skill_slot]
	var gems := [{"kind": "skill", "id": skill.id, "level": skill.level}]
	for id: String in skill.supports:
		if id != "":
			gems.append({"kind": "support", "id": id, "level": 1})
	if bag.count({}) < gems.size():
		message.emit("Your bag is full")
		return
	skill_slots[skill_slot] = {}
	for gem: Dictionary in gems:
		add_item(gem)


# --- What the spell does with its level and supports ---

func fireball_stats() -> Dictionary:
	var stats := {
		"damage": Tuning.fireball_damage, "mana": Tuning.fireball_mana, "time": Tuning.fireball_time,
		"blast": Tuning.fireball_blast, "projectiles": 1, "pierce": 0, "homing": false,
		"chased": [],   # shared by all balls of one cast
	}
	var gem := socketed_skill("fireball")
	if gem.is_empty():
		return stats
	stats.damage *= 1.0 + Tuning.damage_per_gem_level * (gem.level - 1)
	for id: String in gem.supports:
		if id == "":
			continue
		stats.mana *= Tuning.support_mana_cost[id]
		match id:
			"multi":
				stats.projectiles += Tuning.support_extra_projectiles
				stats.damage *= Tuning.support_multi_damage
			"haste": stats.time /= Tuning.support_cast_speed
			"damage": stats.damage *= Tuning.support_more_damage
			"blast": stats.blast *= Tuning.support_blast_size
			"pierce": stats.pierce += Tuning.support_pierce
			"homing": stats.homing = true
	return stats


# --- Drops ---

## Which gem a dead monster leaves, {} = nothing. The very first one is always a skill gem.
func roll_drop() -> Dictionary:
	if _has_no_spell() and get_tree().get_nodes_in_group("loot").is_empty():
		return {"kind": "raw_skill", "id": "", "level": 1}
	var roll := randf()
	if roll < Tuning.drop_support_gem:
		return {"kind": "raw_support", "id": "", "level": 1}
	if roll < Tuning.drop_support_gem + Tuning.drop_skill_gem:
		var level := 1
		while level < MAX_LEVEL and randf() < Tuning.drop_level_up_chance:
			level += 1
		return {"kind": "raw_skill", "id": "", "level": level}
	return {}


func _has_no_spell() -> bool:
	for skill: Dictionary in skill_slots:
		if not skill.is_empty():
			return false
	for item: Dictionary in bag:
		if not item.is_empty() and item.kind in ["skill", "raw_skill"]:
			return false
	return true
