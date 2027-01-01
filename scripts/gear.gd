extends Node
## Gear: what can drop, its random stats, and what the hero wears. Saved between games.
##
## A gear item is {kind: "gear", id: slot, name, rarity, base: {stat: value}, stats: [{id, tier, value}], level, count}.
## A legendary (rarity 3) also has "power": its place in legendaries.gd.
## `level` is the item level: the level of the monster that dropped it. It decides which tiers can appear.
## `stats` are the random prefixes and suffixes.

const Legendaries := preload("res://scripts/legendaries.gd")
const Relics := preload("res://scripts/relics.gd")
const SAVE_FILE := "gear.cfg"
const SLOTS := ["weapon", "helmet", "amulet", "chest", "ring", "gloves", "belt", "boots"]
const SLOT_NAMES := {"weapon": "Weapon", "helmet": "Helmet", "amulet": "Amulet", "chest": "Chest armour",
		"ring": "Ring", "gloves": "Gloves", "belt": "Belt", "boots": "Boots"}
const KIND_COLORS := {"prefix": Color(0.6, 0.75, 1.0), "suffix": Color(0.6, 0.95, 0.75)}
const WORST_TIER := 7
const PLACES := 3   # an item can have 3 prefixes and 3 suffixes
const WEAPON_NAMES := {"staff": "Staff", "sword": "Sword", "bow": "Bow", "crossbow": "Crossbow", "dagger": "Dagger", "sceptre": "Sceptre",
		"mace": "Mace", "spear": "Spear", "quarterstaff": "Quarterstaff", "talisman": "Talisman"}
const RARITY_NAMES := ["Normal", "Magic", "Rare", "Legendary"]
const RARITY_COLORS := [Color(0.85, 0.85, 0.85), Color(0.45, 0.6, 1.0), Color(1.0, 0.85, 0.3), Legendaries.COLOR]

const Texts := preload("res://scripts/stat_texts.gd")
const STAT_TEXT := Texts.TEXT
const CASTER := ["staff", "sceptre"]      # their weapons make spells stronger, the others attacks
const DEFENCES := ["armour", "evasion", "shield"]
const ATTRIBUTES := ["strength", "dexterity", "intelligence"]
## Armour pieces are named after what they have.
const PIECES := {
	"helmet": {"armour": "Greathelm", "evasion": "Hood", "shield": "Circlet", "armour_evasion": "Helm", "armour_shield": "Crown", "evasion_shield": "Mask"},
	"chest": {"armour": "Plate", "evasion": "Vest", "shield": "Robe", "armour_evasion": "Mail", "armour_shield": "Vestments", "evasion_shield": "Jacket"},
	"gloves": {"armour": "Mitts", "evasion": "Bracers", "shield": "Gloves", "armour_evasion": "Gauntlets", "armour_shield": "Cuffs", "evasion_shield": "Wraps"},
	"boots": {"armour": "Greaves", "evasion": "Boots", "shield": "Sandals", "armour_evasion": "Sabatons", "armour_shield": "Leggings", "evasion_shield": "Slippers"},
}
const RARE_FIRST := ["Grim", "Ashen", "Hollow", "Storm", "Bitter", "Ember", "Pale", "Iron", "Raven", "Dusk"]
const RARE_SECOND := {"sword": ["Fang", "Edge", "Oath"], "bow": ["Flight", "String", "Song"], "crossbow": ["Bite", "Thunder", "Latch"],
		"dagger": ["Sting", "Thorn", "Kiss"], "sceptre": ["Skull", "Will", "Call"], "staff": ["Branch", "Whisper", "Pillar"],
		"mace": ["Crusher", "Anvil", "Fist"], "spear": ["Lance", "Needle", "Talon"], "quarterstaff": ["Pole", "Path", "Wheel"], "talisman": ["Root", "Totem", "Eye"], "helmet": ["Crown", "Gaze", "Hood"],
		"amulet": ["Charm", "Knot", "Heart"], "chest": ["Shell", "Hide", "Ward"], "ring": ["Loop", "Band", "Coil"],
		"gloves": ["Grip", "Claw", "Touch"], "belt": ["Cord", "Clasp", "Bind"], "boots": ["Step", "Trail", "March"]}

