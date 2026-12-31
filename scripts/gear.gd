extends Node
## Gear: what can drop, its random stats, and what the hero wears. Saved between games.
##
## A gear item is {kind: "gear", id: slot, name, rarity, base: {stat: value}, stats: [{id, value}], level, count}.
## `stats` are the random prefixes and suffixes.

const SAVE_PATH := "user://gear.cfg"
const SLOTS := ["weapon", "helmet", "amulet", "chest", "ring", "gloves", "belt", "boots"]
const SLOT_NAMES := {"weapon": "Sword", "helmet": "Helmet", "amulet": "Amulet", "chest": "Chest armour",
		"ring": "Ring", "gloves": "Gloves", "belt": "Belt", "boots": "Boots"}
const RARITY_NAMES := ["Normal", "Magic", "Rare"]
const RARITY_COLORS := [Color(0.85, 0.85, 0.85), Color(0.45, 0.6, 1.0), Color(1.0, 0.85, 0.3)]

## How each stat reads. %s is the number.
const STAT_TEXT := {
	"health": "+%s health", "mana": "+%s mana", "sword_flat": "+%s sword damage",
	"sword": "%s%% more sword damage", "spell": "%s%% more spell damage",
	"attack_speed": "%s%% faster sword swings", "cast_speed": "%s%% faster casting",
	"move_speed": "%s%% faster walking", "health_regen": "+%s health per second", "mana_regen": "+%s mana per second",
}
const RARE_FIRST := ["Grim", "Ashen", "Hollow", "Storm", "Bitter", "Ember", "Pale", "Iron", "Raven", "Dusk"]
const RARE_SECOND := {"weapon": ["Fang", "Edge", "Oath"], "helmet": ["Crown", "Gaze", "Hood"],
		"amulet": ["Charm", "Knot", "Heart"], "chest": ["Shell", "Hide", "Ward"], "ring": ["Loop", "Band", "Coil"],
		"gloves": ["Grip", "Claw", "Touch"], "belt": ["Cord", "Clasp", "Bind"], "boots": ["Step", "Trail", "March"]}

var worn := {}


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) == OK:
		worn = file.get_value("gear", "worn", {})


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("gear", "worn", worn)
	file.save(SAVE_PATH)


## The sum of one stat over everything the hero wears.
func total(stat: String) -> float:
	var sum := 0.0
	for item: Dictionary in worn.values():
		sum += item.base.get(stat, 0.0)
		for roll: Dictionary in item.stats:
			if Tuning.gear_stats[roll.id].stat == stat:
				sum += roll.value
	return sum


# --- Wearing ---

func wear(bag_slot: int) -> void:
	var item: Dictionary = Gems.bag[bag_slot]
	var old: Dictionary = worn.get(item.id, {})
	worn[item.id] = item
	Gems.bag[bag_slot] = old
	Sound.play("socket")
	_save()
	Gems.save_bag()


func take_off(slot: String) -> void:
	if not worn.has(slot):
		return
	if not Gems.bag.has({}):
		Gems.message.emit("Your bag is full")
		return
	var item: Dictionary = worn[slot]
	worn.erase(slot)
	Sound.play("socket")
	_save()
	Gems.add_item(item)


# --- Drops ---

func roll_drop() -> Dictionary:
	if randf() >= Tuning.drop_gear:
		return {}
	var roll := randf()
	var rarity := 0
	if roll < Tuning.gear_rare_chance:
		rarity = 2
	elif roll < Tuning.gear_rare_chance + Tuning.gear_magic_chance:
		rarity = 1
	return make(SLOTS.pick_random(), rarity)


func make(slot: String, rarity: int) -> Dictionary:
	var base := {}
	for stat: String in Tuning.gear_base[slot]:
		var limits: Array = Tuning.gear_base[slot][stat]
		base[stat] = randi_range(limits[0], limits[1])
	var item := {"kind": "gear", "id": slot, "rarity": rarity, "base": base, "stats": [], "level": 1, "count": 1}
	if rarity == 1:
		# Magic: one prefix, one suffix, or both.
		var which := randi_range(0, 2)
		if which != 1:
			_add_stat(item, "prefix")
		if which != 0:
			_add_stat(item, "suffix")
	elif rarity == 2:
		# Rare: three or four stats, at most two of each kind.
		for kind: String in ["prefix", "suffix", "prefix" if randf() < 0.5 else "suffix"]:
			_add_stat(item, kind)
		if randf() < 0.4:
			_add_stat(item, "prefix" if _count(item, "prefix") < 2 else "suffix")
	item.name = _make_name(item)
	return item


