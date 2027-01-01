extends RefCounted
## Loot that only the events give, in their chests:
##   The Rift: Void Chisels (a socket for an item, at most one) and Void Jewels (go into the socket).
##   Blood Circle: Blood Drops (the worst stat of an item gets one tier better).
##   Spectral Cat: Cat's Eyes (one skill gem gets a level more, also above 20).
## A tool is {kind: "tool", id, level: 1, count}. A jewel is {kind: "jewel", id, level: tier, count: 1, stats: [{id, value}]}.
## A gear item with a socket has "jewel": {} or the jewel in it. How many drop is in game.cfg (relic_...).

const TOOLS := {
	"chisel": {"name": "Void Chisel", "color": Color(0.72, 0.42, 1.0), "text": "Makes a socket for a Void Jewel in a piece of gear. Each item can have one. Only the Rift has them."},
	"blood": {"name": "Blood Drop", "color": Color(1.0, 0.25, 0.28), "text": "Makes the worst stat of a piece of gear one tier better, up to T1. Only the Blood Circle has them."},
	"eye": {"name": "Cat's Eye", "color": Color(0.42, 1.0, 0.72), "text": "One of your skill gems gets a level more, also above level 20. Only the Spectral Cat has them."},
}
const JEWEL_COLOR := Color(0.72, 0.42, 1.0)

## What a jewel can have: [word in the name, lowest and highest number at T7, the same at T1]. Nearly all of it is on no other gear.
const JEWEL_STATS := {
	"all_damage": ["Mighty", 2, 3, 9, 12], "crit": ["Keen", 2, 3, 8, 10], "crit_damage": ["Cruel", 6, 9, 28, 36],
	"area": ["Wide", 3, 5, 14, 18], "elite": ["Slaying", 5, 8, 24, 30], "minion_damage": ["Calling", 5, 8, 26, 34],
	"poison_hit": ["Venomous", 4, 6, 18, 24], "cast_speed": ["Swift", 3, 4, 12, 15], "attack_speed": ["Quick", 3, 4, 12, 15],
	"dodge": ["Ghostly", 1, 2, 5, 7], "guard": ["Warding", 1, 2, 5, 7], "leech": ["Thirsty", 1, 1, 5, 7],
	"health_percent": ["Living", 2, 4, 13, 17], "mana_percent": ["Deep", 4, 6, 18, 24], "luck": ["Lucky", 5, 8, 24, 32],
	"chaos": ["Impure", 5, 8, 26, 34], "dot": ["Lingering", 5, 8, 26, 34], "res_all": ["Shielding", 3, 4, 12, 15], "attributes": ["Perfect", 3, 5, 14, 18],
	"ready": ["Restless", 4, 6, 18, 24], "buff_time": ["Lasting", 6, 9, 30, 40], "gem_level": ["Wise", 1, 1, 1, 2],
}


# --- Drops ---

## What the chest of this event has besides the usual things.
static func of_event(title: String, level: int) -> Array:
	var drops := []
	match title:
		"The Rift":
			for i in _times(Tuning.relic_jewels):
				drops.append(make_jewel(level))
			for i in _times(Tuning.relic_chisels):
				drops.append(tool("chisel"))
		"Blood Circle":
			for i in _times(Tuning.relic_blood):
				drops.append(tool("blood"))
		"Spectral Cat":
			for i in _times(Tuning.relic_eyes):
				drops.append(tool("eye"))
	return drops


## 1.4 = one for certain, and a second one with a chance of 40%.
static func _times(number: float) -> int:
	return int(number) + (1 if randf() < number - int(number) else 0)


static func tool(id: String, count := 1) -> Dictionary:
	return {"kind": "tool", "id": id, "level": 1, "count": count}


## Two different stats, both of the tier of the jewel.
static func make_jewel(level: int, tier := 0) -> Dictionary:
	if tier == 0:
		tier = Gear.roll_tier(level)
	var ids: Array = JEWEL_STATS.keys()
	ids.shuffle()
	var stats := []
	for id: String in ids:
		if id == "gem_level" and tier > 3:
			continue
		var ends: Array = JEWEL_STATS[id]
		var good := (7 - tier) / 6.0
		stats.append({"id": id, "value": randi_range(roundi(lerpf(ends[1], ends[3], good)), roundi(lerpf(ends[2], ends[4], good)))})
		if stats.size() == 2:
			break
	return {"kind": "jewel", "id": stats[0].id, "level": tier, "count": 1, "stats": stats}


# --- Text ---

static func name_of(item: Dictionary) -> String:
	if item.kind == "tool":
		return TOOLS[item.id].name
	return "%s Void Jewel (T%d)" % [JEWEL_STATS[item.id][0], item.level]


