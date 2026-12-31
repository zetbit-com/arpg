extends Node
## Plays many simulated heroes from level 1 to 60 with average drops, and prints
## how strong they are, so monsters can follow. To run it: copy the project, add this
## file as the last autoload, and start it with --headless.

const HEROES := 60
var _kills := 0
## The order in which the simulated Mage takes the big nodes. Empty it to see heroes without a tree.
var goals := ["might", "life", "embers", "glass", "searing", "quick", "well", "wide", "phantom", "cruel", "dance", "wildfire", "speed", "potion", "hunter"]
const LEVELS := [1, 10, 20, 30, 40, 50, 60]


func _ready() -> void:
	var hero = load("res://scripts/hero.gd").new()
	var health := {}
	var sword := {}
	var spell := {}
	var worn := {}
	for level: int in LEVELS:
		health[level] = 0.0
		sword[level] = 0.0
		spell[level] = 0.0
		worn[level] = 0.0
	for i in HEROES:
		Gear.worn = {}
		Gear._give_first_weapon()
		Progress.level = 1
		Passives.taken = {}
		_spend()
		Gems.skill_slots[0] = {"id": "fireball", "level": 1, "supports": ["", "", ""], "tiers": [0, 0, 0]}
		while true:
			var level: int = Progress.level
			if level in LEVELS:
				if level == 60:   # some time in the endgame
					_play(hero, 300)
				health[level] += hero.max_health() / (1.0 - hero.blocked()) / HEROES
				sword[level] += hero.basic_damage() / hero.basic_time() / HEROES
				var stats: Dictionary = Gems.spell_stats("fireball")
				spell[level] += stats.damage / stats.time / HEROES
				worn[level] += Gear.worn.size() / float(HEROES)
			if level == 60:
				break
			_play(hero, int(Progress.needed()))
			Progress.level += 1
			_spend()
	print("level  toughness  basic/s  fireball/s  items worn")
	for level: int in LEVELS:
		print("%5d %9d %9d %9d %9.1f" % [level, health[level], sword[level], spell[level], worn[level]])
	var hp: Array = []
	var dmg: Array = []
	for level: int in LEVELS:
		var power: float = (sword[level] / sword[1] + spell[level] / spell[1]) / 2.0
		hp.append(snappedf(30.0 * power, 1.0))
		dmg.append(snappedf(8.0 * health[level] / health[1], 0.5))
	print("monster_health := ", hp)
	print("monster_damage := ", dmg)
	hero.free()
	get_tree().quit()


func _spend() -> void:
	for goal: String in goals:
		var way := Passives.way_to(goal)
		if way.is_empty():
			continue
		for id in way:
			if Passives.points_left() <= 0:
				break
			Passives.taken[id] = true
		if Passives.points_left() <= 0:
			break
	Passives._add_up()


func _score(hero) -> float:
	var stats: Dictionary = Gems.spell_stats("fireball")
	var damage: float = hero.basic_damage() / hero.basic_time() + stats.damage / stats.time
	if Gear.weapon_type() != "staff":
		return 0.0
	return damage * hero.max_health() / (1.0 - hero.blocked())


func _play(hero, kills: int) -> void:
	for i in kills:
		var gem: Dictionary = Gems.roll_drop(Progress.level)
		_take(hero, gem)
		# About one kill in five is a magic monster.
		_take(hero, Gear.roll_drop(Progress.level, 2.5 if randf() < 0.2 else 1.0))
		# One map for each level, with a boss and chests.
		_kills += 1
		if _kills >= Progress.needed():
			_kills = 0
			for drop: Dictionary in Gems.boss_drops(Progress.level):
				_take(hero, drop)
			for rare in roundi(Tuning.at_level(Tuning.rare_monsters, Progress.level)):
				_take(hero, Gear.roll_drop(Progress.level, 10.0))
				_take(hero, Gems.roll_drop(Progress.level, 10.0))
			for chest in 2:
				for drop: Dictionary in Gems.chest_drops(Progress.level, randf() < Tuning.chest_golden_chance):
					_take(hero, drop)
			Gems.gem_dropped = false
			# About 4 shards in a map: try to improve worn items, keep what is better.
			for shard in 4:
				var item: Dictionary = Gear.worn.values().pick_random()
				var kind := "prefix" if randf() < 0.6 else "suffix"
				var place := mini(Gear._count(item, kind), Gear.PLACES - 1)
				var before := _score(hero)
				var old: Array = item.stats.duplicate()
				var roll: Dictionary = Gear._roll_stat(Gear.pool(item, kind, place).pick_random(), item.level)
				var there := Gear.stat_in(item, kind, place)
				if there.is_empty():
					item.stats.append(roll)
				else:
					item.stats[item.stats.find(there)] = roll
				if _score(hero) < before:
					item.stats = old


func _take(hero, item: Dictionary) -> void:
	# One skill gem in three goes into the main spell.
	if item.get("kind", "") == "raw_skill" and randf() < 0.34:
		Gems.skill_slots[0].level = maxi(Gems.skill_slots[0].level, item.level)
	if item.get("kind", "") != "gear":
		return
	var old: Dictionary = Gear.worn.get(item.id, {})
	var before := _score(hero)
	Gear.worn[item.id] = item
	if _score(hero) < before:
		Gear.worn[item.id] = old
		if old.is_empty():
			Gear.worn.erase(item.id)