var worn := {}
var known := {}      # the book of legends: every legendary this player has found, for all characters


func _ready() -> void:
	load_character()


## Test characters (F1) have a book of their own, so they do not fill the real one.
func _book() -> String:
	return Save.path("legends_test.cfg" if Save.info().get("test", false) else "legends.cfg")


func load_character() -> void:
	worn = {}
	known = {}
	var book := ConfigFile.new()
	if Save.fetch(book, _book()) == OK:
		for id: String in book.get_value("book", "known", []):
			if Legendaries.ITEMS.has(id):
				known[id] = true
	var file := ConfigFile.new()
	if Save.fetch(file, Save.path(SAVE_FILE)) == OK:
		worn = file.get_value("gear", "worn", {})
	for item: Dictionary in worn.values():
		update_old(item)
	_give_first_weapon()


func _give_first_weapon() -> void:
	if worn.has("weapon"):
		return
	worn["weapon"] = make("weapon", 0, 1, Save.start_weapon())
	worn["weapon"].base = {"damage": Tuning.start_weapon_damage}


## See WEAPON_NAMES.
func weapon_type() -> String:
	return worn["weapon"].type


## The damage that every skill takes its percentage from.
func weapon_damage() -> float:
	return total("damage") * (1.0 + total("weapon_percent") / 100.0) \
			* (1.0 + Tuning.hero_damage_per_level * (Progress.level - 1))


## The plain name, such as "Staff" or "Boots".
func type_name(item: Dictionary) -> String:
	if item.id == "weapon":
		return WEAPON_NAMES[item.type]
	return PIECES.get(item.id, {}).get(defence_of(item), SLOT_NAMES[item.id])


## "armour", "evasion_shield" and so on, "" = none.
func defence_of(item: Dictionary) -> String:
	return "_".join(DEFENCES.filter(func(kind: String) -> bool: return item.base.has(kind)))


func _add_defence(item: Dictionary, kind: String) -> void:
	var parts := kind.split("_")
	for part: String in parts:
		var ends: Array = Tuning.defence_base[part]
		var growth: float = 1.0 + Tuning.gear_base_growth[part] * (item.level - 1)
		item.base[part] = maxi(roundi(randf_range(ends[0], ends[1]) * Tuning.defence_size[item.id] * growth * (Tuning.defence_both if parts.size() > 1 else 1.0)), 1)


## Older saved gear: weapons become staffs with weapon damage, and stats get the tier that fits.
func update_old(item: Dictionary) -> void:
	if item.id == "weapon" and not item.has("type"):
		item.type = "staff"
		item.base = {"damage": 8 + int(item.base.get("sword_flat", 2))}
		item.name = item.name.replace("Sword", "Staff")
	if Tuning.defence_size.has(item.id) and defence_of(item) == "":   # from before there were armour, evasion and energy shield
		for stat: String in ["health", "attack_speed"]:
			item.base.erase(stat)
		_add_defence(item, Tuning.classes[Save.info().get("class", "duelist")].defence)
	elif item.id == "amulet" and item.base.has("spell"):
		item.base = {"attributes": roundi(4 * (1.0 + 0.03 * (item.level - 1)))}
	for roll: Dictionary in item.stats:
		if roll.has("tier") and roll.value >= limits(roll.id, roll.tier)[0] and roll.value <= limits(roll.id, roll.tier)[1]:
			continue
		roll.tier = 1
		for tier: int in range(WORST_TIER, 1, -1):
			if roll.value <= limits(roll.id, tier)[1]:
				roll.tier = tier
				break


func start_over() -> void:
	worn = {}
	_give_first_weapon()
	_save()


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("gear", "worn", worn)
	Save.store(file, Save.path(SAVE_FILE))


## The sum of one stat over everything the hero wears.
## Of all worn gear, the skill tree, the class and the buffs that are active now.
func total(stat: String) -> float:
	var hero_class: Dictionary = Tuning.classes[Save.info()["class"]]
	var sum: float = Passives.total(stat) + Skills.buff_total(stat) + hero_class.bonus.get(stat, 0.0)
	if stat in ATTRIBUTES:
		sum += hero_class.attributes[stat] + total("attributes")
	elif stat in DEFENCES:
		return _defence(stat, sum)
	for item: Dictionary in worn.values():
		sum += item.base.get(stat, 0.0)
		for roll: Dictionary in item.stats:
			if Tuning.gear_stats[roll.id].stat == stat:
				sum += roll.value
	return sum + power_total(stat)


