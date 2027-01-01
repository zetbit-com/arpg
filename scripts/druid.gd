extends Node
## What only the Druid does: volcanoes, vines, brambles, and what the bear, the wolf and the wyvern do.
## Sits on the own hero, like monk.gd.

var hero: Node3D
var _saved := 0.0            # Briarpatch
var _patch_at := -10.0
var _rage_in := 0.0
var _meteor_in := 0.0
var _rage_at := 0.0
var _round := {}             # skill -> how often it was used: only the newest vines, tornado and two volcanoes go on


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _near(spot: Vector3, far: float) -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(enemy: Node3D) -> bool:
		return enemy.global_position.distance_to(spot) < far + enemy.body_radius())


# --- Before a skill is used ---

func prepare(spell: String, stats: Dictionary) -> void:
	if spell == "furiousslam" and Skills.rage() >= 10.0:
		Skills.add_rage(-10.0)
		stats.damage *= 1.5
		stats.blast *= 1.45
		stats.full_slam = true
	if spell == "flamebreath" and not Skills.buffs.has("breath") and Skills.use_charge():
		Skills.gain("breath", {"gain_shock": 50}, 4.0, "Charged Breath")


# --- When it is used ---

func cast(spell: String, stats: Dictionary) -> void:
	var aim: Vector3 = hero.aim()
	var here: Vector3 = hero.global_position
	var wild: Node = hero.wild
	_round[spell] = _round.get(spell, 0) + 1
	match spell:
		"tornado": _keep("tornado", 1)
		"furymountain":
			wild._drop(stats, {"form": "area", "look": "quake"}, hero._before_wall(here, aim * 1.7), 0.05)
			wild._drop(stats, {"form": "line", "look": "fissure", "damage": stats.damage * 0.6, "steps": 5, "blast": 1.05, "slam": false}, here, 0.08, aim.rotated(Vector3.UP, randf_range(-0.9, 0.9)))
		"lunarassault":
			wild._drop(stats, {"form": "shot", "look": "crescent", "damage": stats.damage * 0.6, "speed": 18.0, "range": 7.5, "catch": 1.5, "pierce": 99, "projectiles": 1}, hero._hand_spot(), 0.07, aim)
		"thrashvines":
			_keep("thrashvines", 0)
			wild._drop(stats, {"form": "zone", "look": "vines", "damage": stats.damage * 0.08, "every": 0.5, "slows": 0.8, "along": 0.0}, stats.spot, 0.05)
			for i in int(stats.life / 0.42):
				get_tree().create_timer(0.3 + 0.42 * i, false).timeout.connect(_thrash.bind(stats, stats.spot, i, _round[spell]))
		"wingblast":
			for i in 3:
				wild._drop(stats, {"form": "area", "look": "gust", "blast": 1.5 + 0.35 * i, "damage": stats.damage if i == 1 else 0.0}, here + aim * (1.2 + 1.7 * i), 0.03 + 0.05 * i)
		"crossslash":
			for side: float in [-1.0, 1.0]:
				var start: Vector3 = here + aim.rotated(Vector3.UP, PI / 2.0) * 1.5 * side
				wild._drop(stats, {"form": "line", "look": "claw", "steps": 5, "blast": 1.0, "projectiles": 1}, start, 0.05, (aim * 3.0 - (start - here)).normalized())
		"rollingmagma":
			for lane: int in stats.projectiles:
				var way := aim.rotated(Vector3.UP, (lane - (stats.projectiles - 1) / 2.0) * 0.3)
				_throw_rock(stats, hero._hand_spot(), way, 11.0, 11.5, 1.9)
				for i in 5:
					var place := here + way * (2.3 + 2.2 * i)
					wild._drop(stats, {"form": "area", "look": "boom", "projectiles": 1}, place, 0.12 + 0.2 * i)
					get_tree().create_timer(0.14 + 0.2 * i, false).timeout.connect(_slam_near.bind(place, 1.5))
		"volcano":
			var goal: Vector3 = stats.spot
			_keep("volcano", 1)
			wild._drop(stats, {"form": "area", "look": "fissure", "blast": stats.blast * 1.3, "damage": stats.damage * 1.5}, goal, 0.05)
			wild._drop(stats, {"form": "zone", "look": "volcano", "damage": stats.damage * 0.25, "along": 0.0}, goal, 0.08)
			for i in int(stats.life / 0.6):
				get_tree().create_timer(0.5 + 0.6 * i, false).timeout.connect(_spray_on.bind(stats, goal, _round[spell]))
		"furiousslam":
			if stats.full_slam:
				wild._drop(stats, {"form": "zone", "look": "jagged", "damage": stats.damage * 0.1, "every": 0.5, "life": 4.0, "slows": 1.0, "along": 0.0, "bang": 0.0, "depth": 1}, hero._before_wall(here, aim * 2.0), 0.2)
		"arctichowl":
			wild._drop(stats, {"form": "area", "look": "cold"}, here, 0.05)
			Skills.gain("howl", {"gain_cold": 30}, 8.0, "Arctic Howl")
	if stats.slam:
		_slam_near(here if stats.here else hero._before_wall(here, aim * 2.0), 4.0)
	if Skills.buffs.has("briarpatch") and "Spell" in Gems.SKILLS[spell].tags and _now() - _patch_at > 5.0:
		_patch_at = _now()
		var base: Dictionary = Gems.spell_stats("briarpatch")
		wild._drop(base, {"form": "zone", "look": "vines", "damage": base.damage + _saved * 0.1, "blast": 3.0, "life": 6.0, "every": 0.5, "slows": 0.8, "along": 0.0, "depth": 1}, stats.spot, 0.1)
		_saved = 0.0
	if stats.blooms > 0.0 and "Plant" in Gems.SKILLS[spell].tags:    # Accelerated Growth
		for i in 5:
			var place: Vector3 = stats.spot + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 5.0) * 1.9
			if spell == "entangle":
				place = here + aim * (1.5 + 1.7 * i)
			wild._drop(stats, {"form": "area", "look": "flower", "element": "", "blast": 1.9, "damage": stats.hurt * stats.blooms, "depth": 1}, place, 1.6 + 0.1 * i)