static func color_of(item: Dictionary) -> Color:
	return TOOLS[item.id].color if item.kind == "tool" else JEWEL_COLOR


static func text_of(item: Dictionary) -> String:
	if item.kind == "tool":
		return TOOLS[item.id].text + "\nRight click to use it, or drag it on an item." if item.id != "eye" else TOOLS[item.id].text + "\nRight click to use it, or drag it on a skill."
	return jewel_lines(item) + "\n\nGoes into the socket of any piece of gear. You can always take it out again."


static func jewel_lines(jewel: Dictionary) -> String:
	return "\n".join(jewel.stats.map(func(stat: Dictionary) -> String: return Passives.stat_text(stat.id, stat.value)))


## The line about the socket of a piece of gear, "" = it has none.
static func socket_text(gear: Dictionary) -> String:
	if not gear.has("jewel"):
		return ""
	return "Empty socket" if gear.jewel.is_empty() else "%s\n%s" % [name_of(gear.jewel), jewel_lines(gear.jewel)]


# --- Using them ---

static func worst_stat(gear: Dictionary) -> Dictionary:
	var worst := {}
	for roll: Dictionary in gear.stats:
		if roll.tier > 1 and (worst.is_empty() or roll.tier > worst.tier):
			worst = roll
	return worst


## What would happen: [can it be used, text].
static func outcome(gear: Dictionary, thing: Dictionary) -> Array:
	if gear.is_empty():
		return [false, "Nothing worn"]
	if thing.kind == "jewel":
		if not gear.has("jewel"):
			return [false, "No socket. Void Chisels from the Rift make one"]
		return [true, "Put it into the empty socket" if gear.jewel.is_empty() else "Change it with the %s" % name_of(gear.jewel)]
	match thing.id:
		"chisel": return [false, "Already has a socket"] if gear.has("jewel") else [true, "Make a socket"]
		"blood":
			var worst := worst_stat(gear)
			if worst.is_empty():
				return [false, "No stats" if gear.stats.is_empty() else "All stats are T1 already"]
			var ends: Array = Gear.limits(worst.id, worst.tier - 1)
			return [true, "%s\nbecomes T%d  (%d-%d)" % [Gear.short_line(worst), worst.tier - 1, ends[0], ends[1]]]
	return [false, "Only for skill gems"]


## Uses the thing in this bag slot on a piece of gear, worn or in the bag.
static func use_on(gear: Dictionary, bag_slot: int) -> bool:
	var thing: Dictionary = Gems.bag[bag_slot]
	var can := outcome(gear, thing)
	if not can[0]:
		Gems.message.emit(can[1])
		return false
	if thing.kind == "jewel":
		var old: Dictionary = gear.jewel
		gear.jewel = thing
		Gems.bag[bag_slot] = old
		Sound.play("socket")
	elif thing.id == "chisel":
		gear.jewel = {}
		Gems._take_one(bag_slot)
		Sound.play("legendary")
		Gems.message.emit("%s has a socket now" % gear.name)
	else:
		var worst := worst_stat(gear)
		worst.tier -= 1
		var ends: Array = Gear.limits(worst.id, worst.tier)
		worst.value = randi_range(ends[0], ends[1])
		Gems._take_one(bag_slot)
		Sound.play("legendary")
		Gems.message.emit("Now:  " + Gear.short_line(worst))
	Gear._save()
	Gems.save_bag()
	return true


static func use_eye(skill_id: String, bag_slot: int) -> bool:
	var skill: Dictionary = Gems.socketed_skill(skill_id)
	if skill.is_empty() or Gems.bag[bag_slot].get("id", "") != "eye":
		return false
	if skill.level >= Tuning.gem_level_most:
		Gems.message.emit("It cannot get better than level %d" % Tuning.gem_level_most)
		return false
	skill.level += 1
	Gems._take_one(bag_slot)
	Sound.play("legendary")
	Gems.message.emit("%s is level %d now" % [Gems.SKILLS[skill_id].name, skill.level])
	Gems.save_bag()
	return true


## Out of the socket, back into the bag.
static func take_out(gear: Dictionary) -> void:
	if gear.get("jewel", {}).is_empty():
		return
	if not Gems.has_room(gear.jewel):
		Gems.message.emit("Your bag is full")
		return
	var jewel: Dictionary = gear.jewel
	gear.jewel = {}
	Gear._save()
	Gems.add_item(jewel)
	Sound.play("socket")


## Before a piece of gear is destroyed: its jewel is saved, on the ground when the bag is full.
static func rescue(gear: Dictionary) -> void:
	var jewel: Dictionary = gear.get("jewel", {})
	if not jewel.is_empty():
		gear.jewel = {}
		if not Gems.add_item(jewel) and is_instance_valid(Net.local_hero):
			Net.local_hero.throw_away(jewel)