## Each item first with its own bonus, then the bonus for everything.
func _defence(stat: String, sum: float) -> float:
	for item: Dictionary in worn.values():
		var own: float = item.base.get(stat, 0.0)
		var more := 1.0
		for roll: Dictionary in item.stats:
			var rolled: String = Tuning.gear_stats[roll.id].stat
			if rolled == stat:
				own += roll.value
			elif rolled == "defence_percent":
				more += roll.value / 100.0
		sum += own * more
	return (sum + power_total(stat)) * (1.0 + total(stat + "_percent") / 100.0)


## In percent. more: what the skill itself adds.
func crit_chance(more := 0.0) -> float:
	var accuracy: float = total("accuracy") + total("dexterity") * Tuning.dexterity_accuracy
	return (Tuning.crit_base + total("crit") + more) * (1.0 + (total("crit_more") + accuracy * Tuning.accuracy_crit) / 100.0)


## The part of a hit of this kind that reaches you, without evasion. element: "" = physical.
func reaches(element: String, hero: Node3D) -> float:
	var part := 1.0
	if element == "":
		part = 1.0 - hero.blocked()
	else:
		part = Tuning.element_damage * (1.0 - resistance(element) / 100.0)
		if element != "chaos":
			part *= 1.0 - minf(hero.blocked() * total("armour_elemental") / 100.0, 0.9)
	return part * (1.0 - minf(total("guard"), 60.0) / 100.0)


func resistance(element: String) -> float:
	return minf(total("res_" + element) + (total("res_all") if element != "chaos" else 0.0), Tuning.most_resistance)


# --- The powers of legendary items ---

func powers() -> Array:
	return worn.values().filter(func(item: Dictionary) -> bool: return Legendaries.ITEMS.has(item.get("power", ""))) \
			.map(func(item: Dictionary) -> Dictionary: return Legendaries.ITEMS[item.power])


func learn(item: Dictionary) -> void:
	var id: String = item.get("power", "")
	if not Legendaries.ITEMS.has(id) or known.has(id):
		return
	known[id] = true
	var book := ConfigFile.new()
	book.set_value("book", "known", known.keys())
	Save.store(book, _book())
	Gems.message.emit.call_deferred("New in your Book of Legends:   %s   [L]" % Legendaries.ITEMS[id].name)


## "Helmet", or the weapon it needs.
func slot_text(id: String) -> String:
	var info: Dictionary = Legendaries.ITEMS[id]
	return WEAPON_NAMES[Tuning.classes[info["for"]].weapon] if info.slot == "weapon" else SLOT_NAMES[info.slot]


## Why the power cannot be put on now, "" = it can.
func why_not(id: String) -> String:
	var info: Dictionary = Legendaries.ITEMS[id]
	var item: Dictionary = worn.get(info.slot, {})
	if item.is_empty() or (info.slot == "weapon" and item.type != Tuning.classes[info["for"]].weapon):
		return "You wear no %s" % slot_text(id).to_lower()
	if item.get("power", "") == id:
		return "You wear it"
	return "You need %d shards" % Tuning.legend_cost if Gems.shards < Tuning.legend_cost else ""


## Writes the power of a known legendary on the worn item. Its stats stay.
func put_power(id: String) -> void:
	if not known.has(id) or why_not(id) != "":
		return
	var item: Dictionary = worn[Legendaries.ITEMS[id].slot]
	Gems.shards -= Tuning.legend_cost
	item.power = id
	item.rarity = 3
	item.name = Legendaries.ITEMS[id].name
	Sound.play("legendary")
	_save()
	Gems.save_bag()


## Of legendary powers and jewels.
func power_total(stat: String) -> float:
	var sum := 0.0
	for item: Dictionary in worn.values():
		if item.has("power"):
			sum += Legendaries.ITEMS.get(item.power, {}).get("gives", {}).get(stat, 0.0)
		if item.has("jewel") and not item.jewel.is_empty():
			for one: Dictionary in item.jewel.stats:
				if one.id == stat:
					sum += one.value
	return sum