## Only a picture: the damage comes from the explosions.
func _throw_rock(stats: Dictionary, from: Vector3, way: Vector3, speed: float, far: float, big: float) -> void:
	hero.wild._drop(stats, {"form": "shot", "look": "rock", "damage": 0.0, "blast": 0.3, "pierce": 999, "catch": 0.01, "speed": speed, "range": far, "big": big, "projectiles": 1}, from, 0.01, way)


## A huge vine falls on a monster.
func _thrash(stats: Dictionary, spot: Vector3, i: int, which: int) -> void:
	if which < _round["thrashvines"]:
		return
	if not is_instance_valid(hero) or not hero.is_inside_tree():
		return
	var near := _near(spot, stats.blast)
	var goal: Vector3 = near.pick_random().global_position if not near.is_empty() else hero.wild._around(spot, stats.blast, 0.5)
	var way := Vector3.FORWARD.rotated(Vector3.UP, i * 2.4)
	hero.wild._drop(stats, {"form": "line", "look": "vine", "steps": 3, "blast": 1.15, "damage": stats.damage * (1.5 if i % 5 == 4 else 1.0)}, goal - way * 1.9, 0.02, way)


## The oldest ones go away when there are more than that.
func _keep(id: String, most: int) -> void:
	var old := get_tree().get_nodes_in_group("zones").filter(func(one: Node3D) -> bool: return one.mine and one.stats.id == id and one._left > 0.1)
	for i in old.size() - most:
		old[i]._left = 0.02


func _spray_on(stats: Dictionary, spot: Vector3, which: int) -> void:
	if which >= _round["volcano"] - 1:
		_spray(stats, spot, 2 + stats.projectiles)


