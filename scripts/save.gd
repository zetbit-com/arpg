extends Node
## The characters and where they are saved. Every character has its own folder on this PC,
## also when playing together (like Valheim). Must be loaded before the other autoloads.
##
## A second copy of the game on the same PC (play_second_player.bat) has its own characters,
## so two running games never write the same files.

const MAX_CHARACTERS := 8

var characters := {}     # id (text) -> {name, class, level}
var current := ""        # id of the character being played, "" = none yet


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(_list_path()) == OK:
		characters = file.get_value("characters", "all", {})
		current = file.get_value("characters", "current", "")
	else:
		_adopt_old_save()
	if not characters.has(current):
		current = "" if characters.is_empty() else characters.keys()[0]


func is_second() -> bool:
	return "--second" in OS.get_cmdline_user_args()


func _start() -> String:
	return "user://" + ("second_" if is_second() else "")


func _list_path() -> String:
	return _start() + "characters.cfg"


## Settings and the book of legends belong to the player, everything else to the character.
func path(file: String) -> String:
	if file in ["settings.cfg", "legends.cfg"]:
		return _start() + file
	return "%scharacters/%s/%s" % [_start(), current if current != "" else "none", file]


func save_list() -> void:
	var file := ConfigFile.new()
	file.set_value("characters", "all", characters)
	file.set_value("characters", "current", current)
	file.save(_list_path())


## The save from before there were characters becomes the first one. The old files stay.
func _adopt_old_save() -> void:
	var files := ["progress.cfg", "gear.cfg", "gems.cfg", "ability_bar.cfg"].filter(
			func(file: String) -> bool: return FileAccess.file_exists(_start() + file))
	if files.is_empty():
		return
	current = "1"
	DirAccess.make_dir_recursive_absolute(path("").trim_suffix("/"))
	for file: String in files:
		DirAccess.copy_absolute(_start() + file, path(file))
	var level := 1
	var progress := ConfigFile.new()
	if progress.load(path("progress.cfg")) == OK:
		level = progress.get_value("hero", "level", 1)
	characters[current] = {"name": "Exile", "class": "mage", "level": level}
	save_list()


func info() -> Dictionary:
	return characters.get(current, {"name": "Nobody", "class": "mage", "level": 1})


func start_weapon() -> String:
	return Tuning.classes[info()["class"]].weapon


func title_of(id: String) -> String:
	var one: Dictionary = characters[id]
	return "%s   level %d %s" % [one.name, one.level, Tuning.classes[one["class"]].name]


func create(hero_name: String, hero_class: String) -> void:
	var id := 1
	while characters.has(str(id)) or DirAccess.dir_exists_absolute("%scharacters/%d" % [_start(), id]):
		id += 1
	characters[str(id)] = {"name": hero_name, "class": hero_class, "level": 1}
	choose(str(id))


## Switches to a character: everything of the old one is left, everything of the new one loaded.
func choose(id: String) -> void:
	current = id
	DirAccess.make_dir_recursive_absolute(path("").trim_suffix("/"))
	save_list()
	Progress.load_character()
	Gear.load_character()
	Gems.load_character()
	Skills.load_character()
	Passives.load_character()


func delete(id: String) -> void:
	var folder := "%scharacters/%s" % [_start(), id]
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + "/" + file)
	DirAccess.remove_absolute(folder)
	characters.erase(id)
	if current == id:
		if characters.is_empty():
			current = ""
			save_list()
		else:
			choose(characters.keys()[0])
	else:
		save_list()


func note_level(level: int) -> void:
	if characters.has(current) and characters[current].level != level:
		characters[current].level = level
		save_list()
