extends Node
## The list of skills, and which skill sits in which slot of the ability bar.
## The choice is remembered between games.

const SAVE_FILE := "ability_bar.cfg"
const SLOT_NAMES := ["Left", "Middle", "Right", "Q", "E"]
const SkillList := preload("res://scripts/skill_list.gd")

var WEAPONS := {}     # skill -> the weapon it needs
var NAMES := {}
var TAGS := {}
var ABOUT := {}
# Buffs that are active, and skills that need a rest. Both count down only while the game runs.
var buffs := {}       # id -> {left, life, gives, does (or not)}
var waits := {}       # skill -> [seconds left, all of it]

signal changed

var slots: Array[String] = ["bolt", "", "", "", ""]
var _kills := 0
var _used_at := {}
var ghost := {}           # the ghost of Bind Spectre
var beast := {}           # the tamed companion: kind, size, abilities
var _seen: Array[String] = []   # spells already given a slot once


func _init() -> void:
	for weapon: String in SkillList.BASICS:
		var id: String = SkillList.BASICS[weapon]
		WEAPONS[id] = weapon
		NAMES[id] = SkillList.BASIC_INFO[id][0]
		TAGS[id] = SkillList.BASIC_INFO[id][1]
		ABOUT[id] = SkillList.BASIC_INFO[id][2]
	for id: String in SkillList.SKILLS:
		var info: Dictionary = SkillList.SKILLS[id]
		WEAPONS[id] = info.weapon
		NAMES[id] = info.name
		TAGS[id] = info.tags
		ABOUT[id] = info.about


func _ready() -> void:
	Gems.changed.connect(_match_gems)
	load_character()


func load_character() -> void:
	slots = ["bolt", "", "", "", ""]
	beast = {}
	ghost = {}
	_seen = []
	buffs = {}
	waits = {}
	var file := ConfigFile.new()
	if Save.fetch(file, Save.path(SAVE_FILE)) == OK:
		beast = file.get_value("beast", "it", {})
		ghost = file.get_value("beast", "ghost", {})
		for i in slots.size():
			slots[i] = str(file.get_value("slots", str(i), slots[i]))
			slots[i] = SkillList.OLD_SKILLS.get(slots[i], slots[i])
	_match_gems()


func start_over() -> void:
	slots = [basic(), "", "", "", ""]
	_seen = []
	assign(0, basic())


## The free attack of the weapon in the hand.
func basic() -> String:
	return SkillList.BASICS[Gear.weapon_type()]


func is_basic(skill: String) -> bool:
	return SkillList.BASIC_INFO.has(skill)


# --- Buffs and waiting ---

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	for id: String in buffs.keys():
		buffs[id].left -= delta
		if buffs[id].left <= 0.0:
			buffs.erase(id)
	for id: String in waits.keys():
		waits[id][0] -= delta
		if waits[id][0] <= 0.0:
			waits.erase(id)


func start_buff(skill: String, stats: Dictionary) -> void:
	var better: float = 1.0 + Tuning.buff_per_gem_level * (Gems.socketed_skill(skill).get("level", 1) - 1)
	var gives := {}
	for stat: String in stats.gives if stats.has("gives") else {}:
		gives[stat] = stats.gives[stat] * (better if stat != "shots" else 1.0)
	buffs[skill] = {"left": stats.life, "life": stats.life, "gives": gives}
	if stats.has("does"):
		buffs[skill].does = stats.does
	buffs[skill].dire = stats.dire
	buffs[skill].mystic = stats.mystic


## A short buff from a rule of the skill tree.
func gain(id: String, gives: Dictionary, life: float, title := "", does := {}) -> void:
	buffs[id] = {"left": life, "life": life, "gives": gives, "title": title}
	if not does.is_empty():
		buffs[id].does = does


func buff_total(stat: String) -> float:
	var sum := 0.0
	for id: String in buffs:
		sum += buffs[id].gives.get(stat, 0.0)
	return sum


## The rules of active buffs, in the same form as those of the tree: [id, does].
func buff_rules() -> Array:
	return buffs.keys().filter(func(id: String) -> bool: return buffs[id].has("does")).map(func(id: String) -> Array: return [id, buffs[id].does])


