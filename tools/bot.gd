extends Node
## Test tool, not part of the game. Copy the project, add this file as the last autoload and start it with --headless,
## with LV="1,30,60" and CLS="mage,warrior" (levels and classes) as environment variables. Use another save folder
## (XDG_DATA_HOME on Linux), because it makes new characters.
## A simple player: walks the path, aims at the nearest monster, uses all skills, rolls out of circles, drinks potions.
const List := preload("res://scripts/skill_list.gd")
var hero; var map; var deaths := 0; var hurt := 0.0; var last_health := 0.0
func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout
func equip(cls: String, level: int) -> void:
	seed(level * 7 + 3)
	var ids := List.SKILLS.keys().filter(func(i): return Skills.made_for(i, Tuning.classes[cls].weapon))
	ids.sort_custom(func(a, z): return int(List.SKILLS[a].form == "minion") > int(List.SKILLS[z].form == "minion"))
	Gems.skill_slots = [{}, {}, {}, {}, {}]
	var many := clampi(1 + level / 4, 1, 5); var picked := []
	for role in ["area", "single", "move", "buff", "area", "area"]:
		for id in ids: if picked.size() < many and List.SKILLS[id].role == role and not picked.has(id): picked.append(id); break
	if OS.has_environment("SK"): picked = Array(OS.get_environment("SK").split(",")).slice(0, many)   # these skills
	for i in picked.size():
		var sup: Array = List.SKILLS[picked[i]].supports.filter(func(s): return s in ["heavy", "focus", "brutality", "arcane", "haste"]) if level > 8 else []
		Gems.skill_slots[i] = {"id": picked[i], "level": clampi(1 + int(level / 3.2), 1, 20), "supports": (sup + ["", ""]).slice(0, 2), "tiers": [Gear.best_tier(level), Gear.best_tier(level)]}
	Skills.slots.assign(Gems.skill_slots.map(func(x): return x.get("id", "")))
	Passives.taken.clear()
	for goal in ["embers", "might", "well", "chill", "quick", "storm", "searing", "cruel", "deep", "wide", "far", "dance"]:
		var way: Array = Passives.way_to(("" if cls == "mage" else cls + "_") + goal)
		for id in way: if Passives.points_left() > 0: Passives.taken[id] = true
	Passives._add_up(); Gems.changed.emit()
	Gear.worn = {}; Gear._give_first_weapon()
	for slot in Gear.SLOTS:
		var best := {}; var score := -1e9
		for i in 5:   # the best of a few
			var it: Dictionary = Gear.make(slot, 2 if level > 12 and randf() < 0.7 else 1, maxi(level - 1, 1), Tuning.classes[cls].weapon if slot == "weapon" else "")
			var g := Gear.gain(it); var s: float = 0.0 if g.is_empty() or g.damage == null else g.damage + g.life * 0.5
			if s > score: score = s; best = it
		Gear.worn[slot] = best
	Gems.changed.emit()
## DEPTH="5" plays endgame maps, with level 60.
func start() -> void:
	var depth := int(OS.get_environment("DEPTH")) if OS.has_environment("DEPTH") else 0
	if Progress.level < Tuning.max_level:
		Net.next_map()
	else:
		Net._travel({"place": "map", "depth": depth, "mods": Net.offer(depth, randi() % 3).mods if depth > 0 else []}, randi(), depth)


