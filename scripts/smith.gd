extends Node
## What only the Warrior does: cracks in the ground that break open, walls of earth, hammers, cries, and buffs of iron.
## Sits on the own hero, like wild.gd and sorcery.gd. Skills with `slam` in game.cfg set off everything that waits in the ground.

const Effects := preload("res://scripts/effects.gd")

var hero: Node3D
var stored := 0.0            # Iron Ward
var _uses := {}              # skill -> [how often in a row, when]
var _steps_at := 0.0         # Ancestral Cry
var _blessing := 0.0
var _imbue := 0.0
var _rage_in := 0.0


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _is_cry(spell: String) -> bool:
	return Gems.SKILLS.has(spell) and "Cry" in Gems.SKILLS[spell].tags


# --- Before a skill is used ---

func prepare(spell: String, stats: Dictionary) -> void:
	if stats.cadence > 0.0:
		var old: Array = _uses.get(spell, [0, -10.0])
		var count: int = mini(old[0] + 1, 6) if _now() - old[1] < 1.6 else 0
		_uses[spell] = [count, _now()]
		stats.time /= 1.0 + stats.cadence * count
	if stats.culminates > 0.0 and Skills.buffs.has("combo"):
		stats.damage *= 1.0 + stats.culminates * Skills.buffs["combo"].count
		Skills.buffs.erase("combo")
	if Skills.buffs.has("ancestralcry") and (stats.form == "strike" or stats.slam):
		stats.damage *= 1.4
	if not stats.slam:
		return
	if Skills.buffs.has("seismic"):
		stats.chance_again = 1.0
		Skills.buffs["seismic"].count -= 1
		if Skills.buffs["seismic"].count <= 0:
			Skills.buffs.erase("seismic")
	if Skills.buffs.has("forged"):    # from Molten Forge
		stats.extra = stats.extra.duplicate(true)
		var had: Array = stats.extra.get("fire", [0.0, 1.0, 1.0])
		stats.extra["fire"] = [had[0] + 0.2 * Skills.buffs["forged"].count, had[1], had[2]]
		Skills.buffs.erase("forged")


func add_forged() -> void:
	var count: int = Skills.buffs["forged"].count if Skills.buffs.has("forged") else 0
	Skills.gain("forged", {}, 10.0, "Forged in Flame")
	Skills.buffs["forged"].count = mini(count + 1, 6)


# --- When it is used ---

func cast(spell: String, stats: Dictionary) -> void:
	var aim: Vector3 = hero.aim()
	var here: Vector3 = hero.global_position
	match spell:
		"earthquake":
			var spot: Vector3 = hero._before_wall(here, aim * 1.9)
			hero.wild._drop(stats, {"form": "area", "look": "quake"}, spot, 0.1)
			for i: int in stats.projectiles:
				var place: Vector3 = spot if i == 0 else hero.wild._around(spot, 3.0, 2.0)
				hero.wild._drop(stats, {"form": "zone", "look": "jagged", "damage": stats.damage * 0.08, "every": 0.4, "slows": 1.2, "bang": stats.damage * 1.7, "depth": 1, "projectiles": 1}, place, 0.12)
		"volcanic":
			hero.wild._drop(stats, {"form": "line", "look": "fissure"}, here, 0.08, aim)
			hero.wild._drop(stats, {"form": "zone", "look": "lava", "along": 8.5, "blast": stats.blast * 0.7, "damage": stats.damage * 0.2, "every": 0.5, "knockback": 0.0, "bang": stats.damage * 0.8, "depth": 1}, here, 0.25, aim)
		"forgehammer": _forge_hammer(stats)
		"seismiccry":
			hero.wild._drop(stats, {"form": "area", "look": "quake"}, here, 0.1)
			Skills.gain("seismic", {}, 15.0, "Seismic")
			Skills.buffs["seismic"].count = 3
			for enemy: Node3D in _near(here, stats.blast):
				if enemy.ailments.is_primed():
					enemy.stun(Tuning.stun_time)
					Net.effect(enemy, "stun", Tuning.stun_time)
		"ironward":
			var full := clampf(stored / maxf(stats.damage * 3.0, 1.0), 0.0, 1.0)
			hero.wild._drop(stats, {"form": "area", "look": "spikes", "damage": stats.damage + stored, "blast": stats.blast * (1.0 + 0.8 * full)}, here, 0.06)
			stored = 0.0
		"timeofneed": _blessing = 0.0
		"magmabarrier": _imbue = 0.0
		"ancestralcry": _steps_at = hero._all_walked
	if stats.lines > 0 and (stats.form == "line" or spell == "volcanic"):    # Upheaval
		for i: int in stats.lines:
			var turn := 0.5 * (1 + i / 2) * (1.0 if i % 2 == 0 else -1.0)
			hero.wild._drop(stats, {"form": "line", "look": "fissure", "most": 1, "lines": 0}, here, 0.1, aim.rotated(Vector3.UP, turn))
	if stats.brambles > 0.0 and stats.slam:
		var spot: Vector3 = here if stats.here else hero._before_wall(here, aim * 2.2)
		hero.wild.scatter("brambles", "caltrop", spot, 4, 1.6, {"damage": stats.damage * stats.brambles, "slows": 2.0, "life": 8.0, "burst_look": "fissure"})
	if stats.slam:
		var hit_at: Vector3 = here if stats.here or stats.form in ["buff", "strike", "line"] else here + aim * 2.0
		get_tree().create_timer(0.2, false).timeout.connect(func() -> void:
			if is_instance_valid(hero) and hero.is_inside_tree():
				slammed(hit_at, 4.5 if stats.form != "buff" else 8.0))
	if _is_cry(spell):
		_cried(spell, stats)


