extends Node
## The hero's level, experience and skill points. Saved between games.

signal leveled_up
signal changed

const SAVE_FILE := "progress.cfg"

var level := 1
var xp := 0.0            # counted in kills
var skill_points := 0    # one for each level, nothing to spend them on yet


func _ready() -> void:
	load_character()


func load_character() -> void:
	level = 1
	xp = 0.0
	skill_points = 0
	var file := ConfigFile.new()
	if file.load(Save.path(SAVE_FILE)) == OK:
		level = file.get_value("hero", "level", 1)
		xp = file.get_value("hero", "xp", 0.0)
		skill_points = file.get_value("hero", "skill_points", 0)


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("hero", "level", level)
	file.set_value("hero", "xp", xp)
	file.set_value("hero", "skill_points", skill_points)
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
		skill_points += 1
		leveled_up.emit()
	if level >= Tuning.max_level:
		xp = 0.0
	_save()
	changed.emit()


func start_over() -> void:
	level = 1
	xp = 0.0
	skill_points = 0
	_save()
	changed.emit()