func _count(item: Dictionary, kind: String) -> int:
	return item.stats.filter(func(roll: Dictionary) -> bool: return Tuning.gear_stats[roll.id].kind == kind).size()


## Which stats this item could still get, for each kind.
func possible(item: Dictionary, kind: String) -> Array[String]:
	var ids: Array[String] = []
	for id: String in Tuning.gear_stats:
		var stat: Dictionary = Tuning.gear_stats[id]
		if stat.kind != kind or not (stat.slots.is_empty() or stat.slots.has(item.id)):
			continue
		if item.stats.any(func(roll: Dictionary) -> bool: return roll.id == id):
			continue
		ids.append(id)
	return ids


func _add_stat(item: Dictionary, kind: String) -> void:
	var ids := possible(item, kind)
	if ids.is_empty():
		return
	var id: String = ids.pick_random()
	item.stats.append({"id": id, "value": _roll_value(id)})


# --- Rolling and crafting ---

## A stat rolls low, middle or high. Each entry is {from, to, chance in percent}.
func tiers(id: String) -> Array:
	var limits: Array = Tuning.gear_stats[id].roll
	var count: int = limits[1] - limits[0] + 1
	var parts := mini(3, count)
	var result := []
	var start: int = limits[0]
	for i in parts:
		var end: int = limits[0] + floori(float(count) * (i + 1) / parts) - 1
		result.append({"from": start, "to": end, "chance": Tuning.roll_chances[i]})
		start = end + 1
	return result


func _roll_value(id: String) -> int:
	var all := tiers(id)
	var sum := 0
	for tier: Dictionary in all:
		sum += tier.chance
	var roll := randi_range(1, sum)
	for tier: Dictionary in all:
		roll -= tier.chance
		if roll <= 0:
			return randi_range(tier.from, tier.to)
	return all[0].from


## The stat in one crafting place, {} = empty. Every item has 2 prefix and 2 suffix places.
func stat_in(item: Dictionary, kind: String, place: int) -> Dictionary:
	var rolls: Array = item.stats.filter(func(roll: Dictionary) -> bool: return Tuning.gear_stats[roll.id].kind == kind)
	return rolls[place] if place < rolls.size() else {}


## Rolls the chosen stat into a place. Whatever was there is replaced.
func craft(item: Dictionary, kind: String, place: int, id: String) -> void:
	if Gems.shards < Tuning.craft_cost:
		Gems.message.emit("You need %d shards" % Tuning.craft_cost)
		Sound.play("no_mana")
		return
	Gems.shards -= Tuning.craft_cost
	var roll := {"id": id, "value": _roll_value(id)}
	var old := stat_in(item, kind, place)
	if old.is_empty():
		item.stats.append(roll)
	else:
		item.stats[item.stats.find(old)] = roll
	var rarity: int = 2 if item.stats.size() >= 3 else 1
	if rarity > item.rarity or item.rarity == 1:
		item.rarity = maxi(item.rarity, rarity)
		item.name = _make_name(item)
	Sound.play("cut")
	_save()
	Gems.save_bag()


func _make_name(item: Dictionary) -> String:
	var plain: String = SLOT_NAMES[item.id]
	if item.rarity == 2:
		return "%s %s" % [RARE_FIRST.pick_random(), RARE_SECOND[item.id].pick_random()]
	for roll: Dictionary in item.stats:
		var stat: Dictionary = Tuning.gear_stats[roll.id]
		plain = "%s %s" % [stat.word, plain] if stat.kind == "prefix" else "%s %s" % [plain, stat.word]
	return plain


# --- Text: a list of [line, color] ---

func describe(item: Dictionary) -> Array:
	var lines := [[item.name, RARITY_COLORS[item.rarity]],
			["%s %s" % [RARITY_NAMES[item.rarity], SLOT_NAMES[item.id].to_lower()], Color(0.6, 0.6, 0.65)]]
	for stat: String in item.base:
		lines.append([STAT_TEXT[stat] % item.base[stat], Color(0.9, 0.9, 0.9)])
	for kind: String in ["prefix", "suffix"]:
		for roll: Dictionary in item.stats:
			var stat: Dictionary = Tuning.gear_stats[roll.id]
			if stat.kind == kind:
				lines.append(["%s  (%d-%d)" % [STAT_TEXT[stat.stat] % roll.value, stat.roll[0], stat.roll[1]],
						Color(0.6, 0.75, 1.0) if kind == "prefix" else Color(0.6, 0.95, 0.75)])
	return lines
