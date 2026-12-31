extends Node
## The bag, the socketed skill gems, and the rules for cutting and socketing.
## Works like Path of Exile 2: raw gems drop, you choose what to cut them into,
## then you socket them. Everything here is saved between games.
##
## An item is a Dictionary: kind, id, level, count. An empty bag slot is {}.
## Kinds: raw_skill, raw_support, skill, support, and gear (see gear.gd).
## A socketed skill is {id, level, supports: ["", "", ""]}, an empty slot is {}.

signal changed
signal message(text: String)

const SAVE_FILE := "gems.cfg"
const BAG_SIZE := 40
const SKILL_SLOTS := 5
const SUPPORT_SOCKETS := 3
const MAX_LEVEL := 20

const SKILLS := {
	"fireball": {"name": "Fireball", "color": Color(1.0, 0.5, 0.12), "weapon": "staff",
			"supports": ["multi", "haste", "damage", "blast", "pierce", "homing", "echo"]},
	"frost": {"name": "Frost Ring", "color": Color(0.4, 0.8, 1.0), "weapon": "staff",
			"supports": ["haste", "damage", "blast", "echo"]},
	"lightning": {"name": "Leaping Lightning", "color": Color(0.6, 0.6, 1.0), "weapon": "staff",
			"supports": ["haste", "damage", "echo", "leap"]},
}
const SUPPORTS := {
	"multi": {"name": "More Projectiles", "color": Color(0.35, 0.8, 0.35)},
	"haste": {"name": "Faster Casting", "color": Color(0.35, 0.6, 1.0)},
	"damage": {"name": "More Damage", "color": Color(0.95, 0.3, 0.3)},
	"blast": {"name": "Bigger Blast", "color": Color(1.0, 0.75, 0.2)},
	"pierce": {"name": "Pierce", "color": Color(0.3, 0.85, 0.75)},
	"homing": {"name": "Homing", "color": Color(0.75, 0.45, 1.0)},
	"echo": {"name": "Echo", "color": Color(0.95, 0.55, 0.8)},
	"leap": {"name": "More Leaps", "color": Color(0.7, 0.8, 0.25)},
}

var bag: Array = []
var skill_slots: Array = []
var shards := 0   # the crafting currency
var title_shown := false
var gem_dropped := false   # in this map
var chosen := 0   # supports from the bag go into the spell in this slot


func _ready() -> void:
	load_character()


func load_character() -> void:
	shards = 0
	chosen = 0
	bag.resize(BAG_SIZE)
	bag.fill({})
	skill_slots.resize(SKILL_SLOTS)
	skill_slots.fill({})
	var file := ConfigFile.new()
	if file.load(Save.path(SAVE_FILE)) == OK:
		# Shards from before one shard was one roll are worth less now.
		shards = file.get_value("gems", "craft_shards", ceili(file.get_value("gems", "shards", 0) / 6.0))
		var old_bag: Array = file.get_value("gems", "bag", [])
		var old_slots: Array = file.get_value("gems", "skill_slots", [])
		for i in mini(old_bag.size(), BAG_SIZE):
			bag[i] = old_bag[i]
			if bag[i].get("kind", "") == "gear":
				Gear.update_old(bag[i])
		for i in mini(old_slots.size(), SKILL_SLOTS):
			skill_slots[i] = old_slots[i]
	_choose_any()
	changed.emit()


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("gems", "bag", bag)
	file.set_value("gems", "craft_shards", shards)
	file.set_value("gems", "skill_slots", skill_slots)
	file.save(Save.path(SAVE_FILE))
	changed.emit()


# --- Names and descriptions ---

func item_name(item: Dictionary) -> String:
	match item.kind:
		"gear": return item.name
		"shards": return "%d Shards" % item.count if item.count > 1 else "1 Shard"
		"raw_skill": return "Raw Skill Gem (level %d)" % item.level
		"raw_support": return "Raw Support Gem"
		"skill": return "%s (level %d)" % [SKILLS[item.id].name, item.level]
	return SUPPORTS[item.id].name


func item_text(item: Dictionary) -> String:
	match item.kind:
		"raw_skill": return "Right click to cut it into a spell, or to raise the level of a spell you have."
		"raw_support": return "Right click to cut it into a support of your choice."
		"skill": return "Right click to socket it."
	return support_text(item.id) + " Right click to socket it."


func item_color(item: Dictionary) -> Color:
	match item.kind:
		"gear": return Gear.RARITY_COLORS[item.rarity]
		"shards": return Color(1.0, 0.45, 0.25)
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
		"blast": text = "The blast is %d%% wider." % roundi((Tuning.support_blast_size - 1.0) * 100)
		"pierce": text = "Flies on through %d groups of monsters." % Tuning.support_pierce
		"homing": text = "Curves towards monsters."
		"echo": text = "Casts a second time by itself, with %d%% of the damage." % roundi(Tuning.support_echo_damage * 100)
		"leap": text = "Leaps to %d more monsters." % Tuning.support_extra_jumps
	var extra_cost := roundi((Tuning.support_mana_cost[id] - 1.0) * 100)
	return text + (" Costs %d%% more mana." % extra_cost if extra_cost > 0 else "")