## Does a worn legendary work like this node of the skill tree?
func grants(node: String) -> bool:
	for item: Dictionary in worn.values():
		if item.has("power") and Legendaries.ITEMS.get(item.power, {}).get("key", "") == node:
			return true
	return false


## In the same form as those of the skill tree: [id, does].
func rules() -> Array:
	var all := []
	for item: Dictionary in worn.values():
		if item.has("power") and Legendaries.ITEMS.get(item.power, {}).has("does"):
			all.append(["legend_" + item.power, Legendaries.ITEMS[item.power].does])
	return all


## Changes the numbers of a skill. Returns how much more damage it deals (1.0 = the same).
func change_skill(spell: String, stats: Dictionary) -> float:
	var more := 1.0
	for item: Dictionary in worn.values():
		if not item.has("power"):
			continue
		var changes: Dictionary = Legendaries.ITEMS.get(item.power, {}).get("skills", {}).get(spell, {})
		for key: String in changes:
			var value: Variant = changes[key]
			match key:
				"more": more *= 1.0 + value / 100.0
				"size": stats.blast *= 1.0 + value / 100.0
				"wait": stats.wait *= value / 100.0
				_:
					if value is bool:
						stats[key] = value
					else:
						stats[key] += value
	return more


# --- Is it better than what is worn? ---

## How much stronger the hero would be with this item, in percent: {"damage", "life"}. Damage is null for another kind of weapon,
## because the skills do not work with it. Counts the skills on the bar. What a legendary power DOES is not counted.
func gain(item: Dictionary) -> Dictionary:
	var hero: Node3D = Net.local_hero
	if not is_instance_valid(hero) or not worn.has("weapon") or is_same(worn.get(item.id), item):
		return {}
	var other_weapon: bool = item.id == "weapon" and item.type != weapon_type()
	var old: Dictionary = worn.get(item.id, {})
	var life := _toughness(hero)
	var before := _strength(hero)
	worn[item.id] = item    # only to count, nothing is saved
	var result := {"damage": null, "life": roundi((_toughness(hero) / life - 1.0) * 100.0)}
	if not other_weapon:
		var after := _strength(hero)
		var sum := 0.0
		var weights := 0.0
		for skill: String in before:
			var weight := Tuning.gain_basic_weight if Skills.is_basic(skill) and before.size() > 1 else 1.0
			sum += weight * log(after[skill] / before[skill])
			weights += weight
		result.damage = roundi((exp(sum / maxf(weights, 0.01)) - 1.0) * 100.0)
	if old.is_empty():
		worn.erase(item.id)
	else:
		worn[item.id] = old
	return result


## Worth a look: the bag and the item on the ground get a green arrow.
func is_better(item: Dictionary) -> bool:
	var more := gain(item)
	return not more.is_empty() and more.damage != null and more.damage + more.life * Tuning.gain_life_weight >= Tuning.gain_arrow_from


## skill on the bar -> damage in a second, only good for comparing it with itself.
func _strength(hero: Node3D) -> Dictionary:
	var all := {}
	for skill: String in Skills.slots + [Skills.basic()]:
		if skill == "" or all.has(skill):
			continue
		var stats: Dictionary = Gems.basic_stats(hero.basic_damage(), hero.basic_time()) if Skills.is_basic(skill) else Gems.spell_stats(skill)
		if stats.role in ["move", "buff"]:
			continue
		var power: float = stats.damage * (1.0 + stats.echo)
		for element: String in stats.extra:
			power += stats.damage * stats.extra[element][0]
		power *= 1.0 + minf(crit_chance(stats.crit), 100.0) / 100.0 * (Tuning.crit_damage + total("crit_damage") / 100.0)
		power *= 1.0 + total("elite") / 200.0
		power *= 1.0 + total("poison_hit") / 100.0 * (1.0 + (total("poison") + total("dot") + total("ailments")) / 100.0)
		power *= pow(stats.projectiles, 0.6) * sqrt(1.0 + stats.jumps) * maxf(stats.most, 1)
		all[skill] = maxf(power, 0.001) / maxf(maxf(stats.time, stats.wait), 0.05)
	return all