## Rage: each point makes you 1% stronger and a bit faster. It is gone after a few seconds without more.
func add_rage(amount: float) -> void:
	var now := minf(rage() + amount, Tuning.rage_most)
	buffs["rage"] = {"left": Tuning.rage_time, "life": Tuning.rage_time, "count": int(now), "title": "Rage", "rage": now,
			"gives": {"all_damage": now, "attack_speed": now * 0.5, "cast_speed": now * 0.5}}


## Heat of the crossbow: Rapid Shot makes it, grenades and Incendiary Shot use it.
func add_heat(amount: int) -> void:
	var now := clampi(heat() + amount, 0, Tuning.heat_most)
	if now == 0:
		buffs.erase("heat")
	else:
		buffs["heat"] = {"left": 8.0, "life": 8.0, "count": now, "title": "Heat", "gives": {}}


func heat() -> int:
	return buffs["heat"].count if buffs.has("heat") else 0


func rage() -> float:
	return buffs["rage"].rage if buffs.has("rage") else 0.0


## Charges come from kills. Some skills use them up and get stronger.
func on_kill(enemy: Node3D) -> void:
	_kills += 1
	if enemy.rank == "rare" or enemy.is_in_group("boss") or _kills % Tuning.charge_kills == 0:
		add_charge()


func add_charge() -> void:
	var now := mini(charges() + 1, Tuning.charge_most)
	buffs["charges"] = {"left": Tuning.charge_life, "life": Tuning.charge_life, "count": now, "title": "Charges", "gives": {}}


func charges() -> int:
	return buffs["charges"].count if buffs.has("charges") else 0


## Uses all of them. keep: the chance that they stay.
func take_charges(keep := 0.0) -> int:
	var have := charges()
	if have > 0 and randf() >= keep:
		buffs.erase("charges")
	return have


## Uses one of them, if there is one.
func use_charge() -> bool:
	var have := charges()
	if have == 0:
		return false
	if have == 1:
		buffs.erase("charges")
	else:
		buffs["charges"].count = have - 1
	return true


## How many seconds ago this skill was used.
func since_used(skill: String) -> float:
	return (Time.get_ticks_msec() - int(_used_at.get(skill, -100000))) / 1000.0


func note_use(skill: String) -> void:
	_used_at[skill] = Time.get_ticks_msec()


## Melee hits in a row, for Tempest Bell.
func add_combo() -> void:
	var now := mini((buffs["combo"].count if buffs.has("combo") else 0) + 1, 9)
	buffs["combo"] = {"left": 8.0, "life": 8.0, "count": now, "title": "Combo", "gives": {}}


func wait_left(skill: String) -> float:
	return waits[skill][0] if waits.has(skill) else 0.0


func start_wait(skill: String, time: float) -> void:
	if time > 0.0:
		waits[skill] = [time, time]


## Movement skills can be used again at once.
func make_ready() -> void:
	for skill: String in waits.keys():
		if Gems.SKILLS[skill].role == "move":
			waits.erase(skill)


func fits_weapon(skill: String) -> bool:
	return made_for(skill, Gear.weapon_type())


## Some movement skills work with more than one weapon.
func made_for(skill: String, weapon: String) -> bool:
	return WEAPONS[skill] == weapon or (SkillList.SKILLS.has(skill) and weapon in SkillList.SKILLS[skill].get("also", []))


## The basic attack comes with the weapon. Spells must be socketed in the gem menu.
func is_known(skill: String) -> bool:
	if is_basic(skill):
		return fits_weapon(skill)
	return not Gems.socketed_skill(skill).is_empty()


## A newly socketed spell takes a free slot (right click first). A removed one leaves the bar.
func _match_gems() -> void:
	# With another weapon type its basic attack takes the place of the old one.
	for i in slots.size():
		if is_basic(slots[i]) and slots[i] != basic():
			slots[i] = basic() if not slots.has(basic()) else ""
	for i in slots.size():
		if slots[i] != "" and not is_known(slots[i]):
			slots[i] = ""
	for skill: String in NAMES:
		if is_basic(skill):
			continue
		if is_known(skill) and not _seen.has(skill):
			if not slots.has(skill):
				for i: int in [2, 1, 3, 4, 0]:
					if slots[i] == "":
						assign(i, skill)
						break
			_seen.append(skill)
		elif not is_known(skill):
			_seen.erase(skill)
	changed.emit()