func _near(spot: Vector3, far: float) -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(enemy: Node3D) -> bool:
		return enemy.global_position.distance_to(spot) < far + enemy.body_radius())


## A slam or a cry: cracks break open, lava bursts, walls of earth fall apart.
func slammed(spot: Vector3, far: float) -> void:
	for crack: Node3D in get_tree().get_nodes_in_group("cracks"):
		if crack.mine and crack._age > 0.3 and crack.touches(spot, far * 0.6):
			crack.erupt(spot)
	for wall: Node3D in get_tree().get_nodes_in_group("crystals"):
		if wall.mine and wall.stats.id == "shieldwall" and wall._age > 0.4 and wall.global_position.distance_to(spot) < far + 1.0:
			wall.shatter()


## The hammer flies to a place and stays there. The next use calls it back, a cry breaks it.
func _forge_hammer(stats: Dictionary) -> void:
	for hammer: Node3D in get_tree().get_nodes_in_group("hammers"):
		if hammer.mine and hammer._left > 0.3:
			var way: Vector3 = hero.global_position - hammer.global_position
			way.y = 0.0
			hero.wild._drop(stats, {"form": "shot", "look": "hammer", "pierce": 99, "blast": 0.5, "speed": 28.0, "range": way.length() + 1.0, "catch": 1.3, "damage": stats.damage * 0.8}, hammer.global_position + Vector3.UP, 0.02, way.normalized())
			hammer._left = 0.02
			return
	hero.wild._drop(stats, {"form": "area", "look": "quake", "delay": 0.0}, stats.spot, 0.3)
	hero.wild._drop(stats, {"form": "zone", "look": "hammer", "damage": 0.0}, stats.spot, 0.3)
	var throw := stats.duplicate()
	throw.merge({"form": "shot", "look": "hammer", "damage": 0.0, "blast": 0.3, "pierce": 999, "catch": 0.01, "speed": hero.global_position.distance_to(stats.spot) / 0.3, "range": hero.global_position.distance_to(stats.spot), "chased": []}, true)
	hero.spawn(throw, hero._hand_spot(), (stats.spot - hero.global_position).normalized() if hero.global_position.distance_to(stats.spot) > 0.2 else hero.aim())


func _cried(spell: String, stats: Dictionary) -> void:
	var here: Vector3 = hero.global_position
	for hammer: Node3D in get_tree().get_nodes_in_group("hammers"):
		if hammer.mine and hammer._left > 0.3 and hammer.global_position.distance_to(here) < 10.0:
			for i in 6:
				hero.wild._drop(hammer.stats, {"form": "line", "look": "fissure", "element": "fire", "steps": 5, "blast": 1.2, "damage": hammer.stats.hurt * 2.2}, hammer.global_position, 0.1 + 0.04 * i, Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 6.0))
			hammer._left = 0.02
	if stats.batters > 0.0:
		for enemy: Node3D in _near(here, 7.0):
			if Triggers.is_broken(enemy):
				enemy.remove_meta("broken")
				Triggers._later(stats, "quake", "", stats.hurt * stats.batters, 2.4, enemy.global_position)
	if stats.enraged and Skills.rage() >= 12.0:
		Skills.add_rage(-12.0)
		Skills.start_wait(spell, 0.6)


# --- Hits ---