func _toughness(hero: Node3D) -> float:
	var through := 0.5 * reaches("", hero) + 0.1 * reaches("chaos", hero)
	for element: String in ["fire", "cold", "shock"]:
		through += 0.4 / 3.0 * reaches(element, hero)
	return (hero.max_health() + hero.max_shield()) / (through * (1.0 - hero.evades() / 100.0))


# --- Wearing ---

func wear(bag_slot: int) -> void:
	var item: Dictionary = Gems.bag[bag_slot]
	var old: Dictionary = worn.get(item.id, {})
	item.erase("new")
	worn[item.id] = item
	Gems.bag[bag_slot] = old
	Sound.play("socket")
	_save()
	Gems.save_bag()


## place: the bag slot to put it in, when that one is free.
func take_off(slot: String, place := -1) -> void:
	if not worn.has(slot):
		return
	if slot == "weapon":
		Gems.message.emit("You need a weapon. Wear another one to swap it")
		return
	if not Gems.gear_fits():
		Gems.message.emit("Your bag is full")
		return
	var item: Dictionary = worn[slot]
	worn.erase(slot)
	Sound.play("socket")
	if place >= 0 and place < Gems.GEAR_SLOTS and Gems.bag[place].is_empty():
		Gems.bag[place] = item
		Gems.save_bag()
	else:
		Gems.add_item(item)
	_save()


func throw_worn(slot: String) -> void:
	var item: Dictionary = worn.get(slot, {})
	if item.is_empty() or slot == "weapon":
		return
	worn.erase(slot)
	Sound.play("roll")
	_save()
	Gems.changed.emit()
	Net.local_hero.throw_away(item)


# --- Drops ---

func roll_drop(item_level: int, luck := 1.0) -> Dictionary:
	if randf() >= Tuning.gear_per_map * luck / Tuning.map_kills(item_level):
		return {}
	var rarity := 2 if randf() < Tuning.gear_rare_chance else 1
	if item_level < Tuning.gear_normal_until and randf() < Tuning.gear_normal_chance:
		rarity = 0
	return make(SLOTS.pick_random(), rarity, item_level)


func make_legendary(id: String, item_level: int) -> Dictionary:
	var info: Dictionary = Legendaries.ITEMS[id]
	var item := make(info.slot, 3, item_level, Tuning.classes[info["for"]].weapon if info.slot == "weapon" else "")
	item.power = id
	item.name = info.name
	return item


## Half of them belong to the class of the hero, the others are for everybody.
func any_legendary(item_level: int) -> Dictionary:
	var own: String = Save.info()["class"] if randf() < Tuning.legendary_own_class else ""
	return make_legendary(Legendaries.of_class(own).pick_random(), item_level)


## {} = nothing, as nearly always. worth: how many kills the monster counts for, so every level gives about the same for a map.
func roll_legendary(monster_level: int, worth: float) -> Dictionary:
	if monster_level < Tuning.legendary_from:
		return {}
	var map := Tuning.map_kills(monster_level)
	var luck: float = (1.0 + total("luck") / 100.0) * (1.0 + Tuning.depth_luck * Net.trip.depth) * Net.mod("legendary")
	return any_legendary(monster_level) if randf() < Tuning.legendary_per_map * luck * worth / map else {}


func make(slot: String, rarity: int, item_level: int, type := "") -> Dictionary:
	var base := {}
	for stat: String in Tuning.gear_base[slot]:
		var ends: Array = Tuning.gear_base[slot][stat]
		var growth: float = 1.0 + Tuning.gear_base_growth[stat] * (item_level - 1)
		base[stat] = roundi(randf_range(ends[0], ends[1]) * growth)
	var item := {"kind": "gear", "id": slot, "rarity": rarity, "base": base, "stats": [], "level": item_level, "count": 1}
	if Tuning.defence_size.has(slot):
		var own: String = Tuning.classes[Save.info().get("class", "duelist")].defence
		_add_defence(item, own if randf() < Tuning.defence_own else PIECES[slot].keys().pick_random())
	if slot == "weapon":
		item.type = type
		if type == "":
			item.type = weapon_type()
			if randf() > Tuning.weapon_drop_same:
				item.type = WEAPON_NAMES.keys().filter(func(other: String) -> bool: return other != item.type).pick_random()
	if rarity == 1:
		# Magic: one prefix, one suffix, or both.
		var which := randi_range(0, 2)
		if which != 1:
			_add_stat(item, "prefix")
		if which != 0:
			_add_stat(item, "suffix")
	elif rarity >= 2:
		# Rare: 3 to 5 stats, at most 3 of each kind. Legendary: 4 to 6.
		_add_stat(item, "prefix")
		_add_stat(item, "suffix")
		var roll := randf()
		for i in (1 if roll < 0.5 else (2 if roll < 0.85 else 3)) + (1 if rarity == 3 else 0):
			var kind := "prefix" if randf() < 0.5 else "suffix"
			if _count(item, kind) >= PLACES:
				kind = "suffix" if kind == "prefix" else "prefix"
			_add_stat(item, kind)
	item.name = _make_name(item)
	return item