func mana_cost(skill: String) -> float:
	return Gems.spell_stats(skill).mana if Gems.SKILLS.has(skill) else 0.0


## If the skill is already in another slot, the two slots swap.
func assign(slot: int, skill: String) -> void:
	var old_slot := slots.find(skill) if skill != "" else -1
	if old_slot >= 0:
		slots[old_slot] = slots[slot]
	slots[slot] = skill
	var file := ConfigFile.new()
	for i in slots.size():
		file.set_value("slots", str(i), slots[i])
	file.set_value("beast", "it", beast)
	file.set_value("beast", "ghost", ghost)
	Save.store(file, Save.path(SAVE_FILE))
	changed.emit()


## Which slot a key or mouse button belongs to, -1 = none.
func slot_of(event: InputEvent) -> int:
	if event is InputEventMouseButton:
		return [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT].find(event.button_index)
	if event is InputEventKey and event.physical_keycode == KEY_Q:
		return 3
	if event is InputEventKey and event.physical_keycode == KEY_E:
		return 4
	return -1


func is_down(slot: int) -> bool:
	match slot:
		0: return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		1: return Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE)
		2: return Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		3: return Input.is_physical_key_pressed(KEY_Q)
	return Input.is_physical_key_pressed(KEY_E)


## Everything about a skill for its tooltip, as [line, color].
func describe(skill: String) -> Array:
	var white := Color(0.92, 0.92, 0.92)
	var grey := Color(0.62, 0.62, 0.67)
	var gem := Gems.socketed_skill(skill)
	var color: Color = Gems.SKILLS[skill].color if Gems.SKILLS.has(skill) else Color(0.85, 0.7, 1.0)
	var title: String = NAMES[skill]
	if not gem.is_empty():
		title += "  (level %d)" % gem.level
	var lines := [[title, color.lightened(0.3)], [TAGS[skill], Color(0.75, 0.65, 0.45)], [ABOUT[skill], white]]
	if Gems.SKILLS.has(skill):
		_describe_numbers(Gems.spell_stats(skill), lines, white)
		if not gem.is_empty():
			for i: int in gem.supports.size():
				var id: String = gem.supports[i]
				if id != "":
					lines.append(["%s: %s" % [Gems.support_name(id, gem.tiers[i]), Gems.support_text(id, gem.tiers[i])],
							Gems.SUPPORTS[id].color.lightened(0.35)])
	else:
		var hero := get_tree().current_scene.get("_hero") as Node3D
		if hero and fits_weapon(skill):
			lines.append(["Damage: %d       Per second: %.1f" % [roundi(hero.basic_damage()), 1.0 / hero.basic_time()], white])
			var added := Gems.extra_text(Gems.basic_stats(hero.basic_damage(), hero.basic_time()))
			if added != "":
				lines.append(["Added damage: " + added, Color(1.0, 0.82, 0.55)])
	var weapons := [WEAPONS[skill]]
	if SkillList.SKILLS.has(skill):
		weapons.append_array(SkillList.SKILLS[skill].get("also", []))
	lines.append(["Needs a " + " or ".join(weapons), grey if fits_weapon(skill) else Color(1.0, 0.45, 0.4)])
	return lines


