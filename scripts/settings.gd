extends Node
## The player's options. Saved between games.

const SAVE_FILE := "settings.cfg"

var volume := 0.8
var full_screen := true
var shake := true
var damage_numbers := true
var health_above := false   # bars above the hero
var mana_above := false


func _ready() -> void:
	var file := ConfigFile.new()
	if Save.fetch(file, Save.path(SAVE_FILE)) == OK:
		volume = file.get_value("options", "volume", volume)
		full_screen = file.get_value("options", "full_screen", full_screen)
		shake = file.get_value("options", "shake", shake)
		damage_numbers = file.get_value("options", "damage_numbers", damage_numbers)
		health_above = file.get_value("options", "health_above", health_above)
		mana_above = file.get_value("options", "mana_above", mana_above)
	if not full_screen and not Save.is_second():
		_apply_screen()


func save() -> void:
	var file := ConfigFile.new()
	file.set_value("options", "volume", volume)
	file.set_value("options", "full_screen", full_screen)
	file.set_value("options", "shake", shake)
	file.set_value("options", "damage_numbers", damage_numbers)
	file.set_value("options", "health_above", health_above)
	file.set_value("options", "mana_above", mana_above)
	Save.store(file, Save.path(SAVE_FILE))


func set_full_screen(on: bool) -> void:
	full_screen = on
	_apply_screen()
	save()


func _apply_screen() -> void:
	get_window().mode = Window.MODE_FULLSCREEN if full_screen else Window.MODE_MAXIMIZED