func _count(item: Dictionary, kind: String) -> int:
	return item.stats.filter(func(roll: Dictionary) -> bool: return Tuning.gear_stats[roll.id].kind == kind).size()


## Which stats this item could still get, for each kind.
func possible(item: Dictionary, kind: String) -> Array[String]:
	var ids: Array[String] = []
	for id: String in Tuning.gear_stats:
		var stat: Dictionary = Tuning.gear_stats[id]
		if stat.kind != kind or stat.has("old") or weight(item, id) <= 0.0:
			continue
		if item.stats.any(func(roll: Dictionary) -> bool: return roll.id == id):
			continue
		ids.append(id)
	return ids


## How often a stat comes on this item, compared to the others. The first place that fits counts: "bow" stands before "martial".
func weight(item: Dictionary, id: String) -> float:
	var slots: Dictionary = Tuning.gear_stats[id].slots
	for slot: String in slots:
		if _is(item, slot):
			return slots[slot]
	return 0.0


func _pick_stat(item: Dictionary, ids: Array[String]) -> String:
	var all := 0.0
	for id: String in ids:
		all += maxf(weight(item, id), 1.0)
	var roll := randf() * all
	for id: String in ids:
		roll -= maxf(weight(item, id), 1.0)
		if roll <= 0.0:
			return id
	return ids.back()


func _is(item: Dictionary, slot: String) -> bool:
	if item.id == slot or item.base.has(slot) and slot in DEFENCES:
		return true
	if item.id != "weapon":
		return false
	return item.type == slot or (slot == "caster" and item.type in CASTER) or (slot == "martial" and not item.type in CASTER) or (slot == "melee" and item.type in Gems.MELEE)


func _add_stat(item: Dictionary, kind: String) -> void:
	var ids := possible(item, kind)
	if ids.is_empty():
		return
	item.stats.append(_roll_stat(_pick_stat(item, ids), item.level))


# --- Tiers ---

## The lowest and highest number of a stat in a tier.
func limits(id: String, tier: int) -> Array:
	return Tuning.gear_stats[id].tiers[WORST_TIER - tier]


## The best tier that can appear at a level. For an item this is its item tier.
func best_tier(level: int) -> int:
	var best := WORST_TIER
	for tier: int in Tuning.tier_from_level:
		if level >= Tuning.tier_from_level[tier]:
			best = mini(best, tier)
	return best


func roll_tier(level: int) -> int:
	var roll := randf() * 100.0
	var chances := tier_chances(level)
	for tier: int in chances:
		roll -= chances[tier]
		if roll <= 0.0:
			return tier
	return WORST_TIER


## The chance of each tier in percent, best tier first. Better items levels make the best tier likelier.
func tier_chances(item_level: int) -> Dictionary:
	var best := best_tier(item_level)
	if best == WORST_TIER:
		return {WORST_TIER: 100.0}
	var start: int = Tuning.tier_from_level[best]
	var end: int = Tuning.tier_from_level.get(best - 1, start + 1) - 1
	var progress := clampf(float(item_level - start) / maxi(end - start, 1), 0.0, 1.0)
	var chance := lerpf(Tuning.best_tier_chance[0], Tuning.best_tier_chance[1], progress)
	if best == 1:
		chance = minf(Tuning.tier_one_chance + Tuning.challenge_tier_one * maxi(item_level - start, 0), Tuning.tier_one_most)
	var chances := {best: chance}
	var left := 100.0 - chance
	var worst := mini(best + Tuning.worst_tier_below, WORST_TIER)
	for tier in range(best + 1, worst + 1):
		var part: float = left if tier == worst else left * Tuning.next_tier_share
		chances[tier] = part
		left -= part
	return chances