func _describe_numbers(stats: Dictionary, lines: Array, white: Color) -> void:
	if stats.charge and stats.stack == 0:
		lines.append(["Charging takes %.1f seconds. The golden moment stays for %.2f seconds%s" % [stats.time, stats.window,
				" and gives %d%% more damage" % roundi(stats.in_time * 100) if stats.in_time > 0.0 else ""], Color(1.0, 0.85, 0.45)])
	if stats.form == "rod":
		lines.append(["Each burst: %d%% of the damage, %d bursts for each rod. At most %d rods" % [roundi(stats.pulse * 100), stats.bursts, stats.most], white])
	if stats.boom > 0.0:
		lines.append(["Explosion of the gas: %s fire damage" % Tuning.short(stats.damage / stats.base * stats.boom), Color(1.0, 0.65, 0.35)])
	if stats.drain > 0.0:
		lines.append(["Eats %s life every second for %.1f seconds" % [Tuning.short(stats.damage * stats.drain * (1.0 + stats.dot_more)), stats.life * stats.dot_time], Color(0.8, 0.6, 1.0)])
	if stats.contagion > 0.0:
		lines.append(["Plague: %s damage every second for %.1f seconds, 15%% stronger with each jump" % [Tuning.short(stats.damage / stats.base * 0.3 * stats.contagion * (1.0 + stats.dot_more)), stats.life * stats.dot_time], Color(0.6, 1.0, 0.65)])
	if stats.adds_fire > 0.0:
		lines.append(["Projectiles that fly through it deal %d%% added fire damage" % roundi(stats.adds_fire * 100), Color(1.0, 0.65, 0.35)])
	if stats.stack > 0:
		lines.append(["Up to %d bones, one every %.2f seconds" % [stats.stack + (stats.projectiles - 1) * 2, stats.stack_every], white])
	if stats.payoff > 0.0:
		lines.append(["Shockwave on a stunned monster: %d%% of the damage" % roundi(stats.payoff * 100), Color(1.0, 0.85, 0.45)])
	if stats.combo_need > 0:
		lines.append(["Needs %d melee hits first" % stats.combo_need, Color(1.0, 0.85, 0.45)])
	if stats.uses_charges != "":
		lines.append(["Uses all your charges", Color(0.6, 0.82, 1.0)])
	if stats.marks > 0.0:
		lines.append(["Shards: %d%% of the damage around each monster" % roundi(stats.marks * 100), Color(0.6, 0.88, 1.0)])
	if stats.form == "tame":
		lines.append(["Your companion: none yet" if beast.is_empty() else "Your companion: %s %s" % [" ".join(beast.abilities), beast.kind.capitalize()], Color(0.6, 1.0, 0.65)])
	if stats.form == "spectre":
		lines.append(["Your ghosts: none yet" if ghost.is_empty() else "Your ghosts: %s %s" % [" ".join(ghost.abilities), ghost.kind.capitalize()], Color(0.6, 1.0, 0.9)])
	if stats.curse in ["despair", "vulnerability"]:
		lines.append(["%d%% more %s damage" % [roundi(stats.strength * 100), "chaos and poison" if stats.curse == "despair" else "physical"], Color(0.9, 0.7, 1.0)])
	if stats.curse == "elemweak":
		lines.append(["%d%% more fire, cold and lightning damage" % roundi(stats.strength * 100), Color(0.9, 0.7, 1.0)])
	if stats.curse == "tempchains":
		lines.append(["Damage over time deals and lasts %d%% more" % roundi(stats.strength * 100), Color(0.9, 0.7, 1.0)])
	if stats.hex > 0.0:
		lines.append(["Each curse explodes for %d%% of the damage, an old one for %d%%" % [roundi(stats.hex * 100), roundi(stats.hex * 220)], Color(0.9, 0.7, 1.0)])
	if stats.reap > 0.0:
		lines.append(["Against monsters that rot: %d%% more damage" % roundi(stats.reap * 100), Color(0.9, 0.7, 1.0)])
	if stats.part > 0.0:
		lines.append(["For each corpse: %d%% of its full life on top" % roundi(stats.part * 100), Color(1.0, 0.75, 0.5)])
	if stats.uses_heat > 0.0:
		lines.append(["Uses 5 heat for %d%% more damage" % roundi(stats.uses_heat * 100), Color(1.0, 0.75, 0.5)])
	if stats.beam > 0.0:
		lines.append(["Lightning from each hit: %d%% of the damage" % roundi(stats.beam * 100), Color(0.75, 0.75, 1.0)])
	if stats.vs_shocked > 0.0:
		lines.append(["Burst on a shocked monster: %d%% of the damage" % roundi(stats.vs_shocked * 100), Color(0.75, 0.75, 1.0)])
	if stats.vs_held > 0.0:
		lines.append(["Against monsters that cannot move: %d%% more damage" % roundi(stats.vs_held * 100), Color(1.0, 0.85, 0.45)])
	if stats.life_cost > 0.0:
		lines.append(["Costs %d%% of your life" % roundi(stats.life_cost * 100), Color(1.0, 0.5, 0.45)])
	if not stats.third.is_empty():
		lines.append(["Every third hit in a row deals %d%% more damage" % roundi((stats.third.get("more", 1.0) - 1.0) * 100), white])
	if stats.bleed > 0.0:
		lines.append(["Bleeding: %d%% of the hit again, over %.0f seconds" % [roundi(stats.bleed * (1.0 + stats.dot_more) * 100), 4.0 * stats.dot_time], Color(1.0, 0.45, 0.45)])
	if stats.vs_broken > 0.0:
		lines.append(["%d%% more damage against fully broken armour, which uses it up" % roundi(stats.vs_broken * 100), white])
	if stats.cone > 0.0:
		lines.append(["Cone of ice: %d%% of the damage, %.1f metres long" % [roundi(stats.cone_part * 100), stats.cone], white])
	if stats.damage > 0.0:
		var damage := "Damage: %s" % Tuning.short(stats.damage)
		if stats.projectiles > 1:
			damage += " x %d projectiles" % stats.projectiles
		elif stats.ticks > 1:
			damage += " x %d times" % stats.ticks
		lines.append([damage + "   (%d%% of weapon damage)" % roundi(stats.percent * 100), white])
		if not stats.extra.is_empty():
			lines.append(["Added damage: " + Gems.extra_text(stats), Color(1.0, 0.82, 0.55)])
	if stats.has("gives"):
		var parts: Array = stats.gives.keys().map(func(stat: String) -> String: return Passives.stat_text(stat, stats.gives[stat]))
		if not parts.is_empty():
			lines.append([", ".join(parts), Color(0.75, 0.9, 1.0)])
	lines.append(["Mana: %d" % ceili(stats.mana) + ("       Uses per second: %.1f" % (1.0 / stats.time) if stats.wait <= 0.0 else ""), white])
	if stats.form in ["area", "ring", "comet", "rod", "crystals"] or stats.id == "fireball" or (stats.form == "move" and stats.blast > 1.0):
		lines.append(["Radius: %.1f metres" % stats.blast, white])
	if stats.form == "chain":
		lines.append(["Hits up to %d monsters" % (stats.jumps + 1), white])
	if stats.form == "minion":
		lines.append(["At most %d. Each stays for %d seconds and hits %.1f times per second" % [stats.most, roundi(stats.life), 1.0 / stats.every], white])
	elif stats.life > 0.0:
		lines.append(["Lasts %.0f seconds" % stats.life, white])
	if stats.wait > 0.0:
		lines.append(["Can be used again after %.1f seconds" % stats.wait, white])
	if stats.poison > 0.0:
		lines.append(["Poison: %d%% of the hit again, over %d seconds" % [roundi(stats.poison * (100.0 + Gear.total("poison") + Gear.total("dot") + Gear.total("ailments"))), roundi(Tuning.poison_time)], Color(0.65, 1.0, 0.4)])
	if stats.pierce > 0:
		lines.append(["Flies through monsters", white])
	if stats.again > 0.0:
		lines.append(["Hits again a moment later for %d%% of the damage" % roundi(stats.again * 100), white])
	match stats.element if stats.damage > 0.0 else "":
		"fire": lines.append(["Fire builds up to Ignite: burns for %d s, %d%% of the hit" % [Tuning.ignite_time, roundi(Tuning.ignite_damage * 100)], Color(1.0, 0.65, 0.35)])
		"cold": lines.append(["Cold slows, and builds up to Freeze: stands still for %d s" % Tuning.freeze_time, Color(0.6, 0.88, 1.0)])
		"shock": lines.append(["Lightning builds up to Shock: takes %d%% more damage for %d s" % [roundi(Tuning.shock_more_damage * 100), Tuning.shock_time], Color(0.8, 0.75, 1.0)])
	if stats.cascade:
		lines.append(["3 blasts next to each other", white])