# --- Bag ---

func find_same(item: Dictionary) -> int:
	if item.kind == "gear":
		return -1
	for i in bag.size():
		var other: Dictionary = bag[i]
		if not other.is_empty() and other.kind == item.kind and other.id == item.id and other.level == item.level:
			return i
	return -1


func has_room(item: Dictionary) -> bool:
	return item.kind == "shards" or find_same(item) >= 0 or bag.has({})


## Same gems share one slot. Returns false when the bag is full.
func add_item(item: Dictionary) -> bool:
	if item.kind == "shards":
		shards += item.count
		_save()
		return true
	var spot := find_same(item)
	if spot >= 0:
		bag[spot].count += 1
	else:
		spot = bag.find({})
		if spot < 0:
			return false
		bag[spot] = item.duplicate(true)
		bag[spot].count = 1
	_save()
	return true


func start_over() -> void:
	bag.fill({})
	skill_slots.fill({})
	shards = 0
	chosen = 0
	_save()


func save_bag() -> void:
	_save()


## Destroys a piece of gear. Rare ones leave a shard.
func break_gear(slot: int) -> void:
	var gain: int = Tuning.break_shards[bag[slot].rarity]
	shards += gain
	message.emit("+1 shard" if gain == 1 else "Destroyed")
	bag[slot] = {}
	Sound.play("cut")
	_save()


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
	Sound.play("cut")
	_take_one(bag_slot)
	if owned.is_empty():
		add_item({"kind": "skill", "id": id, "level": level})
	else:
		owned.level = level
		_save()


## The new support goes straight into the spell it was cut for, or to the bag if that is full.
func cut_support(bag_slot: int, id: String, spell: String) -> void:
	var skill := socketed_skill(spell)
	var free: int = skill.supports.find("")
	var gem := {"kind": "support", "id": id, "level": 1}
	if free < 0 and bag[bag_slot].count > 1 and not has_room(gem):
		message.emit("Your bag is full")
		return
	Sound.play("cut")
	_take_one(bag_slot)
	if free >= 0:
		skill.supports[free] = id
		_save()
	else:
		add_item(gem)
		message.emit("The new support is in your bag")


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
	chosen = free
	Sound.play("socket")
	_take_one(bag_slot)
	_save()


func choose(skill_slot: int) -> void:
	chosen = skill_slot
	changed.emit()


func _choose_any() -> void:
	if not skill_slots[chosen].is_empty():
		return
	for i in skill_slots.size():
		if not skill_slots[i].is_empty():
			chosen = i
			return


## Goes into the chosen spell. A spell cannot hold the same support twice.
func _socket_support(bag_slot: int, item: Dictionary) -> void:
	_choose_any()
	var skill: Dictionary = skill_slots[chosen]
	if skill.is_empty():
		message.emit("Socket a spell first")
	elif not SKILLS[skill.id].supports.has(item.id):
		message.emit("%s does not work with %s" % [SUPPORTS[item.id].name, SKILLS[skill.id].name])
	elif skill.supports.has(item.id):
		message.emit("%s already has that support" % SKILLS[skill.id].name)
	elif not skill.supports.has(""):
		message.emit("All 3 sockets are used. Click a support to take it out")
	else:
		skill.supports[skill.supports.find("")] = item.id
		_take_one(bag_slot)
		Sound.play("socket")
		_save()


func unsocket_support(skill_slot: int, socket: int) -> void:
	var skill: Dictionary = skill_slots[skill_slot]
	var gem := {"kind": "support", "id": skill.supports[socket], "level": 1}
	if not has_room(gem):
		message.emit("Your bag is full")
		return
	Sound.play("socket")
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
	Sound.play("socket")
	skill_slots[skill_slot] = {}
	_choose_any()
	for gem: Dictionary in gems:
		add_item(gem)


# --- What a spell does with its level and supports ---

