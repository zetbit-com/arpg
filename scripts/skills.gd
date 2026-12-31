extends Node
## The list of skills, and which skill sits in which slot of the ability bar.
## The choice is remembered between games.

const SAVE_FILE := "ability_bar.cfg"
const SLOT_NAMES := ["Left", "Middle", "Right", "Q", "E"]
## The weapon each skill needs.
const WEAPONS := {"sword": "sword", "bolt": "staff", "fireball": "staff", "frost": "staff", "lightning": "staff", "comet": "staff"}
const NAMES := {"sword": "Sword swing", "bolt": "Magic Bolt", "fireball": "Fireball", "frost": "Frost Ring", "lightning": "Chain Lightning", "comet": "Comet"}

const TAGS := {"sword": "Attack, Melee, Area", "bolt": "Attack, Projectile, Magic",
		"fireball": "Spell, Projectile, Area, Fire", "frost": "Spell, Area, Cold, Freeze",
		"lightning": "Spell, Lightning, Chaining", "comet": "Spell, Area, Cold"}
const ABOUT := {
	"sword": "A wide swing that hits everything in front of you. Free to use.",
	"bolt": "A small magic bolt that hits one monster. Free to use.",
	"fireball": "Throws a ball of fire that explodes on the first monster or wall and burns everything close by.",
	"frost": "A ring of ice around you. It hurts and slows monsters, and freezes them quickly.",
	"lightning": "Strikes the monster you aim at, then chains to others close to it.",
	"comet": "A huge ball of ice falls where you point. It takes a moment to land and hits very hard.",
}

signal changed

var slots: Array[String] = ["bolt", "", "", "", ""]
var _seen: Array[String] = ["sword", "bolt"]   # spells already given a slot once


func _ready() -> void:
	Gems.changed.connect(_match_gems)
	load_character()


func load_character() -> void:
	slots = ["bolt", "", "", "", ""]
	_seen = ["sword", "bolt"]
	var file := ConfigFile.new()
	if file.load(Save.path(SAVE_FILE)) == OK:
		for i in slots.size():
			slots[i] = str(file.get_value("slots", str(i), slots[i]))
	_match_gems()


func start_over() -> void:
	slots = ["bolt", "", "", "", ""]
	_seen = ["sword", "bolt"]
	assign(0, "bolt")


func fits_weapon(skill: String) -> bool:
	return WEAPONS[skill] == Gear.weapon_type()


## The basic attack comes with the weapon. Spells must be socketed in the gem menu.
func is_known(skill: String) -> bool:
	if skill in ["sword", "bolt"]:
		return fits_weapon(skill)
	return not Gems.socketed_skill(skill).is_empty()


## A newly socketed spell takes a free slot (right click first). A removed one leaves the bar.
func _match_gems() -> void:
	# With another weapon type its basic attack takes the place of the old one.
	var basic := "bolt" if Gear.weapon_type() == "staff" else "sword"
	var other := "sword" if basic == "bolt" else "bolt"
	if slots.has(other):
		slots[slots.find(other)] = basic
	for i in slots.size():
		if slots[i] != "" and not is_known(slots[i]):
			slots[i] = ""
	for skill: String in NAMES:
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
	file.save(Save.path(SAVE_FILE))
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
		var stats := Gems.spell_stats(skill)
		var damage := "Damage: %d" % roundi(stats.damage)
		if stats.projectiles > 1:
			damage += " x %d projectiles" % stats.projectiles
		lines.append([damage + "   (%d%% of weapon damage)" % roundi(stats.percent * 100), white])
		lines.append(["Mana: %d       Casts per second: %.1f" % [ceili(stats.mana), 1.0 / stats.time], white])
		if skill != "lightning":
			lines.append(["Radius: %.1f metres" % stats.blast, white])
		else:
			lines.append(["Hits up to %d monsters" % (stats.jumps + 1), white])
		match Gems.SKILLS[skill].element:
			"fire": lines.append(["Fire builds up to Ignite: burns for %d s, %d%% of the hit" % [Tuning.ignite_time, roundi(Tuning.ignite_damage * 100)], Color(1.0, 0.65, 0.35)])
			"cold": lines.append(["Cold slows, and builds up to Freeze: stands still for %d s" % Tuning.freeze_time, Color(0.6, 0.88, 1.0)])
			"shock": lines.append(["Lightning builds up to Shock: takes %d%% more damage for %d s" % [roundi(Tuning.shock_more_damage * 100), Tuning.shock_time], Color(0.8, 0.75, 1.0)])
		if stats.cascade:
			lines.append(["3 blasts next to each other", white])
		if not gem.is_empty():
			for i in Gems.SUPPORT_SOCKETS:
				var id: String = gem.supports[i]
				if id != "":
					lines.append(["%s: %s" % [Gems.support_name(id, gem.tiers[i]), Gems.support_text(id, gem.tiers[i])],
							Gems.SUPPORTS[id].color.lightened(0.35)])
	else:
		var hero := get_tree().current_scene.get("_hero") as Node3D
		if hero and fits_weapon(skill):
			lines.append(["Damage: %d       Per second: %.1f" % [roundi(hero.basic_damage()), 1.0 / hero.basic_time()], white])
	lines.append(["Needs a " + WEAPONS[skill], grey if fits_weapon(skill) else Color(1.0, 0.45, 0.4)])
	return lines
