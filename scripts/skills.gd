extends Node
## The list of skills, and which skill sits in which slot of the ability bar.
## The choice is remembered between games.

const SAVE_PATH := "user://ability_bar.cfg"
const SLOT_NAMES := ["Left", "Middle", "Right", "Q", "E"]
const NAMES := {"sword": "Sword swing", "fireball": "Fireball", "frost": "Frost Ring", "lightning": "Leaping Lightning"}

signal changed

var slots: Array[String] = ["sword", "", "", "", ""]
var _seen: Array[String] = ["sword"]   # spells already given a slot once


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) == OK:
		for i in slots.size():
			slots[i] = str(file.get_value("slots", str(i), slots[i]))
	Gems.changed.connect(_match_gems)
	_match_gems()


## The sword is always there. Spells must be socketed in the gem menu.
func is_known(skill: String) -> bool:
	return skill == "sword" or not Gems.socketed_skill(skill).is_empty()


## A newly socketed spell takes a free slot (right click first). A removed one leaves the bar.
func _match_gems() -> void:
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
	file.save(SAVE_PATH)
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