func spell_stats(spell: String) -> Dictionary:
	var stats := {
		"damage": Tuning.fireball_damage, "mana": Tuning.fireball_mana, "time": Tuning.fireball_time,
		"blast": Tuning.fireball_blast, "jumps": 0, "echo": false, "projectiles": 1, "pierce": 0, "homing": false,
		"color": Color(1.0, 0.5, 0.12), "catch": Tuning.fireball_catch, "knockback": Tuning.fireball_knockback,
		"chased": [],   # shared by all balls of one cast
	}
	match spell:
		"frost":
			stats.damage = Tuning.frost_damage
			stats.mana = Tuning.frost_mana
			stats.time = Tuning.frost_time
			stats.blast = Tuning.frost_size
		"lightning":
			stats.damage = Tuning.lightning_damage
			stats.mana = Tuning.lightning_mana
			stats.time = Tuning.lightning_time
			stats.jumps = Tuning.lightning_jumps
	stats.percent = stats.damage
	stats.damage *= Gear.weapon_damage()
	var gem := socketed_skill(spell)
	if gem.is_empty():
		return stats
	var element: String = {"fireball": "fire", "frost": "cold", "lightning": "shock"}[spell]
	stats.damage *= 1.0 + (Gear.total("spell") + Gear.total(element)) / 100.0
	stats.mana *= 1.0 + Tuning.mana_per_gem_level * (gem.level - 1)
	stats.time /= 1.0 + Gear.total("cast_speed") / 100.0
	stats.percent *= 1.0 + Tuning.damage_per_gem_level * (gem.level - 1)
	stats.damage *= 1.0 + Tuning.damage_per_gem_level * (gem.level - 1)
	for id: String in gem.supports:
		if id == "":
			continue
		stats.mana *= Tuning.support_mana_cost[id]
		match id:
			"multi":
				stats.projectiles += Tuning.support_extra_projectiles
				stats.damage *= Tuning.support_multi_damage
				stats.percent *= Tuning.support_multi_damage
			"haste": stats.time /= Tuning.support_cast_speed
			"damage":
				stats.damage *= Tuning.support_more_damage
				stats.percent *= Tuning.support_more_damage
			"blast": stats.blast *= Tuning.support_blast_size
			"pierce": stats.pierce += Tuning.support_pierce
			"homing": stats.homing = true
			"echo": stats.echo = true
			"leap": stats.jumps += Tuning.support_extra_jumps
	return stats


## The free basic attack of a staff: one small bolt.
func bolt_stats(damage: float, time: float) -> Dictionary:
	return {"damage": damage, "time": time, "blast": 0.35, "projectiles": 1, "pierce": 0, "homing": false,
			"color": Color(0.75, 0.5, 1.0), "catch": 0.85, "knockback": Tuning.bolt_knockback, "chased": []}


# --- Drops ---

## Which gem a dead monster leaves, {} = nothing. The very first one is always a skill gem.
func roll_drop(monster_level: int, luck := 1.0) -> Dictionary:
	if _has_no_spell() and get_tree().get_nodes_in_group("loot").is_empty():
		gem_dropped = true
		return {"kind": "raw_skill", "id": "", "level": 1}
	var roll := randf()
	if roll < Tuning.drop_support_gem * luck:
		gem_dropped = true
		return {"kind": "raw_support", "id": "", "level": 1}
	if roll < (Tuning.drop_support_gem + Tuning.drop_skill_gem) * luck:
		gem_dropped = true
		return _raw_skill(monster_level)
	return {}


func _raw_skill(monster_level: int) -> Dictionary:
	var usual := 1 + int((monster_level - 1) / Tuning.gem_level_every)
	return {"kind": "raw_skill", "id": "", "level": clampi(usual + randi_range(-1, 1), 1, MAX_LEVEL)}


## A boss drops gear, shards, and a gem for certain if none dropped in this map.
func boss_drops(boss_level: int) -> Array:
	var drops := []
	for i in Tuning.boss_gear:
		var rarity := 2 if i == 0 or randf() < Tuning.boss_rare_chance else 1
		drops.append(Gear.make(Gear.SLOTS.pick_random(), rarity, boss_level))
	drops.append(_shards(Tuning.boss_shards))
	if not gem_dropped or randf() < Tuning.boss_gem_chance:
		if _has_no_spell() or randf() < 0.5:
			drops.append(_raw_skill(boss_level))
		else:
			drops.append({"kind": "raw_support", "id": "", "level": 1})
	gem_dropped = true
	return drops


func chest_drops(level: int, golden: bool) -> Array:
	var drops := []
	if golden:
		drops.append(Gear.make(Gear.SLOTS.pick_random(), 2, level))
	elif randf() < Tuning.chest_gear_chance:
		drops.append(Gear.make(Gear.SLOTS.pick_random(), 1 if randf() < 0.75 else 2, level))
	if drops.is_empty() or randf() < Tuning.chest_extra_shard:
		drops.append(_shards(1))
	if randf() < Tuning.chest_gem_chance:
		gem_dropped = true
		drops.append(_raw_skill(level) if randf() < 0.35 else {"kind": "raw_support", "id": "", "level": 1})
	return drops


func roll_shards(luck := 1.0) -> Dictionary:
	if randf() >= Tuning.drop_shards * luck:
		return {}
	return _shards(1)


func _shards(count: int) -> Dictionary:
	return {"kind": "shards", "id": "", "level": 1, "count": count}


func _has_no_spell() -> bool:
	for skill: Dictionary in skill_slots:
		if not skill.is_empty():
			return false
	for item: Dictionary in bag:
		if not item.is_empty() and item.kind in ["skill", "raw_skill"]:
			return false
	return true
