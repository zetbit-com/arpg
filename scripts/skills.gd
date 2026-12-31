extends Node
## The list of skills, and which skill sits in which slot of the ability bar.
## The choice is remembered between games.

const SAVE_PATH := "user://ability_bar.cfg"
const SLOT_NAMES := ["Left", "Middle", "Right", "Q", "E"]
const NAMES := {"sword": "Sword swing", "fireball": "Fireball"}

var slots: Array[String] = ["sword", "", "fireball", "", ""]


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) != OK:
		return
	for i in slots.size():
		var skill := str(file.get_value("slots", str(i), slots[i]))
		slots[i] = skill if NAMES.has(skill) else ""


func mana_cost(skill: String) -> float:
	return Tuning.fireball_mana if skill == "fireball" else 0.0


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