func _roll_stat(id: String, item_level: int) -> Dictionary:
	var picked := roll_tier(item_level)
	var ends := limits(id, picked)
	return {"id": id, "tier": picked, "value": randi_range(ends[0], ends[1])}


# --- Crafting, like Torchlight Infinite: you choose prefix or suffix, the stat is random ---

## The stat in one place, {} = empty.
func stat_in(item: Dictionary, kind: String, place: int) -> Dictionary:
	var rolls: Array = item.stats.filter(func(roll: Dictionary) -> bool: return Tuning.gear_stats[roll.id].kind == kind)
	return rolls[place] if place < rolls.size() else {}


## Everything that can appear in a place. The stat already there can come back.
func pool(item: Dictionary, kind: String, place: int) -> Array[String]:
	var ids := possible(item, kind)
	var old := stat_in(item, kind, place)
	if not old.is_empty():
		ids.append(old.id)
	return ids


## Pays one shard and rolls. The result is not on the item yet, see put_in. {} = could not pay.
func roll_craft(item: Dictionary, kind: String, place: int) -> Dictionary:
	if Gems.shards < 1:
		return {}
	Gems.shards -= 1
	Sound.play("cut")
	var result := _roll_stat(_pick_stat(item, pool(item, kind, place)), item.level)
	Gems.save_bag()
	return result


func put_in(item: Dictionary, kind: String, place: int, roll: Dictionary) -> void:
	var old := stat_in(item, kind, place)
	if old.is_empty():
		item.stats.append(roll)
	else:
		item.stats[item.stats.find(old)] = roll
	var rarity: int = 2 if item.stats.size() >= 3 else 1
	if rarity > item.rarity or item.rarity == 1:
		item.rarity = maxi(item.rarity, rarity)
		item.name = _make_name(item)
	Sound.play("socket")
	_save()
	Gems.save_bag()


func _make_name(item: Dictionary) -> String:
	var plain := type_name(item)
	if item.rarity == 2:
		return "%s %s" % [RARE_FIRST.pick_random(), RARE_SECOND[item.get("type", item.id)].pick_random()]
	for roll: Dictionary in item.stats:
		var stat: Dictionary = Tuning.gear_stats[roll.id]
		plain = "%s %s" % [stat.word, plain] if stat.kind == "prefix" else "%s %s" % [plain, stat.word]
	return plain


# --- Text: a list of [line, color] ---

func describe(item: Dictionary) -> Array:
	var lines := [[item.name, RARITY_COLORS[item.rarity]],
			["Item tier %d" % best_tier(item.level), Color(0.95, 0.8, 0.5)],
			["%s %s" % [RARITY_NAMES[item.rarity], type_name(item).to_lower()], Color(0.6, 0.6, 0.65)]]
	for stat: String in item.base:
		lines.append(["Base:  " + STAT_TEXT[stat] % item.base[stat], Color(0.9, 0.9, 0.9)])
	for kind: String in ["prefix", "suffix"]:
		for roll: Dictionary in item.stats:
			var stat: Dictionary = Tuning.gear_stats[roll.id]
			if stat.kind == kind:
				lines.append([stat_line(roll), KIND_COLORS[kind]])
	if item.has("power"):
		lines.append([power_text(item), Legendaries.COLOR.lightened(0.25)])
	return lines


func power_text(item: Dictionary) -> String:
	return Legendaries.ITEMS.get(item.get("power", ""), {}).get("text", "")


func stat_line(roll: Dictionary) -> String:
	var ends := limits(roll.id, roll.tier)
	return "T%d  %s  (%d-%d)" % [roll.tier, STAT_TEXT[Tuning.gear_stats[roll.id].stat] % roll.value, ends[0], ends[1]]


## Without the range, for comparing two items.
func short_line(roll: Dictionary) -> String:
	return "T%d  %s" % [roll.tier, STAT_TEXT[Tuning.gear_stats[roll.id].stat] % roll.value]


func stat_name(id: String) -> String:
	return Texts.title(Tuning.gear_stats[id].stat)