func play(cls: String, level: int, limit := 200.0) -> String:
	Save.create("B", cls); Progress.level = level; Progress.xp = 0; equip(cls, level); Progress.level = level; start(); await wait(0.3); Net.menu_open = ""; get_tree().paused = false
	hero = Net.local_hero; map = get_tree().current_scene.get_map(); hero.health = hero.max_health(); hero.mana = hero.max_mana(); deaths = 0; hurt = 0.0; last_health = hero.health
	Tuning.kills_for_level = [1e9, 1e9, 1e9, 1e9, 1e9, 1e9, 1e9]
	var t := 0.0; var at := 0; var boss_t := 0.0; var dt := 1.0 / 30.0; var kills0 := Progress.xp; var stuck := 0.0; var lowest := 1.0
	while t < limit:
		await get_tree().physics_frame; await get_tree().physics_frame; t += dt
		if hero.is_dead(): deaths += 1; hero.revive(); last_health = hero.health; if deaths > 5: break
		if hero.health < last_health: hurt += last_health - hero.health
		last_health = hero.health; lowest = minf(lowest, hero.health / hero.max_health())
		if hero.health < hero.max_health() * 0.5: hero._drink_health()
		if hero.mana < hero.max_mana() * 0.3: hero._drink_mana()
		var best: Node3D = null; var gap := 13.0
		for e in get_tree().get_nodes_in_group("enemies"):
			var g: float = e.global_position.distance_to(hero.global_position)
			if e.is_chasing() and g < gap and not hero._wall_between(e): gap = g; best = e
		while at < map.path.size() - 1 and map.path[at].distance_to(hero.global_position) < 3.0: at += 1
		var melee: bool = Gear.weapon_type() in Gems.MELEE
		var goal: Vector3 = map.next_step(hero.global_position, map.path[at])
		if best:
			var to: Vector3 = best.global_position - hero.global_position
			hero._aim = to.normalized(); hero._aim_spot = best.global_position; hero._model.rotation.y = atan2(-to.x, -to.z)
			if melee: goal = best.global_position if gap > 2.2 else hero.global_position + to.cross(Vector3.UP).normalized() * 0.2
			else: goal = hero.global_position - to if gap < 5.0 else hero.global_position + to.cross(Vector3.UP).normalized()
			if hero._attack_left <= 0.0 and hero._dash.is_empty() and not hero.is_rolling():
				var cast := false
				for s in Gems.skill_slots:
					if s.is_empty() or Skills.wait_left(s.id) > 0: continue
					var st: Dictionary = Gems.spell_stats(s.id)
					if hero.mana < st.mana: continue
					if st.role == "single" and best.rank == "normal" and randf() < 0.6: continue
					if st.form == "minion" and hero.my_minions(st.look).size() >= st.most: continue
					if st.role == "move" and (gap < 4.0) == melee: continue
					if st.form == "ring" and gap > st.blast: continue
					if st.combo_need > (Skills.buffs["combo"].count if Skills.buffs.has("combo") else 0): continue
					if st.form == "tame" or (st.form == "area" and st.here and gap > st.blast): continue
					if st.form == "strike" and gap > st.reach + 0.5: continue
					hero.mana -= st.mana; hero._cast(s.id); cast = true; break
				if not cast and (not melee or gap < 3.0): hero._attack()
			if best.is_in_group("boss"): boss_t += dt
		for c in get_tree().current_scene.get_children():
			if c.get_script() and c.get_script().resource_path.ends_with("danger_circle.gd") and c.global_position.distance_to(hero.global_position) < c.radius + 0.4: goal = hero.global_position + (hero.global_position - c.global_position + Vector3(0.1, 0, 0)).normalized() * 3.0
		wish = (goal - hero.global_position); wish.y = 0; wish = wish.normalized()
		if hero._dash.is_empty() and not hero.is_rolling():
			hero.velocity = wish * hero.walk_speed() * (Tuning.attack_move_factor if hero._attack_left > 0 else 1.0); hero.move_and_slide()
		if get_tree().get_nodes_in_group("portal").size() > 0: break
	return "%s %2d %s: %3.0f s, boss %3.0f s, deaths %d, damage taken %.1f bars, lowest %.0f%%%s" % [cls, level, Net.trip.mods, t, boss_t, deaths, hurt / hero.max_health(), lowest * 100, "" if get_tree().get_nodes_in_group("portal").size() else "  NOT FINISHED at %d/%d" % [at, map.path.size()]]
var wish := Vector3.ZERO
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Tuning.sound_volume = 0; Engine.time_scale = 4.0; Engine.physics_ticks_per_second = 240; Engine.max_physics_steps_per_frame = 30; await wait(0.6)
	for l in OS.get_environment("LV").split(","): for cls in OS.get_environment("CLS").split(","): print(await play(cls, int(l)))
	get_tree().quit()