func before_hit(enemy: Node3D, stats: Dictionary) -> float:
	var more := 1.0
	if stats.clash > 0.0:
		more *= 1.0 + (stats.clash if enemy.health_part() >= hero.health / hero.max_health() else 0.0)
	if stats.bloodlust > 0.0 and not Triggers.dots(enemy, "bleed").is_empty():
		more *= 1.0 + stats.bloodlust
	return more


func hit(enemy: Node3D, stats: Dictionary, damage: float) -> void:
	var broken: bool = Triggers.is_broken(enemy)
	if broken and not enemy.get_meta("plated", false):
		if Skills.buffs.has("scavplating"):
			var plates: int = mini(Skills.buffs["scavplating"].get("count", 0) + (1 if enemy.rank == "normal" else (5 if enemy.rank == "rare" else 2)) + (8 if enemy.is_in_group("boss") else 0), 10)
			Skills.buffs["scavplating"].count = plates
			Skills.buffs["scavplating"].gives = {"armour_percent": 15 * plates, "guard": plates}
	enemy.set_meta("plated", broken)
	if stats.depth == 0 and stats.id == "sunder":
		Triggers._later(stats, "wave", "", damage * 0.45, 1.7, enemy.global_position, enemy)
	var held: bool = enemy.is_stunned()
	if held and not enemy.get_meta("held", false) and stats.enduring > 0.0 and randf() < stats.enduring:
		Skills.add_charge()
	enemy.set_meta("held", held)
	if enemy.ailments.is_burning():
		if stats.erupts > 0.0 and stats.depth == 0:
			Triggers._later(stats, "boom", "fire", damage * stats.erupts, 2.0, enemy.global_position)
		if stats.fiery > 0.0:
			enemy.set_meta("fiery", [stats.fiery, _now() + 6.0])


func enemy_died(enemy: Node3D) -> void:
	var fiery: Array = enemy.get_meta("fiery", [0.0, 0.0])
	if fiery[1] > _now():
		Triggers._later({"id": "fierydeath"}, "boom", "fire", enemy.full_health() * fiery[0], 2.7, enemy.global_position)


## Magma Barrier: the glowing skin takes one hit completely, and lava sprays out.
func blocks() -> bool:
	if not Skills.buffs.has("magmabarrier") or _imbue < 4.0:
		return false
	_imbue = 0.0
	var made: Dictionary = Gems._fresh_stats({"id": "magmabarrier", "form": "area", "look": "boom", "element": "fire", "blast": 3.4, "power": 3.0, "knockback": 7.0, "depth": 1, "color": Color(1.0, 0.45, 0.1)})
	made.damage = Gems.spell_stats("magmabarrier").damage
	hero.spawn(made, hero.global_position, Vector3.FORWARD)
	Skills.add_charge()
	return true


func hurt(damage: float) -> void:
	for gem: Dictionary in Gems.skill_slots:
		if gem.get("id", "") == "ironward":
			stored = minf(stored + damage * 3.0, Gems.spell_stats("ironward").damage * 4.0)


func _physics_process(delta: float) -> void:
	if Skills.buffs.has("ancestralcry") and hero._all_walked - _steps_at > 1.5:
		_steps_at = hero._all_walked
		var made: Dictionary = Gems._fresh_stats({"id": "ancestralcry", "form": "area", "look": "fissure", "element": "fire", "blast": 1.9, "power": 2.0, "knockback": 3.0, "depth": 1, "color": Color(1.0, 0.5, 0.15)})
		made.damage = Gems.spell_stats("ancestralcry").damage
		hero.spawn(made, hero.global_position, Vector3.FORWARD)
	if Skills.buffs.has("berserk"):
		_rage_in -= delta
		if _rage_in <= 0.0:
			_rage_in = 0.5
			Skills.add_rage(1.0)
		if hero.health > hero.max_health() * 0.3:
			hero.health -= hero.max_health() * 0.01 * delta
	if Skills.buffs.has("timeofneed"):
		_blessing -= delta
		if _blessing <= 0.0:
			_blessing = 4.0
			hero.heal(hero.max_health() * 0.15)
			Effects.wave(Net.world, hero.global_position, 1.7, Color(1.8, 1.6, 0.8, 0.9), 0.4)
	if Skills.buffs.has("magmabarrier"):
		var was := _imbue
		_imbue += delta
		if was < 4.0 and _imbue >= 4.0:
			Sound.play("socket")
			Effects.wave(Net.world, hero.global_position, 1.5, Color(2.2, 0.9, 0.3, 0.95), 0.35)