## The volcano throws burning rocks at monsters.
func _spray(stats: Dictionary, spot: Vector3, count: int) -> void:
	if not is_instance_valid(hero) or not hero.is_inside_tree():
		return
	var near := _near(spot, 6.0)
	near.shuffle()
	for i in count:
		var goal: Vector3 = near[i].global_position if i < near.size() else hero.wild._around(spot, 4.5, 1.5)
		var way: Vector3 = goal - spot
		way.y = 0.0
		if way.length() > 0.5:
			_throw_rock(stats, spot + Vector3.UP * 1.3, way.normalized(), way.length() / 0.35, way.length(), 1.0)
		hero.wild._drop(stats, {"form": "area", "look": "boom", "blast": 1.3, "projectiles": 1}, goal, 0.36)


## A slam close to a volcano makes it erupt once more.
func _slam_near(spot: Vector3, far: float) -> void:
	for volcano: Node3D in get_tree().get_nodes_in_group("volcanoes"):
		if volcano.mine and volcano._age > 0.4 and volcano._quiet <= 0.0 and volcano.global_position.distance_to(spot) < far + 1.5:
			volcano._quiet = 0.4
			_spray(Gems.spell_stats("volcano"), volcano.global_position, 4)


# --- Hits ---

func before_hit(_enemy: Node3D, _stats: Dictionary, _lucky: bool) -> float:
	return 1.0


func hit(enemy: Node3D, stats: Dictionary, damage: float) -> void:
	if stats.depth > 0:
		return
	if Skills.buffs.has("briarpatch"):
		_saved = minf(_saved + damage * 0.2, stats.hurt * 12.0)
	if stats.shape == "bear" and _now() - _rage_at > 0.25:
		_rage_at = _now()
		Skills.add_rage(2.0)
	match stats.id:
		"wingblast":
			if enemy.ailments.is_primed():
				enemy.stun(Tuning.stun_time)
				Net.effect(enemy, "stun", Tuning.stun_time)
				Triggers._later(stats, "ring", "", damage, 2.2, enemy.global_position)
				if randf() < 0.3:
					Skills.add_charge()
		"devour":
			if not enemy.is_in_group("enemies"):
				hero.heal(hero.max_health() * 0.08)
				Skills.add_charge()
		"arctichowl":
			if enemy.is_cold() and not enemy.is_in_group("boss") and not enemy.is_frozen():
				enemy.freeze(1.5)


func enemy_died(_enemy: Node3D) -> void:
	pass


func hurt(_damage: float) -> void:
	if Skills.buffs.has("barkskin"):
		var bark: int = mini(Skills.buffs["barkskin"].get("count", 0) + 1, 10)
		Skills.buffs["barkskin"].count = bark
		Skills.buffs["barkskin"].gives = {"armour_percent": 10 * bark, "guard": 2 * bark}


func _physics_process(delta: float) -> void:
	var calamity: bool = Skills.buffs.has("walkingcalamity")
	if Skills.buffs.has("eternalrage") or calamity:
		_rage_in -= delta
		if _rage_in <= 0.0:
			_rage_in = 0.5
			Skills.add_rage(2.5 if calamity else 1.2)
	if Skills.buffs.has("savagefury") and hero.health > hero.max_health() * 0.25:
		hero.health -= hero.max_health() * 0.02 * delta
	if calamity:
		_meteor_in -= delta
		if _meteor_in <= 0.0:
			_meteor_in = 0.28
			var near := _near(hero.global_position, 8.0)
			var big := randf() < 0.1
			var stats: Dictionary = Gems.spell_stats("walkingcalamity")
			var goal: Vector3 = near.pick_random().global_position if not near.is_empty() else hero.wild._around(hero.global_position, 7.0, 2.0)
			hero.wild._drop(stats, {"form": "comet", "element": "fire", "blast": stats.blast * (1.7 if big else 1.0), "damage": stats.damage * (2.5 if big else 1.0), "fall": 0.8, "depth": 1}, goal, 0.01)
