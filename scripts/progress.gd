extends Node
## The hero's level, experience. The skill tree gives one point for each level (passives.gd). Saved between games.

signal leveled_up
signal changed

const SAVE_FILE := "progress.cfg"

var level := 1
var xp := 0.0            # counted in kills
var depth := 1           # the deepest endgame map that is open
var offers := 0          # counts opened maps, so the map device shows new ones after each


func _ready() -> void:
	load_character()


func load_character() -> void:
	level = 1
	xp = 0.0
	depth = 1
	offers = randi()
	var file := ConfigFile.new()
	if file.load(Save.path(SAVE_FILE)) == OK:
		level = file.get_value("hero", "level", 1)
		xp = file.get_value("hero", "xp", 0.0)
		depth = file.get_value("hero", "depth", 1)
		offers = file.get_value("hero", "offers", offers)


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("hero", "level", level)
	file.set_value("hero", "xp", xp)
	file.set_value("hero", "depth", depth)
	file.set_value("hero", "offers", offers)
	file.save(Save.path(SAVE_FILE))
	Save.note_level(level)


func needed() -> float:
	return Tuning.at_level(Tuning.kills_for_level, level)


func gain_kill(worth := 1.0) -> void:
	if level >= Tuning.max_level:
		return
	xp += worth
	while level < Tuning.max_level and xp >= needed():
		xp -= needed()
		level += 1
		leveled_up.emit()
	if level >= Tuning.max_level:
		xp = 0.0
	_save()
	changed.emit()


## The boss of an endgame map is dead.
func finished_depth(done: int) -> void:
	if level >= Tuning.max_level and done >= depth:
		depth = done + 1
		_save()
		Gems.message.emit("Depth %d is open!" % depth)


func next_offers() -> void:
	offers += 1
	_save()


func start_over() -> void:
	level = 1
	xp = 0.0
	depth = 1
	_save()
	changed.emit()
